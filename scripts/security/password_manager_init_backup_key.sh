#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
KEY_FILE="${BACKUP_ENCRYPTION_KEY_FILE:-${ROOT_DIR}/.secrets/backup_encryption.key}"

mkdir -p "$(dirname "${KEY_FILE}")"

if [[ -f "${KEY_FILE}" && "${FORCE_REGENERATE_KEY:-0}" != "1" ]]; then
  echo "Key file already exists: ${KEY_FILE}"
  echo "Use FORCE_REGENERATE_KEY=1 to replace it."
  exit 0
fi

umask 077
openssl rand -base64 48 > "${KEY_FILE}"
chmod 600 "${KEY_FILE}"

echo "Backup encryption key initialized: ${KEY_FILE}"
