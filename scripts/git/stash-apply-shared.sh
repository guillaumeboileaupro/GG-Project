#!/usr/bin/env bash
set -euo pipefail
cd GG-Shared
git stash apply stash@{0}
git status --porcelain