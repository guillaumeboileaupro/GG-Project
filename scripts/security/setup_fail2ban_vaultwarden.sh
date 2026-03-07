#!/usr/bin/env bash
set -euo pipefail

PROJECT="${COMPOSE_PROJECT_NAME:-gg-project}"
VOLUME_NAME="${PROJECT}_vaultwarden_data"
LOG_FILE_NAME="${VAULTWARDEN_LOG_FILE_NAME:-vaultwarden.log}"
MAX_RETRY="${FAIL2BAN_VAULTWARDEN_MAXRETRY:-8}"
FIND_TIME="${FAIL2BAN_VAULTWARDEN_FINDTIME:-10m}"
BAN_TIME="${FAIL2BAN_VAULTWARDEN_BANTIME:-2h}"
IGNORE_IP="${FAIL2BAN_VAULTWARDEN_IGNOREIP:-127.0.0.1/8 ::1}"

if ! command -v docker >/dev/null 2>&1; then
  echo "docker command is required." >&2
  exit 1
fi

MOUNTPOINT="$(docker volume inspect -f '{{.Mountpoint}}' "${VOLUME_NAME}" 2>/dev/null || true)"
if [[ -z "${MOUNTPOINT}" ]]; then
  echo "Vaultwarden volume not found: ${VOLUME_NAME}" >&2
  exit 1
fi

LOG_PATH="${MOUNTPOINT}/${LOG_FILE_NAME}"
if [[ ! -f "${LOG_PATH}" ]]; then
  echo "Vaultwarden log not found: ${LOG_PATH}" >&2
  echo "Make sure LOG_FILE=/data/${LOG_FILE_NAME} is enabled in vaultwarden env." >&2
  exit 1
fi

echo "Installing fail2ban if needed..."
sudo apt-get update -y
sudo apt-get install -y --no-install-recommends fail2ban

echo "Installing fail2ban filter..."
sudo tee /etc/fail2ban/filter.d/vaultwarden-auth.conf >/dev/null <<'FILTER'
[Definition]
# Common Vaultwarden auth failures in vaultwarden.log
failregex = ^.*(Username or password is incorrect\. Try again|Login failed|authentication failed|invalid two-factor|invalid token).*$
            ^.*POST /identity/connect/token.*(400|401).*$
ignoreregex =
FILTER

echo "Installing fail2ban jail..."
sudo tee /etc/fail2ban/jail.d/vaultwarden-auth.local >/dev/null <<EOF_JAIL
[vaultwarden-auth]
enabled = true
port = 80,443,8222
filter = vaultwarden-auth
logpath = ${LOG_PATH}
backend = auto
findtime = ${FIND_TIME}
maxretry = ${MAX_RETRY}
bantime = ${BAN_TIME}
ignoreip = ${IGNORE_IP}
EOF_JAIL

echo "Reloading fail2ban..."
sudo systemctl daemon-reload
sudo systemctl enable --now fail2ban
sudo fail2ban-client reload
sudo fail2ban-client status vaultwarden-auth

echo "Fail2ban jail vaultwarden-auth configured."
