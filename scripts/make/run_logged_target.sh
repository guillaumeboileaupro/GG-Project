#!/usr/bin/env bash

set -euo pipefail

usage() {
  echo "Usage: $0 <target> -- <command> [args...]" >&2
  exit 2
}

json_escape() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//\"/\\\"}"
  value="${value//$'\n'/\\n}"
  value="${value//$'\r'/\\r}"
  value="${value//$'\t'/\\t}"
  printf '%s' "$value"
}

append_log_line() {
  local file_path="$1"
  local json_line="$2"

  if command -v flock >/dev/null 2>&1; then
    (
      flock -x 9
      printf '%s\n' "$json_line" >&9
    ) 9>>"$file_path"
  else
    printf '%s\n' "$json_line" >>"$file_path"
  fi
}

if [ $# -lt 3 ]; then
  usage
fi

target_name="$1"
shift

if [ "${1:-}" != "--" ]; then
  usage
fi
shift

if [ $# -eq 0 ]; then
  usage
fi

log_file="${MAKE_LOG_FILE:-${MAKE_LOG_DIR:-.make-logs}/history.jsonl}"
mirror_log_file="${MAKE_LOG_MIRROR_FILE:-scripts/make/logs/history.jsonl}"
mkdir -p "$(dirname "$log_file")"

started_at="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
started_epoch="$(date +%s)"
requested_goals="${MAKECMDGOALS:-$target_name}"
user_name="${SUDO_USER:-${USER:-unknown}}"
host_name="$(hostname 2>/dev/null || printf 'unknown')"
command_rendered="$(printf '%q ' "$@")"
command_rendered="${command_rendered% }"

set +e
"$@"
exit_code=$?
set -e

ended_at="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
ended_epoch="$(date +%s)"
duration_sec=$((ended_epoch - started_epoch))

if [ "$exit_code" -eq 0 ]; then
  status="success"
else
  status="failure"
fi

run_id="${started_epoch}-$$-${RANDOM}"
json_line="$(printf '{"runId":"%s","startedAt":"%s","endedAt":"%s","target":"%s","requestedGoals":"%s","status":"%s","exitCode":%d,"durationSec":%d,"cwd":"%s","user":"%s","host":"%s","command":"%s"}' \
  "$(json_escape "$run_id")" \
  "$(json_escape "$started_at")" \
  "$(json_escape "$ended_at")" \
  "$(json_escape "$target_name")" \
  "$(json_escape "$requested_goals")" \
  "$(json_escape "$status")" \
  "$exit_code" \
  "$duration_sec" \
  "$(json_escape "$PWD")" \
  "$(json_escape "$user_name")" \
  "$(json_escape "$host_name")" \
  "$(json_escape "$command_rendered")")"

append_log_line "$log_file" "$json_line"

if [ -n "$mirror_log_file" ] && [ "$mirror_log_file" != "$log_file" ]; then
  mkdir -p "$(dirname "$mirror_log_file")"
  append_log_line "$mirror_log_file" "$json_line"
fi

exit "$exit_code"
