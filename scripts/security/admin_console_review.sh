#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

REPORT_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${REPORT_DIR}"

ENV_FILE_LOCAL="${ROOT_DIR}/personal-cloud-infra/.env.local"
ENV_FILE_DEFAULT="${ROOT_DIR}/personal-cloud-infra/.env"
if [[ -n "${INFRA_ENV_FILE:-}" ]]; then
  ENV_FILE="${INFRA_ENV_FILE}"
elif [[ -f "${ENV_FILE_LOCAL}" ]]; then
  ENV_FILE="${ENV_FILE_LOCAL}"
else
  ENV_FILE="${ENV_FILE_DEFAULT}"
fi

read_env_value() {
  local key="$1"
  if [[ -f "${ENV_FILE}" ]]; then
    grep -E "^${key}=" "${ENV_FILE}" | tail -n1 | cut -d= -f2- | tr -d '"' | tr -d "'" || true
  fi
}

PROJECT="${COMPOSE_PROJECT_NAME:-$(read_env_value COMPOSE_PROJECT_NAME)}"
PROJECT="${PROJECT:-gg-project}"
VOLUME_NAME="${PROJECT}_admin_console_logs"
LOG_FILE_NAME="${ADMIN_CONSOLE_LOG_FILE_NAME:-admin-console.jsonl}"
WINDOW_HOURS="${ADMIN_CONSOLE_REVIEW_WINDOW_HOURS:-24}"
THRESHOLD="${ADMIN_CONSOLE_INVESTIGATION_THRESHOLD:-5}"

if ! docker volume inspect "${VOLUME_NAME}" >/dev/null 2>&1; then
  echo "Admin console logs volume not found: ${VOLUME_NAME}" >&2
  exit 1
fi

tmp_logs="$(mktemp)"
trap 'rm -f "${tmp_logs}"' EXIT

docker run --rm \
  -v "${VOLUME_NAME}:/logs:ro" \
  alpine:3.20 \
  sh -lc "if [ -f /logs/${LOG_FILE_NAME} ]; then cat /logs/${LOG_FILE_NAME}; fi" >"${tmp_logs}"

ts="$(date -u +%Y%m%dT%H%M%SZ)"
report_file="${REPORT_DIR}/admin-console-review-${ts}.log"

python3 - "${tmp_logs}" "${report_file}" "${ts}" "${WINDOW_HOURS}" "${THRESHOLD}" "${VOLUME_NAME}" <<'PY'
import json
import sys
from collections import Counter
from datetime import datetime, timedelta, timezone

source_file, report_file, ts, window_hours, threshold, volume_name = sys.argv[1:]
window_hours = int(window_hours)
threshold = int(threshold)
cutoff = datetime.now(timezone.utc) - timedelta(hours=window_hours)

events = []
with open(source_file, "r", encoding="utf-8") as handle:
    for line in handle:
        line = line.strip()
        if not line:
            continue
        try:
            payload = json.loads(line)
        except json.JSONDecodeError:
            continue
        raw_ts = str(payload.get("timestamp", "")).strip()
        try:
            event_ts = datetime.fromisoformat(raw_ts.replace("Z", "+00:00"))
        except ValueError:
            continue
        payload["_parsed_timestamp"] = event_ts
        events.append(payload)

recent = [event for event in events if event["_parsed_timestamp"] >= cutoff]
recent.sort(key=lambda item: item["_parsed_timestamp"])

ip_counter = Counter(str(event.get("source_ip", "unknown")) for event in recent)
path_counter = Counter(str(event.get("path", "")) for event in recent)
type_counter = Counter(str(event.get("type", "")) for event in recent)

triggers = []
if any(str(event.get("method", "")).upper() == "POST" for event in recent):
    triggers.append("POST observed on admin console endpoint")
if any(ip_count >= threshold for ip_count in ip_counter.values()):
    triggers.append(f"One source IP reached threshold >= {threshold}")
if any("/admin/login" in str(event.get("path", "")) or "/wp-admin" in str(event.get("path", "")) for event in recent):
    triggers.append("Explicit admin-path probe observed")

with open(report_file, "w", encoding="utf-8") as handle:
    handle.write(f"timestamp={ts}\n")
    handle.write(f"volume={volume_name}\n")
    handle.write(f"window_hours={window_hours}\n")
    handle.write(f"total_events={len(events)}\n")
    handle.write(f"recent_events={len(recent)}\n")
    handle.write(f"unique_recent_source_ips={len(ip_counter)}\n")
    handle.write(f"investigation_required={'yes' if triggers else 'no'}\n")
    handle.write("\n")
    handle.write("Triggers:\n")
    if triggers:
        for trigger in triggers:
            handle.write(f"- {trigger}\n")
    else:
        handle.write("- none\n")
    handle.write("\n")
    handle.write("Top source IPs:\n")
    for ip, count in ip_counter.most_common(10):
        handle.write(f"- {ip}: {count}\n")
    if not ip_counter:
        handle.write("- none\n")
    handle.write("\n")
    handle.write("Top paths:\n")
    for path, count in path_counter.most_common(10):
        handle.write(f"- {path}: {count}\n")
    if not path_counter:
        handle.write("- none\n")
    handle.write("\n")
    handle.write("Event types:\n")
    for item_type, count in type_counter.most_common(10):
        handle.write(f"- {item_type}: {count}\n")
    if not type_counter:
        handle.write("- none\n")
    handle.write("\n")
    handle.write("Last 20 recent events:\n")
    for event in recent[-20:]:
        summary = {
            "timestamp": event.get("timestamp", ""),
            "source_ip": event.get("source_ip", ""),
            "type": event.get("type", ""),
            "method": event.get("method", ""),
            "path": event.get("path", ""),
            "status": event.get("status", ""),
            "user_agent": event.get("user_agent", ""),
        }
        handle.write(json.dumps(summary, ensure_ascii=True) + "\n")
    if not recent:
        handle.write("none\n")
PY

echo "Admin console review report written: ${report_file}"
