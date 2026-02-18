#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
LOG_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${LOG_DIR}"

# Run every 30 minutes and keep an append-only audit log.
CRON_LINE="*/30 * * * * cd ${ROOT_DIR} && make security-audit >> ${LOG_DIR}/security-audit.log 2>&1"

tmp="$(mktemp)"
crontab -l 2>/dev/null | grep -v 'make security-audit' >"${tmp}" || true
echo "${CRON_LINE}" >>"${tmp}"
crontab "${tmp}"
rm -f "${tmp}"

echo "Installed cron job:"
crontab -l | grep 'make security-audit' || true
