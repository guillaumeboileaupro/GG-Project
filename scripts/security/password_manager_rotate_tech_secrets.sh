#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

TARGET_ENV_FILE="${TARGET_ENV_FILE:-$(if [[ -f personal-cloud-infra/.env.local ]]; then echo personal-cloud-infra/.env.local; else echo personal-cloud-infra/.env; fi)}"
ROTATION_WINDOW_UTC="${ROTATION_WINDOW_UTC:-02:00-03:00}"
FORCE_ROTATION="${FORCE_ROTATION:-0}"
ROTATE_MONGO="${ROTATE_MONGO_PASSWORD:-0}"
REPORT_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${REPORT_DIR}"

if [[ ! -f "${TARGET_ENV_FILE}" ]]; then
  echo "Env file not found: ${TARGET_ENV_FILE}" >&2
  exit 1
fi

in_window() {
  local window="$1"
  local start end now
  start="${window%-*}"
  end="${window#*-}"
  now="$(date -u +%H:%M)"
  [[ "${now}" > "${start}" && "${now}" < "${end}" ]]
}

if [[ "${FORCE_ROTATION}" != "1" ]] && ! in_window "${ROTATION_WINDOW_UTC}"; then
  echo "Outside maintenance window (${ROTATION_WINDOW_UTC} UTC)."
  echo "Use FORCE_ROTATION=1 to bypass." 
  exit 0
fi

set_env_value() {
  local key="$1"
  local value="$2"
  local file="$3"
  local tmp
  tmp="$(mktemp)"
  awk -v k="${key}" -v v="${value}" -F= '
    BEGIN { done = 0 }
    /^[[:space:]]*#/ { print; next }
    $1 == k { print k "=" v; done = 1; next }
    { print }
    END { if (!done) print k "=" v }
  ' "${file}" > "${tmp}"
  mv "${tmp}" "${file}"
}

gen_secret() {
  openssl rand -base64 48 | tr -d '\n'
}

ts="$(date -u +%Y%m%dT%H%M%SZ)"
backup_copy="${REPORT_DIR}/$(basename "${TARGET_ENV_FILE}").${ts}.bak"
cp "${TARGET_ENV_FILE}" "${backup_copy}"

rotated_keys=(
  JWT_SECRET
  REFRESH_SECRET
  SESSION_SECRET
  VAULTWARDEN_ADMIN_TOKEN
)

if [[ "${ROTATE_MONGO}" == "1" ]]; then
  rotated_keys+=(MONGO_INITDB_ROOT_PASSWORD)
fi

for key in "${rotated_keys[@]}"; do
  set_env_value "${key}" "$(gen_secret)" "${TARGET_ENV_FILE}"
done

report_file="${REPORT_DIR}/secret-rotation-${ts}.log"
{
  echo "timestamp=${ts}"
  echo "target_env_file=${TARGET_ENV_FILE}"
  echo "backup_copy=${backup_copy}"
  echo "maintenance_window_utc=${ROTATION_WINDOW_UTC}"
  echo "rotated_keys=$(IFS=,; echo "${rotated_keys[*]}")"
} > "${report_file}"

echo "Secret rotation completed."
echo "Env updated: ${TARGET_ENV_FILE}"
echo "Backup copy: ${backup_copy}"
echo "Report: ${report_file}"
echo "Next step: make restart"
