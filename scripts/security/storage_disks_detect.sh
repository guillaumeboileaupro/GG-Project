#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "${ROOT_DIR}/scripts/security/storage_redundancy_lib.sh"

prepare_redundancy_layout

echo "project=${PROJECT}"
echo "detected_volume_count=${DETECTED_VOLUME_COUNT}"
echo "detected_volumes=$(IFS=,; echo "${DETECTED_VOLUMES[*]}")"
echo "redundancy_config_enabled=$( [[ "${REDUNDANCY_CONFIG_ENABLED}" -eq 1 ]] && echo true || echo false )"
echo "redundancy_active=$( [[ "${REDUNDANCY_ENABLED}" -eq 1 ]] && echo true || echo false )"
echo "redundancy_reason=${REDUNDANCY_STATUS_REASON}"
echo "redundancy_min_disks=${REDUNDANCY_MIN_DISKS}"

if command -v lsblk >/dev/null 2>&1; then
  mapfile -t host_disks < <(lsblk -dn -o TYPE,NAME | awk '$1=="disk"{print $2}')
  echo "host_disk_count=${#host_disks[@]}"
  echo "host_disks=$(IFS=,; echo "${host_disks[*]}")"
fi
