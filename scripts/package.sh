#!/bin/bash
# Makes .build/dist/Pyro-<version>.zip for Apple silicon and Intel Macs.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)"
DIST="$PWD/.build/dist"
mkdir -p "$DIST"
SLICES=()
for arch in arm64 x86_64; do
  swift build -c release --product Pyro --triple "$arch-apple-macosx14.0" --scratch-path ".build/$arch"
  SLICES+=("$(swift build -c release --triple "$arch-apple-macosx14.0" --scratch-path ".build/$arch" --show-bin-path)/Pyro")
done
lipo -create "${SLICES[@]}" -output "$DIST/Pyro-universal"
bash scripts/bundle.sh "$DIST/Pyro-universal" "$DIST/Pyro.app"
ditto -c -k --keepParent "$DIST/Pyro.app" "$DIST/Pyro-$VERSION.zip"
(cd "$DIST" && shasum -a 256 "Pyro-$VERSION.zip")
