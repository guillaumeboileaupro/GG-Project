#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

BACKUP_ROOT="${BACKUP_ROOT:-${ROOT_DIR}/docs/backups}"
KEY_FILE="${BACKUP_ENCRYPTION_KEY_FILE:-${ROOT_DIR}/.secrets/backup_encryption.key}"
SKIP_CREATE="${SKIP_CREATE_BACKUP:-0}"

read_passphrase() {
  if [[ -n "${BACKUP_ENCRYPTION_PASSPHRASE:-}" ]]; then
    printf '%s' "${BACKUP_ENCRYPTION_PASSPHRASE}"
    return 0
  fi

  if [[ -f "${KEY_FILE}" ]]; then
    head -n1 "${KEY_FILE}"
    return 0
  fi

  echo "Missing backup encryption secret." >&2
  echo "Set BACKUP_ENCRYPTION_PASSPHRASE or create ${KEY_FILE}." >&2
  exit 1
}

if [[ "${SKIP_CREATE}" != "1" ]]; then
  bash scripts/security/backup_create.sh
fi

resolve_snapshot() {
  if [[ -n "${BACKUP_SNAPSHOT:-}" ]]; then
    if [[ ! -d "${BACKUP_SNAPSHOT}" ]]; then
      echo "BACKUP_SNAPSHOT does not exist: ${BACKUP_SNAPSHOT}" >&2
      exit 1
    fi
    printf '%s' "${BACKUP_SNAPSHOT}"
    return 0
  fi

  if [[ -L "${BACKUP_ROOT}/latest" ]]; then
    local linked
    linked="$(readlink -f "${BACKUP_ROOT}/latest")"
    if [[ -d "${linked}" ]]; then
      printf '%s' "${linked}"
      return 0
    fi
  fi

  find "${BACKUP_ROOT}" -mindepth 1 -maxdepth 1 -type d -name '20*' | sort | tail -n1
}

SNAPSHOT_DIR="$(resolve_snapshot)"
if [[ -z "${SNAPSHOT_DIR}" || ! -d "${SNAPSHOT_DIR}" ]]; then
  echo "No backup snapshot found. Run make backup-create first." >&2
  exit 1
fi

PASSPHRASE="$(read_passphrase)"
ARCHIVE_PATH="${SNAPSHOT_DIR}/full-snapshot.tar.gz"
ENCRYPTED_PATH="${ARCHIVE_PATH}.enc"
CHECKSUM_PATH="${SNAPSHOT_DIR}/SHA256SUMS.encrypted"

# Create a deterministic full snapshot archive before encryption.
tar \
  --exclude='full-snapshot.tar.gz' \
  --exclude='full-snapshot.tar.gz.enc' \
  --exclude='SHA256SUMS.encrypted' \
  -C "${SNAPSHOT_DIR}" \
  -czf "${ARCHIVE_PATH}" \
  .

openssl enc \
  -aes-256-cbc \
  -pbkdf2 \
  -iter 200000 \
  -salt \
  -pass "pass:${PASSPHRASE}" \
  -in "${ARCHIVE_PATH}" \
  -out "${ENCRYPTED_PATH}"

sha256sum "${ENCRYPTED_PATH}" > "${CHECKSUM_PATH}"

if [[ "${KEEP_PLAINTEXT_ARCHIVE:-0}" != "1" ]]; then
  rm -f "${ARCHIVE_PATH}"
fi

ln -sfn "$(basename "${SNAPSHOT_DIR}")" "${BACKUP_ROOT}/latest-encrypted"

echo "Encrypted backup ready: ${ENCRYPTED_PATH}"
echo "Checksum file: ${CHECKSUM_PATH}"
