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
  make security-audit              Run security audit
  make backup-create               Create backup
  make backup-restore-test         Test backup restore
  make storage-disks-detect        Detect storage disks
  make read [path=README.md] [lines=200|all]
                                   Read a file from terminal
  make make-logs [n=50|all]        Show make command logs
  make make-logs-ui                Open local UI to browse make logs
  make make-logs-clear             Clear make command logs
  make apk-init                    Init Capacitor Android project
  make apk-sync                    Build Angular and sync Android assets
  make apk-build                   Build debug APK
  make apk-release                 Build release APK (unsigned)
  make apk-install                 Install existing debug APK via adb
  make apk-install-build           Build then install debug APK
  make apk-open                    Open Android project in Android Studio
  make git-help (or git-helper)    Show git helper commands
EOF
