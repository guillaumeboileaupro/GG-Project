#!/usr/bin/env bash
set -euo pipefail

# Prefer port 80, but fall back if it's already in use.
DEFAULT_PORT="${1:-80}"

is_free() {
  local port="$1"
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$port" <<'PY'
import socket, sys
port = int(sys.argv[1])
s = socket.socket()
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
try:
    s.bind(("0.0.0.0", port))
except OSError:
    sys.exit(1)
finally:
    s.close()
sys.exit(0)
PY
    return $?
  fi

  if command -v ss >/dev/null 2>&1; then
    ! ss -ltn | grep -qE "[:\\.]${port}$"
    return $?
  fi

  if command -v lsof >/dev/null 2>&1; then
    ! lsof -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1
    return $?
  fi

  return 0
}

candidate_ports=(
  "$DEFAULT_PORT"
  8088
  8089
  8090
  18080
)

for port in "${candidate_ports[@]}"; do
  if is_free "$port"; then
    echo "$port"
    exit 0
  fi
done

echo "No free HTTP port found." >&2
exit 1
