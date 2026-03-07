#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${LOG_DIR}"

SCHEDULE="${PASSWORD_MANAGER_ADMIN_REVIEW_CRON:-15 8 * * 1}"
CRON_LINE="${SCHEDULE} cd ${ROOT_DIR} && make password-manager-admin-review >> ${LOG_DIR}/password-manager-admin-review.log 2>&1"

tmp="$(mktemp)"
crontab -l 2>/dev/null | grep -v 'password-manager-admin-review' >"${tmp}" || true
echo "${CRON_LINE}" >>"${tmp}"
crontab "${tmp}"
rm -f "${tmp}"

echo "Installed password manager admin review cron:"
crontab -l | grep 'password-manager-admin-review' || true
