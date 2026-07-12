#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
LOG_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${LOG_DIR}"

SCHEDULE="${ADMIN_CONSOLE_REVIEW_CRON:-*/15 * * * *}"
CRON_LINE="${SCHEDULE} cd ${ROOT_DIR} && make admin-console-review >> ${LOG_DIR}/admin-console-review.log 2>&1"

tmp="$(mktemp)"
crontab -l 2>/dev/null | grep -v 'make admin-console-review' | grep -v 'admin-console-review.log' >"${tmp}" || true
echo "${CRON_LINE}" >>"${tmp}"
crontab "${tmp}"
rm -f "${tmp}"

echo "Installed admin console review cron:"
crontab -l | grep 'make admin-console-review' || true
