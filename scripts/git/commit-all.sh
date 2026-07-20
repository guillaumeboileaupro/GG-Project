#!/usr/bin/env bash
set -euo pipefail
SUBMODULES=(GG-API GG-Front GG-Infra GG-Shared)

msg="${1:-}"
if [ -z "$msg" ]; then
  read -r -p "commit message: " msg
fi
[ -n "$msg" ] || { echo "empty message"; exit 1; }

for sm in "${SUBMODULES[@]}"; do
  (cd "$sm" && git status --porcelain | grep -q .) || continue
  (cd "$sm" && git add -A && git commit -m "$msg")
done
