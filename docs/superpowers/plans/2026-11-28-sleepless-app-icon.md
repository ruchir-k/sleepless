# Sleepless App Icon Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give Sleepless one ISC-licensed Lucide coffee mark in the menu bar, Finder, Login Items, and README.

**Architecture:** Store Lucide’s `coffee` SVG paths as a small AppKit-free geometry value in `SleeplessCore`. `StatusIconRenderer` turns that geometry into `NSBezierPath` for the menu bar; a standalone generator compiles the same geometry file and draws an `.icns` plus a reusable PNG. The bundle copies the generated `.icns` and declares it in `Info.plist`.

**Tech Stack:** Swift 6, AppKit, Core Graphics, SwiftPM, `iconutil`, Lucide `coffee` SVG (ISC), existing CLT test harness.

**Spec:** `docs/superpowers/specs/2026-11-28-sleepless-app-icon-design.md`

## Global Constraints

- macOS 13+, Swift 6 tools, Command Line Tools only (no Xcode, no `swift test`).
- `scripts/test.sh` is the canonical test runner; keep test files XCTest-shaped.
- `scripts/bundle.sh` consumes a release binary built by the Makefile; do not make it build Swift itself.
- Bundle remains ad-hoc signed, non-sandboxed, `LSUIElement = true`, identifier `com.ruchirkumbhare.sleepless`.
- Lucide ISC copyright notice and source URL must be retained in `LICENSES.md`.
- No network access, telemetry, or new runtime dependency in the app.
- No dynamic per-state app icon: the Finder icon always uses the green Protected dot.

## Review Focus

- **Menu bar legibility at 18 px in light and dark menu bars** — the mark must still read as a mug with steam; verify visually after Task 1 in both appearances.
- **Finder list legibility at 16 and 32 px** — the `.icns` must stay recognizable; inspect generated thumbnails after Task 2.
- **SF Symbols prohibition** — no `cup.and.saucer.fill` or confusingly similar saucer glyph may remain in app icon art; grep `Sources/Sleepless` for `systemSymbolName` after Task 1.
- **Attribution completeness** — `LICENSES.md` must contain the Lucide ISC notice and exact SVG source URL; verify after Task 2.
- **Bundle integrity** — adding a resource must not break ad-hoc signing or the `LSUIElement` flag; verify `codesign -dv` and `plutil` after Task 2.

---

### Task 1: Lucide coffee mark in the menu bar

**Files:**
- Create: `Sources/SleeplessCore/CoffeeMarkGeometry.swift`
- Modify: `Sources/Sleepless/StatusIconRenderer.swift`
- Test: `Tests/SleeplessCoreTests/CoffeeMarkGeometryTests.swift`

**Interfaces:**
- Consumes: the four `<path>` elements in `https://raw.githubusercontent.com/lucide-icons/lucide/main/icons/coffee.svg`
- Produces: `CoffeeMarkPath.Segment` (`.move(CGPoint)`, `.line(CGPoint)`, `.curve(CGPoint, CGPoint, CGPoint)`), `CoffeeMarkPath.segments: [Segment]`, `CoffeeMarkGeometry.steam: [CoffeeMarkPath]` and `CoffeeMarkGeometry.mug: CoffeeMarkPath`. `StatusIconRenderer.image(for:)` keeps its existing signature.

- [ ] **Step 1: Write the failing test**

Create `Tests/SleeplessCoreTests/CoffeeMarkGeometryTests.swift`:

```swift
import XCTest
import CoreGraphics
@testable import SleeplessCore

final class CoffeeMarkGeometryTests: XCTestCase {
    func testSteamStrokesMatchLucideCoffee() {
        XCTAssertEqual(CoffeeMarkGeometry.steam.count, 3)

        var xs: [CGFloat] = []
        for path in CoffeeMarkGeometry.steam {
            XCTAssertEqual(path.segments.count, 2)
            if case .move(let start)? = path.segments.first { xs.append(start.x) }
            var endY: CGFloat?
            if case .line(let end)? = path.segments.last { endY = end.y }
            XCTAssertEqual(endY, 4)
        }
        XCTAssertEqual(xs, [10, 14, 6])
    }

    func testMugStartsAtLucidePoint() {
        var start: CGPoint?
        if case .move(let point)? = CoffeeMarkGeometry.mug.segments.first { start = point }
        XCTAssertEqual(start, CGPoint(x: 17, y: 9))
        XCTAssertTrue(CoffeeMarkGeometry.mug.segments.count > 4)
    }
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `scripts/test.sh`
Expected: FAIL — compile error that `CoffeeMarkGeometry` does not exist.

- [ ] **Step 3: Implement `CoffeeMarkGeometry`**

Create `Sources/SleeplessCore/CoffeeMarkGeometry.swift`. Define `public struct CoffeeMarkPath: Equatable` with `public enum Segment: Equatable` cases `move`, `line`, and `curve(CGPoint, CGPoint, CGPoint)`, plus `public let segments: [Segment]`. Define `public enum CoffeeMarkGeometry` with `public static let steam: [CoffeeMarkPath]` and `public static let mug: CoffeeMarkPath`.

Translate the four Lucide paths in exact order into normalized 24×24 coordinates: `M10 2v2`, `M14 2v2`, the mug path beginning `M16 8a1 1 0 0 1 1 1…`, and `M6 2v2`. Convert SVG arcs to cubic Béziers with `kappa = 0.5522847498`. Keep the values as static data; do not add an SVG parser.

- [ ] **Step 4: Replace the menu-bar symbol artwork**

In `StatusIconRenderer.image(for:)`, remove the `NSImage(systemSymbolName:)` branch and `drawFallbackCup`. Draw `CoffeeMarkGeometry.steam` and `.mug` mapped from their 24×24 space into `cupRect`, using `NSBezierPath` with `lineWidth` scaled to the rect. Keep `dotRect`, the label-colored dot outline, and `dotColor(for:)` unchanged. Keep `image.isTemplate = false`.

- [ ] **Step 5: Run tests and build**

Run: `scripts/test.sh && swift build`
Expected: tests PASS (`Executed 19 tests, 0 failures`); build succeeds.

- [ ] **Step 6: Verify no SF Symbol remains and inspect appearance**

Run: `grep -R "systemSymbolName" Sources/Sleepless`
Expected: no output.

Open the app in both light and dark menu bars and confirm the steaming mug reads clearly at menu-bar size.

- [ ] **Step 7: Commit**

```bash
git add Sources/SleeplessCore/CoffeeMarkGeometry.swift Sources/Sleepless/StatusIconRenderer.swift Tests/SleeplessCoreTests/CoffeeMarkGeometryTests.swift
git commit -m "feat: use Lucide coffee mark in menu bar"
```

### Task 2: Generate and ship the app icon

**Files:**
- Create: `scripts/AppIcon.swift`, `scripts/make-icon.sh`, `LICENSES.md`, `docs/icon.png`
- Modify: `Makefile`, `Info.plist`, `scripts/bundle.sh`, `README.md`

**Interfaces:**
- Consumes: `CoffeeMarkGeometry` from Task 1.
- Produces: `make icon`, `.build/icon/AppIcon.icns`, `docs/icon.png`, and `Sleepless.app/Contents/Resources/AppIcon.icns` after `make bundle`.

- [ ] **Step 1: Verify the missing target fails**

Run: `make icon`
Expected: FAIL — `No rule to make target 'icon'`.

- [ ] **Step 2: Write the icon generator source**

Create `scripts/AppIcon.swift`. It imports AppKit and CoreGraphics, imports nothing from `SleeplessCore`, and is compiled together with `Sources/SleeplessCore/CoffeeMarkGeometry.swift`. It must:
  - draw a 1024×1024 dark rounded tile (`#1c1c1e`) with corner radius 224;
  - draw `CoffeeMarkGeometry.mug` and `.steam` in white, centered and scaled to roughly 62% of the tile;
  - draw a green (`#30d158`) status dot with a tile-colored outline in the lower-right;
  - write `docs/icon.png` at 1024×1024;
  - write 10 PNGs into `.build/icon/AppIcon.iconset` named `icon_16x16.png`, `icon_16x16@2x.png`, …, `icon_512x512.png`, `icon_512x512@2x.png`, each rendered directly at its target size;
  - then run `iconutil -c icns .build/icon/AppIcon.iconset -o .build/icon/AppIcon.icns`.

- [ ] **Step 3: Write the shell wrapper and Makefile target**

Create `scripts/make-icon.sh` with `set -eu`, resolving `ROOT` like `scripts/test.sh`, then invoking `swiftc -sdk "$(xcrun --show-sdk-path)"` on `scripts/AppIcon.swift` and `Sources/SleeplessCore/CoffeeMarkGeometry.swift` into `.build/icon/app-icon`, and running it.

In `Makefile`, add `icon` to `.PHONY` and add:

```make
icon:
	scripts/make-icon.sh
```

Make `bundle` depend on `icon` before `swift build -c release`.

- [ ] **Step 4: Run the generator and verify outputs**

Run: `make icon`
Expected: `docs/icon.png` and `.build/icon/AppIcon.icns` exist.

Run: `sips -g pixelWidth -g pixelHeight docs/icon.png | tail -2`
Expected: `pixelWidth: 1024`, `pixelHeight: 1024`.

Run: `ls .build/icon/AppIcon.iconset | wc -l`
Expected: `10`.

- [ ] **Step 5: Wire the icon into the bundle**

Add to `Info.plist` inside `<dict>`:

```xml
<key>CFBundleIconFile</key>
<string>AppIcon.icns</string>
```

In `scripts/bundle.sh`, after copying `Info.plist`, copy `.build/icon/AppIcon.icns` to `$APP/Contents/Resources/AppIcon.icns`. If it is missing, exit with the message `missing AppIcon.icns (run 'make icon' first)`.

- [ ] **Step 6: Add attribution**

Create `LICENSES.md` containing the Lucide project ISC notice verbatim (copyright `2026 Lucide Icons and Contributors`), the ISC permission text, and the source URL `https://github.com/lucide-icons/lucide/blob/main/icons/coffee.svg`. Add a one-line link to `LICENSES.md` from `README.md`.

- [ ] **Step 7: Show the logo in the README**

In `README.md`, add `<img src="docs/icon.png" width="96" alt="Sleepless icon">` above the existing centered title paragraph. Do not change the product copy or status explanations.

- [ ] **Step 8: Verify bundle, signature, and installed icon**

Run: `scripts/test.sh && make bundle`
Expected: 19 tests pass; bundle created.

Run: `codesign -dv --verbose=4 Sleepless.app 2>&1 | grep -E 'Identifier|flags='`
Expected: `Identifier=com.ruchirkumbhare.sleepless` and `flags=0x2(adhoc)`.

Run: `plutil -extract CFBundleIconFile raw -o - Sleepless.app/Contents/Info.plist`
Expected: `AppIcon.icns`.

Run: `make install`, open `~/Applications/Sleepless.app`, and confirm in Finder and Login Items that the app shows the new icon.

- [ ] **Step 9: Commit**

```bash
git add Makefile Info.plist LICENSES.md README.md docs/icon.png scripts/AppIcon.swift scripts/bundle.sh scripts/make-icon.sh
git commit -m "feat: ship Lucide coffee app icon"
```
