#!/bin/bash
# Makes .build/dist/Pyro-<version>.dmg for Apple silicon and Intel Macs.
#   PYRO_SIGN_ID         a Developer ID Application identity; without it the app is signed ad hoc
#   PYRO_NOTARY_PROFILE  a notarytool keychain profile; without it nothing is notarized
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)"
DIST="$PWD/.build/dist"
DMG="$DIST/Pyro-$VERSION.dmg"
STAGE="$DIST/stage"
rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"

# The two builds share nothing, so they run side by side.
SLICES=(); JOBS=()
for arch in arm64 x86_64; do
  swift build -c release --product Pyro --triple "$arch-apple-macosx14.0" --scratch-path ".build/$arch" &
  JOBS+=($!)
done
for job in "${JOBS[@]}"; do wait "$job"; done
for arch in arm64 x86_64; do
  SLICES+=("$(swift build -c release --triple "$arch-apple-macosx14.0" --scratch-path ".build/$arch" --show-bin-path)/Pyro")
done
lipo -create "${SLICES[@]}" -output "$DIST/Pyro-universal"
bash scripts/bundle.sh "$DIST/Pyro-universal" "$STAGE/Pyro.app"

# The disk image: the app, a shortcut to Applications, and how to open it the first time.
ln -s /Applications "$STAGE/Applications"
if [[ -z "${PYRO_NOTARY_PROFILE:-}" ]]; then cp scripts/first-launch.txt "$STAGE/Opening Pyro the first time.txt"; fi
hdiutil create -quiet -volname "Pyro $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$DMG"
rm -rf "$STAGE"

if [[ -n "${PYRO_SIGN_ID:-}" ]]; then codesign --force --timestamp --sign "$PYRO_SIGN_ID" "$DMG"; fi
if [[ -n "${PYRO_NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "$DMG" --keychain-profile "$PYRO_NOTARY_PROFILE" --wait
  xcrun stapler staple "$DMG"
fi
hdiutil verify -quiet "$DMG"
(cd "$DIST" && shasum -a 256 "Pyro-$VERSION.dmg" | tee "Pyro-$VERSION.dmg.sha256")
