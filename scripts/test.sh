#!/bin/sh
# Run the repo's XCTest-style tests without Xcode. CLT-only machines have no
# XCTest.framework, so this builds a tiny compatible shim and executes the real
# test files against the real source. Keep the test files XCTest-shaped so the
# same suite also runs under Xcode's `swift test`.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
OUT="$ROOT/.build/test-harness"
SDK=$(xcrun --show-sdk-path)
mkdir -p "$OUT"

echo "== build XCTest shim"
swiftc -sdk "$SDK" -emit-library -emit-module -module-name XCTest -enable-testing \
    -emit-module-path "$OUT/XCTest.swiftmodule" -o "$OUT/libXCTest.dylib" \
    "$ROOT/Tests/Support/XCTestShim.swift"

echo "== build SleeplessCore"
swiftc -sdk "$SDK" -emit-library -emit-module -module-name SleeplessCore -enable-testing \
    -emit-module-path "$OUT/SleeplessCore.swiftmodule" -o "$OUT/libSleeplessCore.dylib" \
    "$ROOT"/Sources/SleeplessCore/*.swift

echo "== compile and run tests"
swiftc -sdk "$SDK" -I "$OUT" -L "$OUT" -lXCTest -lSleeplessCore -enable-testing \
    -Xlinker -rpath -Xlinker "$OUT" \
    "$ROOT"/Tests/SleeplessCoreTests/*.swift "$ROOT/Tests/Support/main.swift" \
    -o "$OUT/tests"

DYLD_LIBRARY_PATH="$OUT" "$OUT/tests"
