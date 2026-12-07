#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT="$SCRIPT_DIR/Framer.xcodeproj"
CONFIG="${1:-Debug}"
SYMROOT="$SCRIPT_DIR/build"

echo "▸ Building Framer ($CONFIG)..."
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project "$PROJECT" -target Framer -configuration "$CONFIG" SYMROOT="$SYMROOT" build 2>&1 | tail -20

APP="$SYMROOT/$CONFIG/Framer.app"

if [ ! -d "$APP" ]; then
  echo "✗ Build failed — .app not found"
  exit 1
fi

echo "✓ Built: $APP"

if [ "${2:-}" == "run" ]; then
  open "$APP"
fi
