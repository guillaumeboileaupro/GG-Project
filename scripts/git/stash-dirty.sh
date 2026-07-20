#!/usr/bin/env bash
set -euo pipefail

TARGETS=(GG-Infra GG-Shared)

for d in "${TARGETS[@]}"; do
  echo "===== $d ====="
  (cd "$d" && \
    if [ -n "$(git status --porcelain)" ]; then
      git stash push -u -m "WIP auto-stash before make git-sync"
    else
      echo "clean"
    fi
  )
done
