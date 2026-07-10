#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

INFRA_ENV_FILE="${INFRA_ENV_FILE:-$(if [[ -f personal-cloud-infra/.env.local ]]; then echo personal-cloud-infra/.env.local; else echo personal-cloud-infra/.env; fi)}"
API_ENV_FILE="${API_ENV_FILE:-personal-cloud-api/.env}"
DRY_RUN="${DRY_RUN:-0}"
SYNC_MONGO="${SYNC_MONGO:-1}"
DISABLE_GITHUB_TOKEN="${DISABLE_GITHUB_TOKEN:-1}"
REPORT_DIR="${ROOT_DIR}/docs/security/runtime-secrets"
TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"

mkdir -p "${REPORT_DIR}"

if [[ ! -f "${INFRA_ENV_FILE}" ]]; then
  echo "Infra env file not found: ${INFRA_ENV_FILE}" >&2
  exit 1
fi

if [[ ! -f "${API_ENV_FILE}" ]]; then
  echo "API env file not found: ${API_ENV_FILE}" >&2
  exit 1
fi

gen_secret() {
  openssl rand -base64 48 | tr -d '\n'
}

replace_key() {
  local file="$1"
  local key="$2"
  local value="$3"
  KEY="${key}" VALUE="${value}" perl -0pi -e '
    my $k = $ENV{"KEY"};
    my $v = $ENV{"VALUE"};
    if ($_ =~ s/^\Q$k\E=.*/$k=$v/m) {
    } else {
      $_ .= "\n" unless $_ =~ /\n\z/;
      $_ .= "$k=$v\n";
    }
  ' "${file}"
}

backup_file() {
  local file="$1"
  local label
  label="$(printf '%s' "${file}" | sed 's#^./##; s#[^A-Za-z0-9._-]#_#g')"
  cp "${file}" "${REPORT_DIR}/${label}.${TIMESTAMP}.bak"
}

write_report() {
  local report_file="$1"
  {
    echo "timestamp=${TIMESTAMP}"
    echo "infra_env_file=${INFRA_ENV_FILE}"
    echo "api_env_file=${API_ENV_FILE}"
    echo "dry_run=${DRY_RUN}"
    echo "sync_mongo=${SYNC_MONGO}"
    echo "disable_github_token=${DISABLE_GITHUB_TOKEN}"
    echo "rotated_infra_keys=$(IFS=,; echo "${INFRA_KEYS[*]}")"
    echo "rotated_api_keys=$(IFS=,; echo "${API_KEYS[*]}")"
  } > "${report_file}"
}

INFRA_KEYS=(
  JWT_SECRET
  REFRESH_SECRET
  SESSION_SECRET
  MONGO_INITDB_ROOT_PASSWORD
  REDIS_PASSWORD
  MAILU_SECRET_KEY
  MAILU_ADMIN_PASSWORD
  SMTP_PASS
  ADMIN_PASSWORD
  TRAEFIK_DASHBOARD_PASS
  GOOGLE_TOKEN_ENCRYPTION_SALT
)

API_KEYS=(
  JWT_SECRET
  REFRESH_SECRET
  SESSION_SECRET
  MONGO_INITDB_ROOT_PASSWORD
  REDIS_PASSWORD
  SMTP_PASS
  ADMIN_PASSWORD
  GOOGLE_TOKEN_ENCRYPTION_SALT
)

JWT_SECRET="$(gen_secret)"
REFRESH_SECRET="$(gen_secret)"
SESSION_SECRET="$(gen_secret)"
MONGO_INITDB_ROOT_PASSWORD="$(gen_secret)"
REDIS_PASSWORD="$(gen_secret)"
MAILU_SECRET_KEY="$(gen_secret)"
MAILU_ADMIN_PASSWORD="$(gen_secret)"
SMTP_PASS="${MAILU_ADMIN_PASSWORD}"
ADMIN_PASSWORD="$(gen_secret)"
TRAEFIK_DASHBOARD_PASS="$(gen_secret)"
GOOGLE_TOKEN_ENCRYPTION_SALT="$(gen_secret)"

if [[ "${DRY_RUN}" == "1" ]]; then
  report_file="${REPORT_DIR}/runtime-secret-rotation-${TIMESTAMP}.dry-run.log"
  write_report "${report_file}"
  echo "Dry-run only. Planned report: ${report_file}"
  exit 0
fi

backup_file "${INFRA_ENV_FILE}"
backup_file "${API_ENV_FILE}"

replace_key "${INFRA_ENV_FILE}" JWT_SECRET "${JWT_SECRET}"
replace_key "${INFRA_ENV_FILE}" REFRESH_SECRET "${REFRESH_SECRET}"
replace_key "${INFRA_ENV_FILE}" SESSION_SECRET "${SESSION_SECRET}"
replace_key "${INFRA_ENV_FILE}" MONGO_INITDB_ROOT_PASSWORD "${MONGO_INITDB_ROOT_PASSWORD}"
replace_key "${INFRA_ENV_FILE}" REDIS_PASSWORD "${REDIS_PASSWORD}"
replace_key "${INFRA_ENV_FILE}" MAILU_SECRET_KEY "${MAILU_SECRET_KEY}"
replace_key "${INFRA_ENV_FILE}" MAILU_ADMIN_PASSWORD "${MAILU_ADMIN_PASSWORD}"
replace_key "${INFRA_ENV_FILE}" SMTP_PASS "${SMTP_PASS}"
replace_key "${INFRA_ENV_FILE}" ADMIN_PASSWORD "${ADMIN_PASSWORD}"
replace_key "${INFRA_ENV_FILE}" TRAEFIK_DASHBOARD_PASS "${TRAEFIK_DASHBOARD_PASS}"
replace_key "${INFRA_ENV_FILE}" GOOGLE_TOKEN_ENCRYPTION_SALT "${GOOGLE_TOKEN_ENCRYPTION_SALT}"

replace_key "${API_ENV_FILE}" JWT_SECRET "${JWT_SECRET}"
replace_key "${API_ENV_FILE}" REFRESH_SECRET "${REFRESH_SECRET}"
replace_key "${API_ENV_FILE}" SESSION_SECRET "${SESSION_SECRET}"
replace_key "${API_ENV_FILE}" MONGO_INITDB_ROOT_PASSWORD "${MONGO_INITDB_ROOT_PASSWORD}"
replace_key "${API_ENV_FILE}" REDIS_PASSWORD "${REDIS_PASSWORD}"
replace_key "${API_ENV_FILE}" SMTP_PASS "${SMTP_PASS}"
replace_key "${API_ENV_FILE}" ADMIN_PASSWORD "${ADMIN_PASSWORD}"
replace_key "${API_ENV_FILE}" GOOGLE_TOKEN_ENCRYPTION_SALT "${GOOGLE_TOKEN_ENCRYPTION_SALT}"

if [[ "${DISABLE_GITHUB_TOKEN}" == "1" ]]; then
  replace_key "${INFRA_ENV_FILE}" GITHUB_API_TOKEN "not_configured"
  replace_key "${API_ENV_FILE}" GITHUB_API_TOKEN "not_configured"
fi

TRAEFIK_DASHBOARD_USER="$(grep -E '^TRAEFIK_DASHBOARD_USER=' "${INFRA_ENV_FILE}" | tail -n1 | cut -d= -f2- || true)"
TRAEFIK_DASHBOARD_USER="${TRAEFIK_DASHBOARD_USER:-admin}"
TRAEFIK_DASHBOARD_USER="${TRAEFIK_DASHBOARD_USER}" TRAEFIK_DASHBOARD_PASS="${TRAEFIK_DASHBOARD_PASS}" \
  bash "${ROOT_DIR}/personal-cloud-infra/scripts/gen-basic-auth.sh" >/dev/null

if [[ "${SYNC_MONGO}" == "1" ]]; then
  INFRA_ENV_FILE="${INFRA_ENV_FILE}" bash "${ROOT_DIR}/scripts/docker/mongo_fix_auth.sh"
fi

report_file="${REPORT_DIR}/runtime-secret-rotation-${TIMESTAMP}.log"
write_report "${report_file}"

echo "Runtime secret rotation completed."
echo "Infra env updated: ${INFRA_ENV_FILE}"
echo "API env updated: ${API_ENV_FILE}"
echo "Report: ${report_file}"
echo "Next steps:"
echo "  1. bash scripts/security/env_audit.sh"
echo "  2. restart impacted services"
echo "  3. revalidate Google / SMTP if used"
