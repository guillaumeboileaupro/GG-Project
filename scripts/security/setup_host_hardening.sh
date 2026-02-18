#!/usr/bin/env bash
set -euo pipefail

# Host hardening for Ubuntu/Debian:
# - enable UFW with strict defaults
# - allow SSH + HTTP/HTTPS
# - install and configure fail2ban for SSH brute-force protection

SSH_PORT="${SSH_PORT:-22}"

echo "==> Installing fail2ban and ufw (if missing)"
sudo apt-get update -y
sudo apt-get install -y --no-install-recommends fail2ban ufw

echo "==> Configuring UFW"
sudo ufw --force reset
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow "${SSH_PORT}/tcp"
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw --force enable

echo "==> Writing fail2ban jail override"
sudo mkdir -p /etc/fail2ban/jail.d
sudo tee /etc/fail2ban/jail.d/gg-project.local >/dev/null <<EOF
[DEFAULT]
bantime = 1h
findtime = 10m
maxretry = 5
backend = systemd
ignoreip = 127.0.0.1/8 ::1

[sshd]
enabled = true
port = ${SSH_PORT}
logpath = %(sshd_log)s
mode = aggressive
maxretry = 4
bantime = 24h
EOF

echo "==> Enabling fail2ban"
sudo systemctl daemon-reload
sudo systemctl enable --now fail2ban

echo "==> Status checks"
sudo ufw status verbose
sudo fail2ban-client status
sudo fail2ban-client status sshd

echo "Host hardening complete."
