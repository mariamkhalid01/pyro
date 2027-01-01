#!/bin/bash
# Puts a built executable into Pyro.app. Usage: scripts/bundle.sh <executable> <Pyro.app>
set -euo pipefail
BIN="$1"; APP="$2"
cd "$(dirname "$0")/.."
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Pyro"
cp -R Sources/Pyro/Art "$APP/Contents/Resources/"
cp LICENSE "$APP/Contents/Resources/LICENSE.txt"
cp Info.plist "$APP/Contents/Info.plist"
# The icon is drawn by scripts/make-icon.swift.
ICONSET="$PWD/.build/Pyro.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" Resources/AppIcon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/Pyro.icns"
# Ad-hoc by default. Set PYRO_SIGN_ID to a Developer ID to sign for distribution.
if [[ -n "${PYRO_SIGN_ID:-}" ]]; then codesign --force --options runtime --timestamp --sign "$PYRO_SIGN_ID" "$APP"
else codesign --force --sign - "$APP" 2>/dev/null; fi
codesign --verify --strict "$APP"
