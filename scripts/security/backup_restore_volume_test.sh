#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

BACKUP_ROOT="${BACKUP_ROOT:-${ROOT_DIR}/docs/backups}"
SNAPSHOT_PATH="${BACKUP_SNAPSHOT:-}"
RESTORE_ROOT="${RESTORE_ROOT:-}"
KEEP_RESTORE_DIR="${KEEP_RESTORE_DIR:-0}"

if [[ -z "${SNAPSHOT_PATH}" ]]; then
  SNAPSHOT_PATH="$(find "${BACKUP_ROOT}" -mindepth 1 -maxdepth 1 -type d -name '20*' | sort | tail -n1 || true)"
fi

if [[ -z "${SNAPSHOT_PATH}" || ! -d "${SNAPSHOT_PATH}" ]]; then
  echo "No backup snapshot found. Run make backup-create first." >&2
  exit 1
fi

archives=()
while IFS= read -r archive; do
  archives+=("${archive}")
done < <(find "${SNAPSHOT_PATH}" -maxdepth 1 -type f -name '*.tar.gz' | sort)

if [[ "${#archives[@]}" -eq 0 ]]; then
  echo "Invalid snapshot: no volume archive found in ${SNAPSHOT_PATH}" >&2
  exit 1
fi

if [[ -f "${SNAPSHOT_PATH}/SHA256SUMS" ]]; then
  (
    cd "${SNAPSHOT_PATH}"
    sha256sum -c SHA256SUMS
  )
fi

if [[ -z "${RESTORE_ROOT}" ]]; then
  RESTORE_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/gg-backup-restore-XXXXXX")"
else
  mkdir -p "${RESTORE_ROOT}"
fi

cleanup() {
  if [[ "${KEEP_RESTORE_DIR}" != "1" ]]; then
    rm -rf "${RESTORE_ROOT}"
  fi
}
trap cleanup EXIT

normalize_listing() {
  sed -e 's#^\./##' -e 's#/$##' -e '/^$/d' | sort -u
}

for archive in "${archives[@]}"; do
  archive_name="$(basename "${archive}")"
  restore_dir="${RESTORE_ROOT}/${archive_name%.tar.gz}"
  mkdir -p "${restore_dir}"

  echo "Restoring ${archive_name} into ${restore_dir}"
  tar -xzf "${archive}" -C "${restore_dir}"

  archive_listing_file="${RESTORE_ROOT}/${archive_name}.archive.lst"
  restored_listing_file="${RESTORE_ROOT}/${archive_name}.restored.lst"

  tar -tzf "${archive}" | normalize_listing > "${archive_listing_file}"
  find "${restore_dir}" -mindepth 1 -printf '%P\n' | normalize_listing > "${restored_listing_file}"

  if ! cmp -s "${archive_listing_file}" "${restored_listing_file}"; then
    echo "Restored file list mismatch for ${archive_name}" >&2
    diff -u "${archive_listing_file}" "${restored_listing_file}" || true
    exit 1
  fi

  restored_entries="$(wc -l < "${restored_listing_file}" | tr -d ' ')"
  echo "Validated ${archive_name}: ${restored_entries} restored paths"
done

echo "Volume restore test passed for snapshot: ${SNAPSHOT_PATH}"
if [[ "${KEEP_RESTORE_DIR}" == "1" ]]; then
  echo "Restored files kept in: ${RESTORE_ROOT}"
else
  echo "Temporary restore directory removed: ${RESTORE_ROOT}"
fi
