#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT_DIR}/scripts/security/storage_redundancy_lib.sh"

prepare_redundancy_layout
if [[ "${REDUNDANCY_ENABLED}" -eq 0 ]]; then
  echo "Storage redundancy inactive (${REDUNDANCY_STATUS_REASON}). Repair is not available."
  echo "Detected storage volumes: ${DETECTED_VOLUME_COUNT}"
  exit 1
fi

TARGET_TOKEN="${TARGET_VOLUME:-${1:-}}"
if [[ -z "${TARGET_TOKEN}" ]]; then
  echo "Usage: TARGET_VOLUME=<volume> make storage-redundancy-repair"
  echo "or:    make storage-redundancy-repair target=<volume>"
  exit 1
fi

SOURCE_TOKEN="${SOURCE_VOLUME:-${2:-${PRIMARY_VOLUME}}}"
TARGET_VOLUME="$(resolve_volume_name "${TARGET_TOKEN}" || true)"
SOURCE_VOLUME="$(resolve_volume_name "${SOURCE_TOKEN}" || true)"

if [[ -z "${TARGET_VOLUME}" ]]; then
  echo "Unknown target volume: ${TARGET_TOKEN}" >&2
  exit 1
fi
if [[ -z "${SOURCE_VOLUME}" ]]; then
  echo "Unknown source volume: ${SOURCE_TOKEN}" >&2
  exit 1
fi
if [[ "${TARGET_VOLUME}" == "${SOURCE_VOLUME}" ]]; then
  echo "Source and target volumes must be different." >&2
  exit 1
fi

echo "Storage redundancy repair"
echo "Source: ${SOURCE_VOLUME}"
echo "Target: ${TARGET_VOLUME}"
sync_volume_exact "${SOURCE_VOLUME}" "${TARGET_VOLUME}"
verify_volume_pair "${SOURCE_VOLUME}" "${TARGET_VOLUME}"

write_redundancy_state "last-repair.env" "ok"
echo "Repair completed successfully."
