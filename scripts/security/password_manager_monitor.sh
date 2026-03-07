#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
CONTAINER="${PROJECT}_vaultwarden"
VOLUME="${PROJECT}_vaultwarden_data"
WINDOW="${PASSWORD_MANAGER_MONITOR_WINDOW:-24h}"
AUTH_THRESHOLD="${PASSWORD_MANAGER_AUTH_ERROR_THRESHOLD:-30}"
DISK_THRESHOLD="${PASSWORD_MANAGER_DISK_USAGE_THRESHOLD:-85}"
STRICT_MODE="${PASSWORD_MANAGER_MONITOR_STRICT:-0}"
REPORT_DIR="${ROOT_DIR}/docs/security"
REPORT_FILE="${REPORT_DIR}/password-manager-monitor.latest"

mkdir -p "${REPORT_DIR}"

if ! docker inspect "${CONTAINER}" >/dev/null 2>&1; then
  {
    echo "timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "container=${CONTAINER}"
    echo "running=false"
    echo "health=missing"
    echo "auth_status=unknown"
    echo "disk_status=unknown"
  } > "${REPORT_FILE}"
  echo "Vaultwarden container not found: ${CONTAINER}" >&2
  if [[ "${STRICT_MODE}" == "1" ]]; then
    exit 1
  fi
  exit 0
fi

running="$(docker inspect -f '{{.State.Running}}' "${CONTAINER}" 2>/dev/null || echo false)"
health_raw="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "${CONTAINER}" 2>/dev/null || echo unknown)"
started_at="$(docker inspect -f '{{.State.StartedAt}}' "${CONTAINER}" 2>/dev/null || echo '')"

if [[ "${running}" != "true" ]]; then
  echo "Vaultwarden is not running." >&2
  if [[ "${STRICT_MODE}" == "1" ]]; then
    exit 2
  fi
  {
    echo "timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "container=${CONTAINER}"
    echo "running=false"
    echo "health=${health_raw}"
    echo "auth_status=unknown"
    echo "disk_status=unknown"
  } > "${REPORT_FILE}"
  exit 0
fi

uptime_seconds="0"
if [[ -n "${started_at}" ]]; then
  started_epoch="$(date -d "${started_at}" +%s 2>/dev/null || echo 0)"
  now_epoch="$(date +%s)"
  if [[ "${started_epoch}" -gt 0 ]]; then
    uptime_seconds="$((now_epoch - started_epoch))"
  fi
fi

tmp_logs="$(mktemp)"
trap 'rm -f "${tmp_logs}"' EXIT

docker logs --since "${WINDOW}" "${CONTAINER}" >"${tmp_logs}" 2>&1 || true

auth_regex='invalid username or password|login failed|authentication failed|invalid two-factor|token is invalid|invalid token'
auth_errors="$(grep -Eic "${auth_regex}" "${tmp_logs}" || true)"
error_lines="$(grep -Eic 'error|failed|panic|denied' "${tmp_logs}" || true)"

mountpoint="$(docker volume inspect -f '{{.Mountpoint}}' "${VOLUME}" 2>/dev/null || true)"
if [[ -z "${mountpoint}" ]]; then
  echo "Vaultwarden volume not found: ${VOLUME}" >&2
  if [[ "${STRICT_MODE}" == "1" ]]; then
    exit 3
  fi
  mountpoint="n/a"
fi

volume_size="$(du -sh "${mountpoint}" 2>/dev/null | awk '{print $1}' || echo 'n/a')"
disk_line="$(df -h "${mountpoint}" 2>/dev/null | awk 'NR==2 {print $1" "$5" used, "$4" free"}' || echo 'n/a')"
disk_used_pct="$(df -P "${mountpoint}" 2>/dev/null | awk 'NR==2 {gsub("%", "", $5); print $5}' || echo 0)"

auth_status="ok"
if [[ "${auth_errors}" -ge "${AUTH_THRESHOLD}" ]]; then
  auth_status="alert"
fi

disk_status="ok"
if [[ -n "${disk_used_pct}" && "${disk_used_pct}" -ge "${DISK_THRESHOLD}" ]]; then
  disk_status="alert"
fi

{
  echo "timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "container=${CONTAINER}"
  echo "running=${running}"
  echo "health=${health_raw}"
  echo "uptime_seconds=${uptime_seconds}"
  echo "window=${WINDOW}"
  echo "auth_errors=${auth_errors}"
  echo "error_lines=${error_lines}"
  echo "auth_status=${auth_status}"
  echo "volume=${VOLUME}"
  echo "volume_size=${volume_size}"
  echo "disk=${disk_line}"
  echo "disk_status=${disk_status}"
  echo "disk_used_pct=${disk_used_pct}"
} > "${REPORT_FILE}"

echo "== Password Manager Monitoring =="
cat "${REPORT_FILE}"

if [[ "${auth_status}" == "alert" || "${disk_status}" == "alert" ]]; then
  echo "Monitoring alerts detected." >&2
  if [[ "${STRICT_MODE}" == "1" ]]; then
    exit 4
  fi
fi
