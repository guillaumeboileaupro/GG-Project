#!/usr/bin/env bash

set -euo pipefail

cat <<'EOF'
Git helper targets:
  make git-status
  make git-pull
  make git-sync
  make git-sync-all
  make git-install-hooks
  make git-dirty | git-dirty-infra | git-dirty-shared
  make git-commit-all
  make git-push-all | git-push-gg | git-push-shared
  make git-stash-list
  make git-stash-infra | git-stash-shared
  make git-stash-apply-infra | git-stash-apply-shared
  make git-unstage-infra | git-restash-infra
  make git-push-stashes
  make git-commit-push-all msg="your message"
EOF
