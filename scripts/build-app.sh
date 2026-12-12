#!/usr/bin/env bash
# Builds build/WorkTimer.app (release, universal, ad-hoc signed).
# With VERSION set (e.g. VERSION=0.2.0), stamps that version into the bundle
# and also writes build/WorkTimer-$VERSION.zip for a GitHub release.
set -euo pipefail
cd "$(dirname "$0")/.."

ARCHS=(--arch arm64 --arch x86_64)
swift build -c release "${ARCHS[@]}"
BIN="$(swift build -c release "${ARCHS[@]}" --show-bin-path)/WorkTimer"
APP=build/WorkTimer.app

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/WorkTimer"
cp Resources/Info.plist "$APP/Contents/Info.plist"
if [[ -n "${VERSION:-}" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
fi
codesign --force --sign - "$APP"
echo "Built $APP"

if [[ -n "${VERSION:-}" ]]; then
  ZIP="build/WorkTimer-$VERSION.zip"
  rm -f "$ZIP"
  ditto -c -k --keepParent "$APP" "$ZIP"
  echo "Packed $ZIP ($(shasum -a 256 "$ZIP" | cut -d' ' -f1))"
fi
