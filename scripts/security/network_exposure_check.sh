#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

ALLOWED_PUBLIC_TCP_PORTS="${ALLOWED_PUBLIC_TCP_PORTS:-80,443}"
SENSITIVE_TCP_PORTS="${SENSITIVE_TCP_PORTS:-2375,2376,27017,27018,6379,6380,3306,5432,9200,9300}"
STRICT_PUBLIC_EXPOSURE="${STRICT_PUBLIC_EXPOSURE:-false}"

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  echo "${value}"
}

is_true() {
  local value
  value="$(trim "$1" | tr '[:upper:]' '[:lower:]')"
  [[ "${value}" == "1" || "${value}" == "true" || "${value}" == "yes" || "${value}" == "on" ]]
}

contains_csv_value() {
  local csv="$1"
  local value="$2"
  [[ ",${csv}," == *",${value},"* ]]
}

normalize_csv_ports() {
  local raw="$1"
  echo "${raw}" \
    | tr ',' '\n' \
    | sed 's/[^0-9]//g' \
    | sed '/^$/d' \
    | awk '!seen[$0]++' \
    | paste -sd ',' -
}

is_loopback_addr() {
  local addr="$1"
  [[ "${addr}" == "localhost" || "${addr}" == 127.* || "${addr}" == "::1" || "${addr}" == ::ffff:127.* ]]
}

normalize_ss_addr_port() {
  local value="$1"
  local addr
  local port

  if [[ "${value}" =~ ^\[(.*)\]:(.*)$ ]]; then
    addr="${BASH_REMATCH[1]}"
    port="${BASH_REMATCH[2]}"
  else
    port="${value##*:}"
    addr="${value%:*}"
  fi

  addr="${addr#[}"
  addr="${addr%]}"
  echo "${addr}|${port}"
}

ALLOWED_PUBLIC_TCP_PORTS="$(normalize_csv_ports "${ALLOWED_PUBLIC_TCP_PORTS}")"
SENSITIVE_TCP_PORTS="$(normalize_csv_ports "${SENSITIVE_TCP_PORTS}")"

FAILURES=0
WARNINGS=0
STATUS="pass"

EXPOSED_PORTS=()
declare -A SEEN_EXPOSURE
declare -A SEEN_SENSITIVE

echo "== Network Exposure Check =="
echo "timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
echo "allowed_public_tcp_ports=${ALLOWED_PUBLIC_TCP_PORTS}"
echo "sensitive_tcp_ports=${SENSITIVE_TCP_PORTS}"

if ! command -v ss >/dev/null 2>&1; then
  echo "FAIL ss command is required"
  echo "status=fail"
  echo "failures=1"
  echo "warnings=0"
  exit 1
fi

ss_output_file="$(mktemp)"
ss_error_file="$(mktemp)"
cleanup() {
  rm -f "${ss_output_file}" "${ss_error_file}"
}
trap cleanup EXIT

if ! ss -ltnH >"${ss_output_file}" 2>"${ss_error_file}"; then
  ss_error="$(tr '\n' ' ' < "${ss_error_file}" | sed 's/[[:space:]]\+/ /g; s/^ //; s/ $//')"
  echo "FAIL unable to inspect listening sockets via ss${ss_error:+: ${ss_error}}"
  echo "status=fail"
  echo "failures=1"
  echo "warnings=0"
  exit 1
fi

while IFS= read -r local_addr_port; do
  [[ -z "${local_addr_port}" ]] && continue

  normalized="$(normalize_ss_addr_port "${local_addr_port}")"
  addr="${normalized%%|*}"
  port="${normalized##*|}"

  if ! [[ "${port}" =~ ^[0-9]+$ ]]; then
    continue
  fi

  if is_loopback_addr "${addr}"; then
    continue
  fi

  if [[ "${addr}" == "0.0.0.0" || "${addr}" == "::" || "${addr}" == "*" || -z "${addr}" ]]; then
    exposure_scope="public"
  else
    exposure_scope="bound"
  fi

  canonical_addr="${addr}"
  if [[ "${canonical_addr}" == "*" || "${canonical_addr}" == "::" || -z "${canonical_addr}" ]]; then
    canonical_addr="0.0.0.0"
  fi

  exposure_key="${canonical_addr}:${port}"
  if [[ -n "${SEEN_EXPOSURE[${exposure_key}]:-}" ]]; then
    continue
  fi
  SEEN_EXPOSURE["${exposure_key}"]=1
  EXPOSED_PORTS+=("${exposure_key}")

  if contains_csv_value "${SENSITIVE_TCP_PORTS}" "${port}"; then
    if [[ -z "${SEEN_SENSITIVE[${port}]:-}" ]]; then
      echo "FAIL sensitive TCP port exposed: ${addr}:${port}"
      FAILURES=$((FAILURES + 1))
      SEEN_SENSITIVE["${port}"]=1
    fi
    continue
  fi

  if contains_csv_value "${ALLOWED_PUBLIC_TCP_PORTS}" "${port}"; then
    echo "OK allowed exposed TCP port: ${addr}:${port}"
    continue
  fi

  if [[ "${exposure_scope}" == "public" ]] && is_true "${STRICT_PUBLIC_EXPOSURE}"; then
    echo "FAIL unexpected public TCP port: ${addr}:${port}"
    FAILURES=$((FAILURES + 1))
  else
    echo "WARN non-loopback TCP listener detected: ${addr}:${port}"
    WARNINGS=$((WARNINGS + 1))
  fi
done < <(awk '{print $4}' "${ss_output_file}")

if command -v docker >/dev/null 2>&1; then
  docker_public="$(docker ps --format '{{.Names}}\t{{.Ports}}' 2>/dev/null | grep '0\.0\.0\.0:' || true)"
  if [[ -n "${docker_public}" ]]; then
    echo "docker_public_bindings_detected=true"
    while IFS= read -r line; do
      [[ -z "${line}" ]] && continue
      name="${line%%$'\t'*}"
      ports="${line#*$'\t'}"
      echo "WARN docker service exposes host ports on 0.0.0.0: ${name} -> ${ports}"
      WARNINGS=$((WARNINGS + 1))
    done <<<"${docker_public}"
  else
    echo "docker_public_bindings_detected=false"
  fi
fi

if command -v sudo >/dev/null 2>&1 && sudo -n true >/dev/null 2>&1 && command -v ufw >/dev/null 2>&1; then
  ufw_status="$(sudo -n ufw status 2>/dev/null || true)"
  if ! echo "${ufw_status}" | grep -q 'Status: active'; then
    echo "WARN ufw is not active"
    WARNINGS=$((WARNINGS + 1))
  fi
fi

if [[ ${FAILURES} -gt 0 ]]; then
  STATUS="fail"
elif [[ ${WARNINGS} -gt 0 ]]; then
  STATUS="warn"
fi

if [[ ${#EXPOSED_PORTS[@]} -gt 0 ]]; then
  exposed_csv="$(printf '%s\n' "${EXPOSED_PORTS[@]}" | awk '!seen[$0]++' | paste -sd ',' -)"
else
  exposed_csv=""
fi

echo "exposed_non_loopback_tcp=${exposed_csv}"
echo "status=${STATUS}"
echo "failures=${FAILURES}"
echo "warnings=${WARNINGS}"

if [[ ${FAILURES} -gt 0 ]]; then
  exit 1
fi
exit 0
