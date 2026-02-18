#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
LOG_DIR="${ROOT_DIR}/docs/security"
mkdir -p "${LOG_DIR}"

# Every day at 03:30: pull latest images and redeploy production stack.
CRON_LINE="30 3 * * * cd ${ROOT_DIR} && docker compose --env-file personal-cloud-infra/.env.prod -f personal-cloud-infra/docker-compose.yml -f personal-cloud-infra/docker-compose.prod.yml pull && docker compose --env-file personal-cloud-infra/.env.prod -f personal-cloud-infra/docker-compose.yml -f personal-cloud-infra/docker-compose.prod.yml up -d >> ${LOG_DIR}/docker-autoupdate.log 2>&1"

tmp="$(mktemp)"
crontab -l 2>/dev/null | grep -v 'docker-compose.prod.yml pull' | grep -v 'docker-autoupdate.log' >"${tmp}" || true
echo "${CRON_LINE}" >>"${tmp}"
crontab "${tmp}"
rm -f "${tmp}"

echo "Installed docker autoupdate cron job:"
crontab -l | grep 'docker-compose.prod.yml pull' || true
