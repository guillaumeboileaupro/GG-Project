#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
CONTAINER="${PROJECT}_vaultwarden"
WINDOW="${PASSWORD_MANAGER_ADMIN_REVIEW_WINDOW:-168h}"
REPORT_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${REPORT_DIR}"

ts="$(date -u +%Y%m%dT%H%M%SZ)"
report_file="${REPORT_DIR}/password-manager-admin-review-${ts}.log"

if ! docker inspect "${CONTAINER}" >/dev/null 2>&1; then
  echo "Vaultwarden container not found: ${CONTAINER}" >&2
  exit 1
fi

tmp_logs="$(mktemp)"
trap 'rm -f "${tmp_logs}"' EXIT

docker logs --since "${WINDOW}" "${CONTAINER}" >"${tmp_logs}" 2>&1 || true

login_regex='login|identity/connect/token|two-factor|2fa|admin|invite|member|failed|invalid token'

total_lines="$(wc -l < "${tmp_logs}" | tr -d ' ')"
selected_lines="$(grep -Eic "${login_regex}" "${tmp_logs}" || true)"
fail_lines="$(grep -Eic 'failed|invalid|denied|error' "${tmp_logs}" || true)"

{
  echo "timestamp=${ts}"
  echo "container=${CONTAINER}"
  echo "window=${WINDOW}"
  echo "total_log_lines=${total_lines}"
  echo "auth_admin_related_lines=${selected_lines}"
  echo "error_like_lines=${fail_lines}"
  echo
  echo "Top 20 matching lines:"
  grep -Ei "${login_regex}" "${tmp_logs}" | tail -n 20 || true
} > "${report_file}"

echo "Admin review report written: ${report_file}"
