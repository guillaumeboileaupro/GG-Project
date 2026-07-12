#!/usr/bin/env bash

set -euo pipefail

cat <<'EOF'
Available targets:
  make '?' (or make help)          Show this help
  make up|down|restart             Local stack lifecycle
  make up-front|down-front         Front profile lifecycle
  make open-local-app              Start local stack, run security audit, open Chromium
  make install-local-launcher      Install Linux desktop launcher for dock/app menu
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
  make env-share-pack              Create encrypted env archive for transfer
  make env-share-unpack            Decrypt and restore env archive
  make env-share-verify            Audit transferred env + print effective source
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
  make password-manager-backup-key-init
                                   Create local backup encryption key
  make password-manager-backup-encrypted
                                   Create encrypted snapshot from latest backup
  make password-manager-restore-test
                                   Smoke-test restore of Vaultwarden backup
  make password-manager-monitor     Check uptime/auth errors/disk usage
  make password-manager-policy-audit
                                   Audit passkey/policy baseline
  make password-manager-fail2ban    Configure fail2ban jail for Vaultwarden auth
  make password-manager-rotate-secrets
                                   Rotate technical secrets in infra env file
  make password-manager-admin-review
                                   Weekly auth/admin log review report
  make admin-console-up|down       Start/stop local admin console profile
  make admin-console-logs          Tail local admin console logs
  make admin-console-up-prod|down-prod
                                   Start/stop prod admin console profile
  make admin-console-logs-prod     Tail prod admin console logs
  make admin-console-review        Generate admin console review report
  make admin-console-review-cron   Install admin console review cron
  make storage-disks-detect        Detect storage disks
  make read [path=README.md] [lines=200|all]
                                   Read a file from terminal
  make make-logs [n=50|all]        Show make command logs
  make make-logs-ui                Open local UI to browse make logs
  make make-logs-clear             Clear make command logs
  make git-help (or git-helper)    Show git helper commands
EOF
