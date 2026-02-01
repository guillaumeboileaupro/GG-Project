#!/usr/bin/env bash
set -euo pipefail
SUBMODULES=(personal-cloud-api personal-cloud-front personal-cloud-infra personal-cloud-shared)

msg="${1:-}"
if [ -z "$msg" ]; then
  read -r -p "commit message: " msg
fi
[ -n "$msg" ] || { echo "empty message"; exit 1; }

for sm in "${SUBMODULES[@]}"; do
  (cd "$sm" && git status --porcelain | grep -q .) || continue
  (cd "$sm" && git add -A && git commit -m "$msg")
done
