#!/usr/bin/env bash

set -euo pipefail

log_file="${1:-.make-logs/history.jsonl}"
mirror_log_file="${2:-}"

mkdir -p "$(dirname "$log_file")"
: >"$log_file"
if [ -n "$mirror_log_file" ]; then
  mkdir -p "$(dirname "$mirror_log_file")"
  : >"$mirror_log_file"
fi

if [ -n "$mirror_log_file" ]; then
  echo "Cleared make logs: $log_file and $mirror_log_file"
else
  echo "Cleared make logs: $log_file"
fi
