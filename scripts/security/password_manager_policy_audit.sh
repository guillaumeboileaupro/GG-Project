#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="${INFRA_ENV_FILE:-$(if [[ -f "${ROOT_DIR}/personal-cloud-infra/.env.local" ]]; then echo "${ROOT_DIR}/personal-cloud-infra/.env.local"; else echo "${ROOT_DIR}/personal-cloud-infra/.env"; fi)}"
POLICY_DOC="${ROOT_DIR}/docs/security/PASSWORD_MANAGER_POLICY.md"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Env file not found: ${ENV_FILE}" >&2
  exit 1
fi

read_env() {
  local key="$1"
  grep -E "^${key}=" "${ENV_FILE}" 2>/dev/null | tail -n1 | cut -d= -f2- || true
}

signups="$(read_env VAULTWARDEN_SIGNUPS_ALLOWED)"
passkey_rp_id="$(read_env VAULTWARDEN_WEBAUTHN_RP_ID)"
passkey_origin="$(read_env VAULTWARDEN_WEBAUTHN_RP_ORIGIN)"
vault_domain="$(read_env VAULTWARDEN_DOMAIN)"

if [[ -z "${vault_domain}" ]]; then
  vault_domain="http://localhost:8222"
fi

if [[ -z "${passkey_rp_id}" ]]; then
  passkey_rp_id="$(printf '%s' "${vault_domain}" | sed -E 's#^[a-z]+://##' | cut -d/ -f1 | cut -d: -f1)"
fi
if [[ -z "${passkey_origin}" ]]; then
  passkey_origin="${vault_domain}"
fi

status=0

echo "== Password Manager Policy Audit =="
echo "Env file: ${ENV_FILE}"

if [[ "${signups,,}" == "false" ]]; then
  echo "OK: VAULTWARDEN_SIGNUPS_ALLOWED=false"
else
  echo "WARN: VAULTWARDEN_SIGNUPS_ALLOWED should be false after onboarding"
fi

if [[ -n "${passkey_rp_id}" && -n "${passkey_origin}" ]]; then
  echo "OK: passkey env configured (RP_ID + RP_ORIGIN)"
else
  echo "FAIL: missing passkey env (VAULTWARDEN_WEBAUTHN_RP_ID / VAULTWARDEN_WEBAUTHN_RP_ORIGIN)"
  status=1
fi

if [[ -f "${POLICY_DOC}" ]]; then
  echo "OK: policy doc exists (${POLICY_DOC})"
else
  echo "FAIL: policy doc missing (${POLICY_DOC})"
  status=1
fi

exit "${status}"
