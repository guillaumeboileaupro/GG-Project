#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

INFRA_ENV_FILE="${INFRA_ENV_FILE:-}"
if [[ -z "${INFRA_ENV_FILE}" ]]; then
  if [[ -f "personal-cloud-infra/.env.local" ]]; then
    INFRA_ENV_FILE="personal-cloud-infra/.env.local"
  elif [[ -f "personal-cloud-infra/.env" ]]; then
    INFRA_ENV_FILE="personal-cloud-infra/.env"
  elif [[ -f "personal-cloud-infra/.env.prod" ]]; then
    INFRA_ENV_FILE="personal-cloud-infra/.env.prod"
  else
    INFRA_ENV_FILE="personal-cloud-infra/.env.local"
  fi
fi

read_env() {
  local key="$1"
  local line
  if [[ ! -f "${INFRA_ENV_FILE}" ]]; then
    echo ""
    return 0
  fi
  line="$(grep -E "^${key}=" "${INFRA_ENV_FILE}" 2>/dev/null | tail -n1 || true)"
  if [[ -z "${line}" ]]; then
    echo ""
    return 0
  fi
  echo "${line#*=}"
}

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  echo "${value}"
}

uniq_csv() {
  local raw="$1"
  echo "${raw}" | tr ',' '\n' | sed '/^$/d' | awk '!seen[$0]++' | paste -sd ',' -
}

contains_csv_value() {
  local csv="$1"
  local value="$2"
  [[ ",${csv}," == *",${value},"* ]]
}

resolve_host_with_dig() {
  local host="$1"
  {
    dig +short CNAME "${host}" 2>/dev/null || true
    dig +short A "${host}" 2>/dev/null || true
    dig +short AAAA "${host}" 2>/dev/null || true
  } | tr -d '\r' | sed 's/\.$//' | sed '/^$/d' | awk '!seen[$0]++' | paste -sd ',' -
}

resolve_host_with_nslookup() {
  local host="$1"
  nslookup "${host}" 2>/dev/null \
    | awk 'BEGIN{capture=0} /^Name:[[:space:]]/{capture=1} capture && /^Address:[[:space:]]/{print $2}' \
    | tr -d '\r' \
    | sed '/^$/d' \
    | awk '!seen[$0]++' \
    | paste -sd ',' -
}

resolve_host() {
  local host="$1"
  if command -v dig >/dev/null 2>&1; then
    resolve_host_with_dig "${host}"
    return 0
  fi
  if command -v nslookup >/dev/null 2>&1; then
    resolve_host_with_nslookup "${host}"
    return 0
  fi
  return 1
}

is_true() {
  local value
  value="$(trim "$1" | tr '[:upper:]' '[:lower:]')"
  [[ "${value}" == "1" || "${value}" == "true" || "${value}" == "yes" || "${value}" == "on" ]]
}

DOMAIN_BASE="$(trim "${DOMAIN_BASE:-$(read_env DOMAIN_BASE)}")"
if [[ -z "${DOMAIN_BASE}" ]]; then
  echo "ERROR: DOMAIN_BASE is not set (env var or ${INFRA_ENV_FILE})"
  exit 1
fi

ENV_MODE="$(trim "${ENV_MODE:-$(read_env ENV)}" | tr '[:upper:]' '[:lower:]')"
if [[ -z "${ENV_MODE}" ]]; then
  ENV_MODE="local"
fi

DOMAIN_DNS_ENFORCE="${DOMAIN_DNS_ENFORCE:-}"
STRICT_MODE=0
if is_true "${DOMAIN_DNS_ENFORCE}"; then
  STRICT_MODE=1
elif [[ "${ENV_MODE}" == "prod" || "${ENV_MODE}" == "production" ]]; then
  STRICT_MODE=1
fi

ROOT_DOMAIN="${ROOT_DOMAIN:-${DOMAIN_BASE}}"
WWW_DOMAIN="${WWW_DOMAIN:-www.${DOMAIN_BASE}}"
API_DOMAIN="${API_DOMAIN:-api.${DOMAIN_BASE}}"
EXPECTED_PUBLIC_IP="$(trim "${EXPECTED_PUBLIC_IP:-$(read_env EXPECTED_PUBLIC_IP)}")"

FAILURES=0
WARNINGS=0
STATUS="pass"
DNSSEC_ENABLED="unknown"

ROOT_RECORDS=""
WWW_RECORDS=""
API_RECORDS=""

OVH_PARKING_IPS="213.186.33.5,213.186.33.11"

timestamp="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
echo "== Domain DNS Check =="
echo "timestamp=${timestamp}"
echo "env_file=${INFRA_ENV_FILE}"
echo "env_mode=${ENV_MODE}"
echo "strict_mode=${STRICT_MODE}"
echo "domain_base=${DOMAIN_BASE}"
echo "root_domain=${ROOT_DOMAIN}"
echo "www_domain=${WWW_DOMAIN}"
echo "api_domain=${API_DOMAIN}"
if [[ -n "${EXPECTED_PUBLIC_IP}" ]]; then
  echo "expected_public_ip=${EXPECTED_PUBLIC_IP}"
fi

if ! command -v dig >/dev/null 2>&1 && ! command -v nslookup >/dev/null 2>&1; then
  echo "FAIL no DNS tool found (install 'dnsutils' for dig or 'bind9-host' for nslookup)"
  echo "status=fail"
  echo "failures=1"
  echo "warnings=0"
  exit 1
fi

register_host_issue() {
  local message="$1"
  if [[ "${STRICT_MODE}" == "1" ]]; then
    echo "FAIL ${message}"
    FAILURES=$((FAILURES + 1))
  else
    echo "WARN ${message}"
    WARNINGS=$((WARNINGS + 1))
  fi
}

check_host() {
  local label="$1"
  local host="$2"
  local records
  records="$(resolve_host "${host}" || true)"
  records="$(uniq_csv "${records}")"

  echo "${label}_records=${records:-none}"

  if [[ -z "${records}" ]]; then
    register_host_issue "${host}: no DNS record resolved"
    return 0
  fi

  local parking_ip
  IFS=',' read -r -a parking_ips <<<"${OVH_PARKING_IPS}"
  for parking_ip in "${parking_ips[@]}"; do
    if contains_csv_value "${records}" "${parking_ip}"; then
      register_host_issue "${host}: resolves to OVH parking IP (${parking_ip})"
      break
    fi
  done

  if [[ -n "${EXPECTED_PUBLIC_IP}" ]] && ! contains_csv_value "${records}" "${EXPECTED_PUBLIC_IP}"; then
    echo "WARN ${host}: does not include EXPECTED_PUBLIC_IP (${EXPECTED_PUBLIC_IP})"
    WARNINGS=$((WARNINGS + 1))
  fi
}

ROOT_RECORDS="$(resolve_host "${ROOT_DOMAIN}" || true)"
ROOT_RECORDS="$(uniq_csv "${ROOT_RECORDS}")"
check_host "root" "${ROOT_DOMAIN}"

WWW_RECORDS="$(resolve_host "${WWW_DOMAIN}" || true)"
WWW_RECORDS="$(uniq_csv "${WWW_RECORDS}")"
check_host "www" "${WWW_DOMAIN}"

API_RECORDS="$(resolve_host "${API_DOMAIN}" || true)"
API_RECORDS="$(uniq_csv "${API_RECORDS}")"
check_host "api" "${API_DOMAIN}"

if command -v dig >/dev/null 2>&1; then
  ds_records="$(dig +short DS "${DOMAIN_BASE}" 2>/dev/null | sed '/^$/d' | paste -sd ',' -)"
  if [[ -n "${ds_records}" ]]; then
    DNSSEC_ENABLED="true"
    echo "dnssec_ds_records=${ds_records}"
  else
    DNSSEC_ENABLED="false"
    echo "WARN DNSSEC DS record missing for ${DOMAIN_BASE}"
    WARNINGS=$((WARNINGS + 1))
  fi
else
  echo "WARN dig not installed: DNSSEC DS check skipped"
  WARNINGS=$((WARNINGS + 1))
fi

if [[ ${FAILURES} -gt 0 ]]; then
  STATUS="fail"
elif [[ ${WARNINGS} -gt 0 ]]; then
  STATUS="warn"
fi

echo "dnssec_enabled=${DNSSEC_ENABLED}"
echo "status=${STATUS}"
echo "failures=${FAILURES}"
echo "warnings=${WARNINGS}"

if [[ ${FAILURES} -gt 0 ]]; then
  exit 1
fi
exit 0
