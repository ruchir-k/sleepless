#!/bin/sh
# Generate the Sleepless .icns and reusable PNG from Lucide coffee geometry.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
OUT="$ROOT/.build/icon"
SDK=$(xcrun --show-sdk-path)

mkdir -p "$OUT"
swiftc -sdk "$SDK" -O \
    "$ROOT/scripts/AppIcon.swift" \
    "$ROOT/Sources/SleeplessCore/CoffeeMarkGeometry.swift" \
    "$ROOT/Sources/SleeplessCore/CoffeeMarkRenderer.swift" \
    -o "$OUT/app-icon"
"$OUT/app-icon" "$ROOT"
