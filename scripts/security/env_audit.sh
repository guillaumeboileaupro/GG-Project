#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

red() { printf '\033[0;31m%s\033[0m\n' "$*"; }
green() { printf '\033[0;32m%s\033[0m\n' "$*"; }
yellow() { printf '\033[0;33m%s\033[0m\n' "$*"; }
blue() { printf '\033[0;34m%s\033[0m\n' "$*"; }

PLACEHOLDER_RE='(change_me|replace_with|replace_me|dev[_-]?|example(\.com)?|your_|default|admin$)'

get_value() {
  local file="$1"
  local key="$2"
  local line
  line="$(grep -E "^${key}=" "${file}" 2>/dev/null | tail -n1 || true)"
  if [[ -z "${line}" ]]; then
    echo ""
    return 0
  fi
  echo "${line#*=}"
}

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  echo "${s}"
}

is_placeholder() {
  local value
  value="$(trim "$1" | tr '[:upper:]' '[:lower:]')"
  [[ -z "${value}" ]] && return 0
  [[ "${value}" =~ ${PLACEHOLDER_RE} ]]
}

is_true() {
  local value
  value="$(trim "$1" | tr '[:upper:]' '[:lower:]')"
  [[ "${value}" == "1" || "${value}" == "true" || "${value}" == "yes" || "${value}" == "on" ]]
}

len() {
  local value="$1"
  echo -n "$value" | wc -c | tr -d ' '
}

files=("$@")
if [[ ${#files[@]} -eq 0 ]]; then
  default_candidates=(
    "personal-cloud-infra/.env"
    "personal-cloud-infra/.env.local"
    "personal-cloud-infra/.env.prod"
    "personal-cloud-api/.env"
  )
  for f in "${default_candidates[@]}"; do
    [[ -f "${f}" ]] && files+=("${f}")
  done
fi

if [[ ${#files[@]} -eq 0 ]]; then
  yellow "No runtime .env files found to audit."
  exit 0
fi

total_fail=0
total_warn=0
total_info=0

echo "== ENV Security Audit =="

for file in "${files[@]}"; do
  if [[ ! -f "${file}" ]]; then
    yellow "SKIP ${file}: not found"
    continue
  fi

  fail=0
  warn=0
  info=0
  issues=()

  base="$(basename "${file}")"
  mode="default"
  if [[ "${base}" == *".prod"* ]]; then
    mode="prod"
  elif [[ "${base}" == *".local"* ]]; then
    mode="local"
  fi
  env_mode="$(get_value "${file}" "ENV")"
  if [[ "$(trim "${env_mode}" | tr '[:upper:]' '[:lower:]')" == "production" ]]; then
    mode="prod"
  fi

  for key in JWT_SECRET REFRESH_SECRET SESSION_SECRET REDIS_PASSWORD MONGO_INITDB_ROOT_PASSWORD; do
  v="$(get_value "${file}" "${key}")"
  if [[ -z "$(trim "${v}")" ]]; then
    issues+=("FAIL missing ${key}")
    fail=$((fail + 1))
    continue
  fi
  if is_placeholder "${v}"; then
    issues+=("FAIL placeholder value for ${key}")
    fail=$((fail + 1))
  fi
  if [[ "$(len "${v}")" -lt 32 ]]; then
    issues+=("FAIL ${key} too short (<32)")
    fail=$((fail + 1))
  fi
  done

  reset_debug="$(get_value "${file}" "RESET_DEBUG_RETURN_CODE")"
  if is_true "${reset_debug}"; then
    issues+=("FAIL RESET_DEBUG_RETURN_CODE must be false")
    fail=$((fail + 1))
  fi

  oauth_pkce="$(get_value "${file}" "OAUTH_PKCE_REQUIRED")"
  if [[ -n "$(trim "${oauth_pkce}")" ]] && ! is_true "${oauth_pkce}"; then
    issues+=("FAIL OAUTH_PKCE_REQUIRED must stay true")
    fail=$((fail + 1))
  fi

  swagger_prod="$(get_value "${file}" "ENABLE_SWAGGER_IN_PROD")"
  if is_true "${swagger_prod}"; then
    issues+=("FAIL ENABLE_SWAGGER_IN_PROD should be false")
    fail=$((fail + 1))
  fi

  cors_origin="$(get_value "${file}" "CORS_ORIGIN")"
  cors_allowed="$(get_value "${file}" "CORS_ALLOWED_ORIGINS")"
  if [[ "$(trim "${cors_origin}")" == "*" || "${cors_allowed}" == *"*"* ]]; then
    issues+=("FAIL wildcard CORS detected")
    fail=$((fail + 1))
  fi

  bootstrap_enabled="$(get_value "${file}" "BOOTSTRAP_ADMIN_ENABLED")"
  admin_password="$(get_value "${file}" "ADMIN_PASSWORD")"
  if is_true "${bootstrap_enabled}"; then
    if [[ "$(len "${admin_password}")" -lt 12 ]]; then
      issues+=("FAIL ADMIN_PASSWORD too short while BOOTSTRAP_ADMIN_ENABLED=true")
      fail=$((fail + 1))
    fi
    if is_placeholder "${admin_password}"; then
      issues+=("FAIL placeholder ADMIN_PASSWORD while BOOTSTRAP_ADMIN_ENABLED=true")
      fail=$((fail + 1))
    fi
  fi

  force_https="$(get_value "${file}" "FORCE_HTTPS")"
  if [[ "${mode}" == "prod" ]]; then
    if [[ -z "$(trim "${force_https}")" ]] || ! is_true "${force_https}"; then
      issues+=("FAIL FORCE_HTTPS must be true in prod")
      fail=$((fail + 1))
    fi
  elif [[ -n "$(trim "${force_https}")" ]] && ! is_true "${force_https}"; then
    issues+=("INFO FORCE_HTTPS=false (acceptable only for local dev)")
    info=$((info + 1))
  fi

  strict_origin_check="$(get_value "${file}" "STRICT_ORIGIN_CHECK")"
  require_admin_mfa="$(get_value "${file}" "REQUIRE_ADMIN_MFA")"
  if [[ "${mode}" == "prod" ]]; then
    if [[ -z "$(trim "${strict_origin_check}")" ]] || ! is_true "${strict_origin_check}"; then
      issues+=("FAIL STRICT_ORIGIN_CHECK must be true in prod")
      fail=$((fail + 1))
    fi
    if [[ -z "$(trim "${require_admin_mfa}")" ]] || ! is_true "${require_admin_mfa}"; then
      issues+=("FAIL REQUIRE_ADMIN_MFA must be true in prod")
      fail=$((fail + 1))
    fi
  fi

  security_alert_threshold="$(trim "$(get_value "${file}" "SECURITY_ALERT_THRESHOLD")")"
  security_events_ttl_sec="$(trim "$(get_value "${file}" "SECURITY_EVENTS_TTL_SEC")")"
  if [[ -n "${security_alert_threshold}" && ! "${security_alert_threshold}" =~ ^[0-9]+$ ]]; then
    issues+=("FAIL SECURITY_ALERT_THRESHOLD must be numeric")
    fail=$((fail + 1))
  elif [[ -n "${security_alert_threshold}" && "${security_alert_threshold}" -lt 2 ]]; then
    issues+=("FAIL SECURITY_ALERT_THRESHOLD must be >= 2")
    fail=$((fail + 1))
  fi
  if [[ -n "${security_events_ttl_sec}" && ! "${security_events_ttl_sec}" =~ ^[0-9]+$ ]]; then
    issues+=("FAIL SECURITY_EVENTS_TTL_SEC must be numeric")
    fail=$((fail + 1))
  elif [[ "${mode}" == "prod" && -n "${security_events_ttl_sec}" && "${security_events_ttl_sec}" -lt 86400 ]]; then
    issues+=("FAIL SECURITY_EVENTS_TTL_SEC too low in prod (<86400)")
    fail=$((fail + 1))
  fi

  storage_redundancy_enabled="$(get_value "${file}" "STORAGE_REDUNDANCY_ENABLED")"
  storage_redundancy_primary="$(trim "$(get_value "${file}" "STORAGE_REDUNDANCY_PRIMARY_VOLUME")")"
  storage_redundancy_mirrors="$(trim "$(get_value "${file}" "STORAGE_REDUNDANCY_MIRROR_VOLUMES")")"
  storage_redundancy_min_disks="$(trim "$(get_value "${file}" "STORAGE_REDUNDANCY_MIN_DISKS")")"
  if is_true "${storage_redundancy_enabled}"; then
    if [[ -z "${storage_redundancy_primary}" ]]; then
      issues+=("FAIL STORAGE_REDUNDANCY_PRIMARY_VOLUME is required when STORAGE_REDUNDANCY_ENABLED=true")
      fail=$((fail + 1))
    fi
    if [[ -z "${storage_redundancy_mirrors}" ]]; then
      issues+=("FAIL STORAGE_REDUNDANCY_MIRROR_VOLUMES is required when STORAGE_REDUNDANCY_ENABLED=true")
      fail=$((fail + 1))
    elif [[ -n "${storage_redundancy_primary}" ]]; then
      if echo ",${storage_redundancy_mirrors}," | grep -q ",${storage_redundancy_primary},"; then
        issues+=("FAIL STORAGE_REDUNDANCY_MIRROR_VOLUMES must not contain primary volume")
        fail=$((fail + 1))
      fi
    fi
    if [[ -n "${storage_redundancy_min_disks}" ]]; then
      if ! [[ "${storage_redundancy_min_disks}" =~ ^[0-9]+$ ]]; then
        issues+=("FAIL STORAGE_REDUNDANCY_MIN_DISKS must be numeric")
        fail=$((fail + 1))
      elif [[ "${storage_redundancy_min_disks}" -lt 2 ]]; then
        issues+=("FAIL STORAGE_REDUNDANCY_MIN_DISKS must be >= 2")
        fail=$((fail + 1))
      fi
    fi
  fi

  dashboard_pass="$(get_value "${file}" "TRAEFIK_DASHBOARD_PASS")"
  if [[ -n "$(trim "${dashboard_pass}")" ]]; then
    if is_placeholder "${dashboard_pass}"; then
      issues+=("FAIL placeholder TRAEFIK_DASHBOARD_PASS")
      fail=$((fail + 1))
    elif [[ "$(len "${dashboard_pass}")" -lt 14 ]]; then
      issues+=("FAIL TRAEFIK_DASHBOARD_PASS too short (<14)")
      fail=$((fail + 1))
    fi
  fi

  google_client_id="$(get_value "${file}" "GOOGLE_CLIENT_ID")"
  google_client_secret="$(get_value "${file}" "GOOGLE_CLIENT_SECRET")"
  google_salt="$(get_value "${file}" "GOOGLE_TOKEN_ENCRYPTION_SALT")"
  google_redirect_uri="$(get_value "${file}" "GOOGLE_REDIRECT_URI")"
  google_contacts_redirect_uri="$(get_value "${file}" "GOOGLE_CONTACTS_REDIRECT_URI")"
  domain_base="$(get_value "${file}" "DOMAIN_BASE")"
  frontend_base_url="$(get_value "${file}" "FRONTEND_BASE_URL")"
  app_origin="$(get_value "${file}" "APP_ORIGIN")"
  if [[ -n "$(trim "${google_client_id}")" ]]; then
    if [[ -z "$(trim "${google_client_secret}")" ]] || is_placeholder "${google_client_secret}"; then
      issues+=("FAIL GOOGLE_CLIENT_SECRET missing/placeholder while GOOGLE_CLIENT_ID is set")
      fail=$((fail + 1))
    fi
    if [[ -z "$(trim "${google_salt}")" ]] || is_placeholder "${google_salt}" || [[ "$(len "${google_salt}")" -lt 32 ]]; then
      issues+=("FAIL GOOGLE_TOKEN_ENCRYPTION_SALT missing/weak while Google OAuth is enabled")
      fail=$((fail + 1))
    fi
    if [[ "${mode}" == "prod" ]]; then
      if [[ "${google_redirect_uri}" == *"localhost"* || "${google_contacts_redirect_uri}" == *"localhost"* ]]; then
        issues+=("FAIL Google OAuth redirect URIs must not use localhost in prod")
        fail=$((fail + 1))
      fi
    elif [[ -n "$(trim "${domain_base}")" && "${domain_base}" != "example.com" ]]; then
      if [[ "${google_redirect_uri}" == *"localhost"* || "${google_contacts_redirect_uri}" == *"localhost"* ]]; then
        issues+=("FAIL Google OAuth redirect URIs still point to localhost while DOMAIN_BASE is real")
        fail=$((fail + 1))
      fi
    fi
  fi

  acme_email="$(get_value "${file}" "ACME_EMAIL")"
  if [[ "${mode}" == "prod" ]]; then
    if [[ "${domain_base}" == "example.com" || -z "$(trim "${domain_base}")" ]]; then
      issues+=("FAIL DOMAIN_BASE invalid for prod")
      fail=$((fail + 1))
    fi
    if [[ "${acme_email}" == *"example.com"* || -z "$(trim "${acme_email}")" ]]; then
      issues+=("FAIL ACME_EMAIL invalid for prod")
      fail=$((fail + 1))
    fi
  else
    if [[ "${domain_base}" == "example.com" ]]; then
      issues+=("WARN DOMAIN_BASE=example.com (placeholder)")
      warn=$((warn + 1))
    fi
    if [[ "${acme_email}" == *"example.com"* ]]; then
      issues+=("WARN ACME_EMAIL uses example.com (placeholder)")
      warn=$((warn + 1))
    fi
  fi

  mailu_tls="$(get_value "${file}" "MAILU_TLS_FLAVOR")"
  if [[ "${mode}" == "prod" && "$(trim "${mailu_tls}" | tr '[:upper:]' '[:lower:]')" == "notls" ]]; then
    issues+=("FAIL MAILU_TLS_FLAVOR=notls in prod")
    fail=$((fail + 1))
  elif [[ "$(trim "${mailu_tls}" | tr '[:upper:]' '[:lower:]')" == "notls" ]]; then
    issues+=("WARN MAILU_TLS_FLAVOR=notls")
    warn=$((warn + 1))
  fi

  vaultwarden_signups_allowed="$(get_value "${file}" "VAULTWARDEN_SIGNUPS_ALLOWED")"
  vaultwarden_disable_admin_token="$(get_value "${file}" "VAULTWARDEN_DISABLE_ADMIN_TOKEN")"
  vaultwarden_admin_token="$(get_value "${file}" "VAULTWARDEN_ADMIN_TOKEN")"
  if [[ "${mode}" == "prod" ]]; then
    if is_true "${vaultwarden_signups_allowed}"; then
      issues+=("WARN VAULTWARDEN_SIGNUPS_ALLOWED=true in prod (prefer false after onboarding)")
      warn=$((warn + 1))
    fi
    if ! is_true "${vaultwarden_disable_admin_token}"; then
      if [[ -z "$(trim "${vaultwarden_admin_token}")" ]]; then
        issues+=("WARN VAULTWARDEN_ADMIN_TOKEN missing (admin console unavailable)")
        warn=$((warn + 1))
      elif [[ "$(len "${vaultwarden_admin_token}")" -lt 32 ]]; then
        issues+=("WARN VAULTWARDEN_ADMIN_TOKEN too short (<32)")
        warn=$((warn + 1))
      fi
    fi
  fi

  if [[ "${mode}" != "prod" && -n "$(trim "${domain_base}")" && "${domain_base}" != "example.com" ]]; then
    if [[ "${frontend_base_url}" == *"localhost"* || "${app_origin}" == *"localhost"* || "${cors_origin}" == *"localhost"* ]]; then
      issues+=("FAIL mixed prod/local config (real DOMAIN_BASE with localhost origins)")
      fail=$((fail + 1))
    fi
  fi

  if [[ -n "$(git -C personal-cloud-infra ls-files --error-unmatch .env 2>/dev/null || true)" ]]; then
    issues+=("FAIL personal-cloud-infra/.env is tracked in git")
    fail=$((fail + 1))
  fi

  if command -v stat >/dev/null 2>&1; then
    perm="$(stat -c '%a' "${file}" 2>/dev/null || true)"
    if [[ -n "${perm}" ]]; then
      owner="${perm:0:1}"
      group="${perm:1:1}"
      other="${perm:2:1}"
      if [[ "${owner}" -gt 6 || "${group}" -gt 4 || "${other}" -gt 0 ]]; then
        issues+=("WARN file permissions too open (${perm}), recommended 600")
        warn=$((warn + 1))
      fi
    fi
  fi

  if [[ ${fail} -eq 0 && ${warn} -eq 0 ]]; then
    green "PASS ${file} (${mode})"
    for issue in "${issues[@]}"; do
      if [[ "${issue}" == INFO* ]]; then
        blue "  - ${issue}"
      fi
    done
  else
    if [[ ${fail} -gt 0 ]]; then
      red "FAIL ${file} (${mode})"
    else
      yellow "WARN ${file} (${mode})"
    fi
    for issue in "${issues[@]}"; do
      if [[ "${issue}" == FAIL* ]]; then
        red "  - ${issue}"
      elif [[ "${issue}" == INFO* ]]; then
        blue "  - ${issue}"
      else
        yellow "  - ${issue}"
      fi
    done
  fi

  total_fail=$((total_fail + fail))
  total_warn=$((total_warn + warn))
  total_info=$((total_info + info))
done

echo
if [[ ${total_fail} -gt 0 ]]; then
  red "ENV audit failed: ${total_fail} fail(s), ${total_warn} warning(s)"
  exit 1
fi

if [[ ${total_warn} -gt 0 ]]; then
  yellow "ENV audit passed with warnings: ${total_warn}"
  exit 0
fi

if [[ ${total_info} -gt 0 ]]; then
  blue "ENV audit passed with info: ${total_info}"
  exit 0
fi

green "ENV audit passed with no findings"
