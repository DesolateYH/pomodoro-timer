#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="番茄钟"
DEST_DIR="${POMODORO_INSTALL_DIR:-/Applications}"
DEST_APP="$DEST_DIR/$APP_NAME.app"

"$ROOT/scripts/build-app.sh"

if pgrep -x Pomodoro >/dev/null 2>&1; then
  echo "==> Quitting running 番茄钟"
  pkill -x Pomodoro || true
  sleep 1
fi

echo "==> Installing to $DEST_APP"
mkdir -p "$DEST_DIR"
rm -rf "$DEST_APP"
ditto "$ROOT/dist/$APP_NAME.app" "$DEST_APP"

open "$DEST_APP"
echo "==> Installed and launched: $DEST_APP"
