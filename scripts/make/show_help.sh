#!/usr/bin/env bash

set -euo pipefail

cat <<'EOF'
Available targets:
  make '?' (or make help)          Show this help
  make up|down|restart             Local stack lifecycle
  make up-front|down-front         Front profile lifecycle
  make up-prod|down-prod           Prod stack lifecycle
  make logs s=<service>            Follow compose logs
  make doctor                      Run diagnostics
  make type-audit                  Audit types (local warn mode; any/unknown stay blocking)
  make type-audit-strict           + strict "as" scan (local warn mode; any/unknown stay blocking)
  make type-audit-report [strict=1]
                                   Report only (never blocks make)
  make type-audit-ci               Blocking audit for CI
  make type-audit-ci-strict        Strict "as" report, blocks only any/unknown
  make security-audit              Run security audit
  make domain-dns-check            Check root/www/api DNS records
  make domain-dns-check-cron       Install periodic DNS check
  make network-exposure-check      Check non-loopback TCP exposure
  make backup-create               Create backup
  make backup-restore-test         Test backup restore
  make password-manager-up|down    Start/stop Vaultwarden (local)
  make password-manager-logs       Tail Vaultwarden logs (local)
  make password-manager-up-prod|down-prod
                                   Start/stop Vaultwarden (prod)
  make password-manager-logs-prod  Tail Vaultwarden logs (prod)
  make storage-disks-detect        Detect storage disks
  make read [path=README.md] [lines=200|all]
                                   Read a file from terminal
  make make-logs [n=50|all]        Show make command logs
  make make-logs-ui                Open local UI to browse make logs
  make make-logs-clear             Clear make command logs
  make git-help (or git-helper)    Show git helper commands
EOF
