#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LAUNCHER_DIR="$ROOT_DIR/GG-Launcher"
ELECTRON_BIN="$LAUNCHER_DIR/node_modules/.bin/electron"
MAIN_FILE="$LAUNCHER_DIR/dist/main.js"

notify_error() {
  local message="$1"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send --urgency=critical "GG-Project Local" "$message"
  fi
}

if [[ ! -x "$ELECTRON_BIN" || ! -f "$MAIN_FILE" ]]; then
  notify_error "Le lanceur graphique n'est pas installé. Exécutez : make install-local-launcher"
  exit 1
fi

cd "$LAUNCHER_DIR"
exec "$ELECTRON_BIN" . --class=gg-project-local
