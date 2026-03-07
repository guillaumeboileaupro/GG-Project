#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${LOG_DIR}"

SCHEDULE="${PASSWORD_MANAGER_MONITOR_CRON:-*/10 * * * *}"
CRON_LINE="${SCHEDULE} cd ${ROOT_DIR} && make password-manager-monitor >> ${LOG_DIR}/password-manager-monitor.log 2>&1"

tmp="$(mktemp)"
crontab -l 2>/dev/null | grep -v 'password-manager-monitor' | grep -v 'password-manager-monitor.log' >"${tmp}" || true
echo "${CRON_LINE}" >>"${tmp}"
crontab "${tmp}"
rm -f "${tmp}"

echo "Installed password manager monitoring cron:"
crontab -l | grep 'password-manager-monitor' || true
