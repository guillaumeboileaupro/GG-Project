#!/usr/bin/env bash
set -euo pipefail

echo "==> Ensuring unattended-upgrades is installed/enabled"
sudo apt-get update -y
sudo apt-get install -y unattended-upgrades apt-listchanges
sudo systemctl enable unattended-upgrades
sudo systemctl restart unattended-upgrades

echo "==> Enforcing periodic apt updates"
sudo tee /etc/apt/apt.conf.d/20auto-upgrades >/dev/null <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

echo "==> Status checks"
sudo systemctl is-enabled unattended-upgrades
sudo systemctl is-active unattended-upgrades
sudo unattended-upgrade --dry-run --debug >/dev/null || true

echo "OS auto-updates configured."
