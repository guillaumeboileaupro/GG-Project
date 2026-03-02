#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
LOG_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${LOG_DIR}"

CRON_EXPR="${DOMAIN_DNS_CHECK_CRON:-*/20 * * * *}"
CRON_LINE="${CRON_EXPR} cd ${ROOT_DIR} && make domain-dns-check >> ${LOG_DIR}/domain-dns-check.log 2>&1"

tmp="$(mktemp)"
crontab -l 2>/dev/null | grep -v 'make domain-dns-check' >"${tmp}" || true
echo "${CRON_LINE}" >>"${tmp}"
crontab "${tmp}"
rm -f "${tmp}"

echo "Installed domain DNS check cron job:"
crontab -l | grep 'make domain-dns-check' || true
