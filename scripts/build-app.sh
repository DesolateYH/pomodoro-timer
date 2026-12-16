#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="番茄钟"
EXECUTABLE="Pomodoro"
DIST_DIR="$ROOT/dist"
APP_DIR="$DIST_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"

echo "==> Building $EXECUTABLE (release)"
swift build --package-path "$ROOT" -c release --product "$EXECUTABLE"

BIN_DIR="$(swift build --package-path "$ROOT" -c release --show-bin-path)"
BIN_PATH="$BIN_DIR/$EXECUTABLE"
if [[ ! -f "$BIN_PATH" ]]; then
  echo "error: built binary not found at $BIN_PATH" >&2
  exit 1
fi

echo "==> Assembling $APP_DIR"
rm -rf "$APP_DIR"
mkdir -p "$CONTENTS_DIR/MacOS" "$CONTENTS_DIR/Resources"

cp "$BIN_PATH" "$CONTENTS_DIR/MacOS/$EXECUTABLE"
cp "$ROOT/Support/Info.plist" "$CONTENTS_DIR/Info.plist"
printf 'APPL????' > "$CONTENTS_DIR/PkgInfo"

echo "==> Rendering app icon"
ICONSET_DIR="$ROOT/.build/AppIcon.iconset"
rm -rf "$ICONSET_DIR"
swift "$ROOT/scripts/make-icon.swift" "$ICONSET_DIR" >/dev/null
iconutil -c icns "$ICONSET_DIR" -o "$CONTENTS_DIR/Resources/AppIcon.icns"

echo "==> Signing (ad-hoc)"
codesign --force --deep --sign - "$APP_DIR" >/dev/null

echo "==> Done: $APP_DIR"
