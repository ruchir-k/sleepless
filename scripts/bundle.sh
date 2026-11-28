#!/bin/sh
# Assemble an ad-hoc signed Sleepless.app from the release binary.
# The Makefile builds the binary first; this script only packages it.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN="$ROOT/.build/release/Sleepless"
APP="$ROOT/Sleepless.app"

if [ ! -x "$BIN" ]; then
    echo "missing release binary: $BIN (run 'swift build -c release' first)" >&2
    exit 1
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Sleepless"
cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"
ICON="$ROOT/.build/icon/AppIcon.icns"
if [ ! -f "$ICON" ]; then
    echo "missing AppIcon.icns (run 'make icon' first)" >&2
    exit 1
fi
cp "$ICON" "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
