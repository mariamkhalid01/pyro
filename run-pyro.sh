#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Darwin ]]; then echo 'Pyro requires macOS.' >&2; exit 1; fi
swift build -c release
BIN="$(swift build -c release --show-bin-path)"
APP="$PWD/.build/Pyro.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/Pyro" "$APP/Contents/MacOS/Pyro"
cp -R Sources/Pyro/Art "$APP/Contents/Resources/"
cp Info.plist "$APP/Contents/Info.plist"
# Build an icon from the existing approved dragon artwork; no external dependencies.
ICONSET="$PWD/.build/Pyro.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" Sources/Pyro/Art/icon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" Sources/Pyro/Art/icon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/Pyro.icns"
codesign --force --sign - "$APP" >/dev/null
open "$APP"
echo "Pyro launched from $APP. Quit Pyro from its menu before rebuilding."
