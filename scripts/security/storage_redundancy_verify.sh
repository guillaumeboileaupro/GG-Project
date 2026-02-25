#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT_DIR}/scripts/security/storage_redundancy_lib.sh"

prepare_redundancy_layout
if [[ "${REDUNDANCY_ENABLED}" -eq 0 ]]; then
  echo "Storage redundancy inactive (${REDUNDANCY_STATUS_REASON}). Nothing to verify."
  echo "Detected storage volumes: ${DETECTED_VOLUME_COUNT}"
  exit 0
fi

echo "Storage redundancy verify"
echo "Primary volume: ${PRIMARY_VOLUME}"
echo "Mirror volumes: ${MIRROR_VOLUMES[*]}"

for mirror_volume in "${MIRROR_VOLUMES[@]}"; do
  echo "Verify ${PRIMARY_VOLUME} <-> ${mirror_volume}"
  verify_volume_pair "${PRIMARY_VOLUME}" "${mirror_volume}"
done

write_redundancy_state "last-verify.env" "ok"
echo "Storage redundancy verification passed."
