#!/usr/bin/env bash
set -euo pipefail

msg="${1:-}"

services=(
  personal-cloud-api
  personal-cloud-front
  personal-cloud-infra
  personal-cloud-shared
)

for d in "${services[@]}"; do
  [ -d "$d/.git" ] || continue

  echo "=== $d ==="

  origin_url="$(cd "$d" && git remote get-url origin)"
  if [[ "$origin_url" == git@github.com:* ]]; then
    (cd "$d" && git remote set-url origin "${origin_url/git@github.com:/git@github-ggproject:}")
  fi

  if [ -n "$(cd "$d" && git status --porcelain)" ]; then
    echo "SKIP (dirty)"
    continue
  fi

  (cd "$d" && git fetch origin --prune)

  if (cd "$d" && git show-ref --verify --quiet refs/remotes/origin/main); then
    (cd "$d" && git switch -C main origin/main)
  elif (cd "$d" && git show-ref --verify --quiet refs/remotes/origin/master); then
    (cd "$d" && git switch -C master origin/master)
  else
    echo "ERROR: no origin/main or origin/master"
    exit 1
  fi

  echo "OK"
done

git status --porcelain
git submodule status
