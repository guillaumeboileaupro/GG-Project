#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
LOG_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${LOG_DIR}"

SYNC_EXPR="${STORAGE_REDUNDANCY_SYNC_CRON:-*/10 * * * *}"
VERIFY_EXPR="${STORAGE_REDUNDANCY_VERIFY_CRON:-25 2 * * *}"

SYNC_LINE="${SYNC_EXPR} cd ${ROOT_DIR} && make storage-redundancy-sync >> ${LOG_DIR}/storage-redundancy-sync.log 2>&1"
VERIFY_LINE="${VERIFY_EXPR} cd ${ROOT_DIR} && make storage-redundancy-verify >> ${LOG_DIR}/storage-redundancy-verify.log 2>&1"

tmp="$(mktemp)"
crontab -l 2>/dev/null | grep -v 'storage-redundancy-sync' | grep -v 'storage-redundancy-verify' >"${tmp}" || true
echo "${SYNC_LINE}" >>"${tmp}"
echo "${VERIFY_LINE}" >>"${tmp}"
crontab "${tmp}"
rm -f "${tmp}"

echo "Installed storage redundancy cron jobs:"
crontab -l | grep 'storage-redundancy-' || true
