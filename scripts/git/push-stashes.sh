#!/usr/bin/env bash
set -euo pipefail

GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; NC=$'\033[0m'

push_repo() {
  local repo="$1"
  local branch="$2"
  local msg_prefix="$3"

  echo "${YELLOW}===== ${repo} =====${NC}"
  cd "$repo"

  git fetch origin --prune
  git switch "$branch"
  git pull --ff-only origin "$branch"

  # Boucle tant qu'il existe un stash@{0}
  while git rev-parse -q --verify stash@{0} >/dev/null; do
    local stash_ref="stash@{0}"
    echo "${GREEN}APPLY ${stash_ref}${NC}"

    git stash apply "$stash_ref"

    if [ -n "$(git status --porcelain)" ]; then
      git add -A
      git commit -m "${msg_prefix}: ${stash_ref}"
      git push origin "$branch"
    else
      echo "${YELLOW}NO CHANGES after apply${NC}"
    fi

    git stash drop "$stash_ref"
  done

  cd - >/dev/null
}

push_repo personal-cloud-infra main  "WIP infra"
push_repo personal-cloud-shared main "WIP shared"
