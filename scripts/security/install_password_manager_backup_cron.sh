#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${LOG_DIR}"

SCHEDULE="${PASSWORD_MANAGER_BACKUP_CRON:-20 2 * * *}"
KEY_FILE="${BACKUP_ENCRYPTION_KEY_FILE:-${ROOT_DIR}/.secrets/backup_encryption.key}"
CRON_LINE="${SCHEDULE} cd ${ROOT_DIR} && BACKUP_ENCRYPTION_KEY_FILE=${KEY_FILE} make password-manager-backup-encrypted >> ${LOG_DIR}/password-manager-backup.log 2>&1"

tmp="$(mktemp)"
crontab -l 2>/dev/null | grep -v 'password-manager-backup-encrypted' | grep -v 'password-manager-backup.log' >"${tmp}" || true
echo "${CRON_LINE}" >>"${tmp}"
crontab "${tmp}"
rm -f "${tmp}"

echo "Installed password manager backup cron:"
crontab -l | grep 'password-manager-backup-encrypted' || true
