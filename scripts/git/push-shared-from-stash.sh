#!/usr/bin/env bash
set -euo pipefail
cd personal-cloud-shared

git stash apply stash@{0}

git add -A
git commit -m "${1:-WIP shared changes}"
git push origin main

git status --porcelain
