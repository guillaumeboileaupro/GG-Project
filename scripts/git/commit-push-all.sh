#!/usr/bin/env bash
set -euo pipefail

GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; NC=$'\033[0m'

MSG="${1:-}"
[ -n "$MSG" ] || { echo "${RED}ERROR: msg is required${NC}"; exit 1; }

repos=(
  personal-cloud-api:main
  personal-cloud-front:master
  personal-cloud-infra:main
  personal-cloud-shared:main
)

fix_origin() {
  local repo="$1"
  local url
  url="$(git remote get-url origin)"
  if [[ "$url" == git@github.com:* ]]; then
    git remote set-url origin "${url/git@github.com:/git@github-ggproject:}"
  fi
}

commit_push_everything() {
  local repo="$1"
  local branch="$2"

  echo "${YELLOW}===== ${repo} (${branch}) =====${NC}"
  cd "$repo"

  fix_origin "$repo"

  git fetch origin --prune
  git switch "$branch"
  git pull --ff-only origin "$branch"

  # 1) pousser ce qui est déjà dans le working tree (si dirty)
  if [ -n "$(git status --porcelain)" ]; then
    echo "${GREEN}COMMIT working tree${NC}"
    git add -A
    git commit -m "${MSG} (${repo})"
    git push origin "$branch"
  fi

  # 2) appliquer CHAQUE stash existant, commit, push, drop
  while git rev-parse -q --verify stash@{0} >/dev/null; do
    echo "${GREEN}APPLY stash@{0}${NC}"
    git stash apply stash@{0}

    if [ -n "$(git status --porcelain)" ]; then
      echo "${GREEN}COMMIT stash@{0}${NC}"
      git add -A
      git commit -m "${MSG} (${repo}) [stash@{0}]"
      git push origin "$branch"
    else
      echo "${YELLOW}NO CHANGES after apply${NC}"
    fi

    git stash drop stash@{0}
  done

  echo "${GREEN}OK${NC}"
  cd - >/dev/null
}

for r in "${repos[@]}"; do
  repo="${r%%:*}"
  branch="${r##*:}"
  commit_push_everything "$repo" "$branch"
done

# Commit/push root repo if dirty
if [ -n "$(git status --porcelain)" ]; then
  echo "${YELLOW}===== root (main) =====${NC}"
  fix_origin "."
  git fetch origin --prune
  git switch main
  git pull --ff-only origin main
  git add -A
  git commit -m "${MSG} (root)"
  git push origin main
  echo "${GREEN}OK${NC}"
fi
