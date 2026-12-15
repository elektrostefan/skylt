#!/bin/bash
# Builds SpaceOverlay.app into ./build using only the Swift toolchain (no Xcode needed).
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
BIN="$(swift build -c release --show-bin-path)/SpaceOverlay"

APP="build/SpaceOverlay.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/SpaceOverlay"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# Ad-hoc sign so macOS keeps a stable identity for the bundle (Screen Recording
# permission may need re-granting after each rebuild with ad-hoc signing).
codesign --force --sign - "$APP"

echo "Built $APP"
echo "Run with: open $APP"
