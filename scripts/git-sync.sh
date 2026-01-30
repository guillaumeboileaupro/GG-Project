#!/usr/bin/env bash
set -e

msg="${1:-Update services}"

services=(
  personal-cloud-api
  personal-cloud-front
  personal-cloud-infra
  personal-cloud-shared
)

for d in "${services[@]}"; do
  if [ -d "$d/.git" ]; then
    echo "=== $d ==="
    if [ -n "$(cd "$d" && git status --porcelain)" ]; then
      echo "-> changes detected, committing + pushing"
      (cd "$d" && git add -A)
      (cd "$d" && git commit -m "$msg" || true)
      (cd "$d" && git push)
    else
      echo "-> clean"
    fi
  fi
done

echo "=== parent (GG-Projet) ==="
if [ -n "$(git status --porcelain)" ]; then
  git add .gitmodules "${services[@]}" || true
  git commit -m "Update submodule pointers" || true
  git push
else
  echo "-> parent clean"
fi
