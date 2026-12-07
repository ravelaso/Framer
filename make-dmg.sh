#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG="Release"
SYMROOT="$SCRIPT_DIR/build"
APP="$SYMROOT/$CONFIG/Framer.app"
STAGE="$SCRIPT_DIR/dist/dmg"
DMG="$SCRIPT_DIR/dist/Framer.dmg"

echo "▸ Building Framer ($CONFIG)..."
xcodebuild -project "$SCRIPT_DIR/Framer.xcodeproj" -target Framer -configuration "$CONFIG" SYMROOT="$SYMROOT" build 2>&1 | tail -5

if [ ! -d "$APP" ]; then
  echo "✗ Build failed — .app not found at $APP"
  exit 1
fi

echo "▸ Staging DMG..."
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

echo "▸ Creating disk image..."
mkdir -p "$SCRIPT_DIR/dist"
rm -f "$DMG"
hdiutil create -volname "Framer" -srcfolder "$STAGE" -ov -format UDZO "$DMG"

echo "✓ Done: $DMG"
