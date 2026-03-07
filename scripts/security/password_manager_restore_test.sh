#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
BACKUP_ROOT="${BACKUP_ROOT:-${ROOT_DIR}/docs/backups}"
KEY_FILE="${BACKUP_ENCRYPTION_KEY_FILE:-${ROOT_DIR}/.secrets/backup_encryption.key}"
SOURCE="${BACKUP_SOURCE:-${BACKUP_SNAPSHOT:-}}"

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

resolve_latest_snapshot() {
  if [[ -L "${BACKUP_ROOT}/latest" ]]; then
    readlink -f "${BACKUP_ROOT}/latest"
    return 0
  fi
  find "${BACKUP_ROOT}" -mindepth 1 -maxdepth 1 -type d -name '20*' | sort | tail -n1
}

resolve_encrypted_source() {
  if [[ -L "${BACKUP_ROOT}/latest-encrypted" ]]; then
    local latest_dir
    latest_dir="$(readlink -f "${BACKUP_ROOT}/latest-encrypted")"
    if [[ -f "${latest_dir}/full-snapshot.tar.gz.enc" ]]; then
      printf '%s' "${latest_dir}/full-snapshot.tar.gz.enc"
      return 0
    fi
  fi

  find "${BACKUP_ROOT}" -type f -name 'full-snapshot.tar.gz.enc' | sort | tail -n1
}

if [[ -z "${SOURCE}" ]]; then
  SOURCE="$(resolve_encrypted_source)"
fi
if [[ -z "${SOURCE}" ]]; then
  SOURCE="$(resolve_latest_snapshot)"
fi
if [[ -z "${SOURCE}" ]]; then
  echo "No backup source found. Run make password-manager-backup-encrypted first." >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
TMP_ARCHIVE="${TMP_DIR}/full-snapshot.tar.gz"
TMP_EXTRACT="${TMP_DIR}/snapshot"
TMP_VAULT="${TMP_DIR}/vault-data"
TMP_VOLUME="${PROJECT}_vaultwarden_restore_smoke_$(date +%s)"

cleanup() {
  docker volume rm "${TMP_VOLUME}" >/dev/null 2>&1 || true
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

mkdir -p "${TMP_EXTRACT}" "${TMP_VAULT}"

if [[ -f "${SOURCE}" && "${SOURCE}" == *.enc ]]; then
  PASSPHRASE="$(read_passphrase)"
  openssl enc -d \
    -aes-256-cbc \
    -pbkdf2 \
    -iter 200000 \
    -pass "pass:${PASSPHRASE}" \
    -in "${SOURCE}" \
    -out "${TMP_ARCHIVE}"
  tar -xzf "${TMP_ARCHIVE}" -C "${TMP_EXTRACT}"
elif [[ -d "${SOURCE}" ]]; then
  cp -a "${SOURCE}"/. "${TMP_EXTRACT}/"
else
  echo "Invalid BACKUP_SOURCE: ${SOURCE}" >&2
  exit 1
fi

VAULT_ARCHIVE="${TMP_EXTRACT}/${PROJECT}_vaultwarden_data.tar.gz"
if [[ ! -f "${VAULT_ARCHIVE}" ]]; then
  VAULT_ARCHIVE="$(find "${TMP_EXTRACT}" -maxdepth 1 -type f -name '*vaultwarden_data.tar.gz' | head -n1 || true)"
fi

if [[ -z "${VAULT_ARCHIVE}" || ! -f "${VAULT_ARCHIVE}" ]]; then
  echo "Vaultwarden volume archive not found in snapshot." >&2
  exit 1
fi

tar -xzf "${VAULT_ARCHIVE}" -C "${TMP_VAULT}"

DB_PATH="${TMP_VAULT}/db.sqlite3"
if [[ ! -s "${DB_PATH}" ]]; then
  echo "Restore test failed: db.sqlite3 missing or empty." >&2
  exit 1
fi

if command -v sqlite3 >/dev/null 2>&1; then
  integrity="$(sqlite3 "${DB_PATH}" 'PRAGMA integrity_check;' | tr -d '\r' | head -n1)"
  if [[ "${integrity}" != "ok" ]]; then
    echo "Restore test failed: sqlite integrity check=${integrity}" >&2
    exit 1
  fi
fi

docker volume create "${TMP_VOLUME}" >/dev/null
docker run --rm \
  -v "${TMP_VOLUME}:/restore" \
  -v "${TMP_VAULT}:/source:ro" \
  alpine:3.20 \
  sh -lc 'cp -a /source/. /restore/'

docker run --rm \
  -v "${TMP_VOLUME}:/restore" \
  alpine:3.20 \
  sh -lc 'test -s /restore/db.sqlite3'

file_count="$(find "${TMP_VAULT}" -type f | wc -l | tr -d ' ')"
db_size="$(du -h "${DB_PATH}" | awk '{print $1}')"

echo "Password manager restore test passed."
echo "Source: ${SOURCE}"
echo "Vault archive: $(basename "${VAULT_ARCHIVE}")"
echo "Files restored: ${file_count}"
echo "db.sqlite3 size: ${db_size}"
