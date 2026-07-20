#!/usr/bin/env bash
set -euo pipefail
cd GG-Shared
git stash push -u -m "WIP shared local"
git status --porcelain
git stash list | head -5