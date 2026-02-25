#!/usr/bin/env bash

set -euo pipefail

target_path="${1:-README.md}"
line_limit="${2:-200}"

if [ ! -f "$target_path" ]; then
  echo "File not found: $target_path" >&2
  exit 1
fi

if [ "$line_limit" = "all" ] || [ "$line_limit" = "0" ]; then
  cat "$target_path"
  exit 0
fi

if [[ "$line_limit" =~ ^[0-9]+$ ]]; then
  sed -n "1,${line_limit}p" "$target_path"
  exit 0
fi

echo "Invalid lines value: $line_limit (expected an integer, 0, or all)" >&2
exit 1
