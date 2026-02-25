#!/usr/bin/env bash

set -euo pipefail

log_file="${1:-.make-logs/history.jsonl}"
line_limit="${2:-50}"

if [ ! -f "$log_file" ]; then
  echo "No make logs yet at: $log_file"
  exit 0
fi

if [ -z "$line_limit" ]; then
  line_limit="50"
fi

if [ "$line_limit" = "all" ] || [ "$line_limit" = "0" ]; then
  cat "$log_file"
  exit 0
fi

if [[ "$line_limit" =~ ^[0-9]+$ ]]; then
  tail -n "$line_limit" "$log_file"
  exit 0
fi

echo "Invalid n value: $line_limit (expected an integer, 0, or all)" >&2
exit 1
