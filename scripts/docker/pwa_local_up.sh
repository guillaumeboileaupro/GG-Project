#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

BASE_COMPOSE_FILE="personal-cloud-infra/docker-compose.local.yml"
PWA_COMPOSE_FILE="personal-cloud-infra/docker-compose.pwa-local.yml"

ENV_FILE_LOCAL="$ROOT_DIR/personal-cloud-infra/.env.local"
ENV_FILE_DEFAULT="$ROOT_DIR/personal-cloud-infra/.env"
if [[ -n "${INFRA_ENV_FILE:-}" ]]; then
  ENV_FILE="$INFRA_ENV_FILE"
elif [[ -f "$ENV_FILE_LOCAL" ]]; then
  ENV_FILE="$ENV_FILE_LOCAL"
else
  ENV_FILE="$ENV_FILE_DEFAULT"
fi

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing env file: $ENV_FILE"
  exit 1
fi

read_env_value() {
  local key="$1"
  grep -E "^${key}=" "$ENV_FILE" | tail -n1 | cut -d= -f2- | tr -d '"' | tr -d "'" || true
}

if [[ -z "${COMPOSE_PROJECT_NAME:-}" ]]; then
  COMPOSE_PROJECT_NAME="$(read_env_value COMPOSE_PROJECT_NAME)"
  export COMPOSE_PROJECT_NAME
fi

export FRONT_BIND="${FRONT_BIND:-$(read_env_value FRONT_BIND)}"
export FRONT_PORT="${FRONT_PORT:-$(read_env_value FRONT_PORT)}"
export PWA_FRONT_PORT="${PWA_FRONT_PORT:-$(read_env_value PWA_FRONT_PORT)}"
export API_BIND="${API_BIND:-$(read_env_value API_BIND)}"
export API_HOST_PORT="${API_HOST_PORT:-$(read_env_value API_HOST_PORT)}"

export FRONT_BIND="${FRONT_BIND:-0.0.0.0}"
export FRONT_PORT="${FRONT_PORT:-4200}"
export PWA_FRONT_PORT="${PWA_FRONT_PORT:-443}"
export API_BIND="${API_BIND:-127.0.0.1}"
export API_HOST_PORT="${API_HOST_PORT:-6000}"

CERT_DIR="$ROOT_DIR/personal-cloud-infra/certs/pwa-local"
CERT_KEY="$CERT_DIR/pwa-local.key"
CERT_CRT="$CERT_DIR/pwa-local.crt"
FINGERPRINT_FILE="$CERT_DIR/.san_fingerprint"
mkdir -p "$CERT_DIR"

# Prefer real LAN/Wi-Fi interfaces and exclude Docker/virtual bridges.
mapfile -t LAN_IPS < <(ip -4 -o addr show scope global up | awk '$2 !~ /^(docker|br-|veth|tun|tap|zt)/ {print $4}' | cut -d/ -f1 | sort -u)
if [[ ${#LAN_IPS[@]} -eq 0 ]]; then
  mapfile -t LAN_IPS < <(ip -4 -o addr show scope global up | awk '{print $4}' | cut -d/ -f1 | sort -u)
fi
SAN_FINGERPRINT="$(printf '%s\n' "${LAN_IPS[@]}" | tr '\n' ',' | sed 's/,$//')"
PREVIOUS_FINGERPRINT=""
if [[ -f "$FINGERPRINT_FILE" ]]; then
  PREVIOUS_FINGERPRINT="$(cat "$FINGERPRINT_FILE")"
fi

if [[ ! -f "$CERT_KEY" || ! -f "$CERT_CRT" || "$SAN_FINGERPRINT" != "$PREVIOUS_FINGERPRINT" ]]; then
  echo "Generating local HTTPS certificate for PWA..."
  TMP_CONF="$(mktemp)"
  {
    echo "[req]"
    echo "default_bits = 2048"
    echo "distinguished_name = dn"
    echo "x509_extensions = v3_req"
    echo "prompt = no"
    echo
    echo "[dn]"
    echo "CN = gg-project-pwa-local"
    echo
    echo "[v3_req]"
    echo "basicConstraints = CA:FALSE"
    echo "keyUsage = digitalSignature, keyEncipherment"
    echo "extendedKeyUsage = serverAuth"
    echo "subjectAltName = @alt_names"
    echo
    echo "[alt_names]"
    echo "DNS.1 = localhost"
    echo "DNS.2 = app.localhost"
    echo "IP.1 = 127.0.0.1"
    idx=2
    for ip in "${LAN_IPS[@]}"; do
      echo "IP.${idx} = ${ip}"
      idx=$((idx + 1))
    done
  } >"$TMP_CONF"

  openssl req \
    -x509 \
    -nodes \
    -newkey rsa:2048 \
    -sha256 \
    -days 365 \
    -keyout "$CERT_KEY" \
    -out "$CERT_CRT" \
    -config "$TMP_CONF"
  rm -f "$TMP_CONF"
  printf '%s' "$SAN_FINGERPRINT" > "$FINGERPRINT_FILE"
fi

# Nginx may run as a non-root uid in hardened setups, so keep cert files world-readable.
chmod 644 "$CERT_KEY" "$CERT_CRT"

compose() {
  docker compose --env-file "$ENV_FILE" -f "$BASE_COMPOSE_FILE" -f "$PWA_COMPOSE_FILE" "$@"
}

echo "Starting local PWA stack..."
compose --profile pwa up -d --build api front-pwa

echo
echo "PWA local URL:"
if [[ "$PWA_FRONT_PORT" == "443" ]]; then
  echo "  https://localhost"
else
  echo "  https://localhost:${PWA_FRONT_PORT}"
fi
for ip in "${LAN_IPS[@]}"; do
  if [[ "$PWA_FRONT_PORT" == "443" ]]; then
    echo "  https://${ip}"
  else
    echo "  https://${ip}:${PWA_FRONT_PORT}"
  fi
done
echo
echo "HTTP local dev stays on http://<LAN-IP>:${FRONT_PORT} (make restart-front)."
echo "Important: PWA local endpoint is HTTPS-only."
echo "Note: for mobile installation, trust the local certificate on the phone."

compose ps
