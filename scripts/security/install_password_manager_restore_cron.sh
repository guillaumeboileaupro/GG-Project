#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${LOG_DIR}"

SCHEDULE="${PASSWORD_MANAGER_RESTORE_TEST_CRON:-40 3 * * 0}"
KEY_FILE="${BACKUP_ENCRYPTION_KEY_FILE:-${ROOT_DIR}/.secrets/backup_encryption.key}"
CRON_LINE="${SCHEDULE} cd ${ROOT_DIR} && BACKUP_ENCRYPTION_KEY_FILE=${KEY_FILE} make password-manager-restore-test >> ${LOG_DIR}/password-manager-restore-test.log 2>&1"

tmp="$(mktemp)"
crontab -l 2>/dev/null | grep -v 'password-manager-restore-test' | grep -v 'password-manager-restore-test.log' >"${tmp}" || true
echo "${CRON_LINE}" >>"${tmp}"
crontab "${tmp}"
rm -f "${tmp}"

echo "Installed password manager restore-test cron:"
crontab -l | grep 'password-manager-restore-test' || true
