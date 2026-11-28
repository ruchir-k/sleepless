# Sleepless app icon — short design

## Intent

Finder and Login Items currently show a generic executable icon. Give Sleepless
one coffee mark that appears in the menu bar, Finder, Login Items, and the
README.

## Goals

- Add a static `.icns` app icon built from the same artwork as the menu-bar icon.
- Wire it into `Info.plist` and `scripts/bundle.sh` so `make bundle` and
  `make install` produce a branded app.
- Keep one reusable source image in the repo for the README and GitHub page.
- Attribute the icon source correctly.

## Non-goals

- No change to menu-bar state logic; only the cup artwork changes.
- No dynamic per-state Finder icon; the app icon is always the Protected green dot.
- No new permissions, network access, or runtime behavior.

## Constraints

- CLT-only environment: no Xcode asset catalog. Generate the icon with a small
  AppKit/Swift script plus `iconutil`.
- Apple's SF Symbols HIG prohibits using symbols — or images confusingly
  similar — in app icons, logos, or trademarked use. The current menu-bar
  `cup.and.saucer.fill` is fine as UI, but cannot become the app icon.
- A permissive license is required; unlicensed artwork is not safe to use.

## Approaches

1. **Lucide `coffee` (chosen)** — ISC-licensed steaming mug, drawn with simple
   vector paths. Distinct from Apple's cup-and-saucer, polished, and quick to
   translate into our renderer. Requires keeping the copyright notice.
2. **Draw our own cup** — no attribution, but more design guesswork, and the
   existing hand-drawn fallback is close to the SF Symbol shape.
3. **Keep the SF Symbol** — rejected: Apple explicitly prohibits it in app icons.

## Implementation

- Replace `cup.and.saucer.fill` in `StatusIconRenderer.swift` with the Lucide
  `coffee` artwork (mug body, handle, and three steam strokes), keeping the
  existing status dot and state colors.
- Translate the SVG paths into `NSBezierPath` drawing rather than adding an SVG
  parser dependency; the icon is only three simple paths.
- Add `LICENSES.md` with the Lucide ISC notice and source URL
  (`https://github.com/lucide-icons/lucide/blob/main/icons/coffee.svg`).
- Add `scripts/AppIcon.swift`: draw a dark rounded tile (`#1c1c1e`), the same
  mug in white, and a lower-right green status dot. Render 16–512 px
  `@1x`/`@2x` PNGs into an `.iconset`, then run `iconutil -c icns`.
- Add `scripts/make-icon.sh` and a Makefile `icon` target; have `bundle.sh`
  copy the generated `AppIcon.icns` into `Contents/Resources`.
- Add `CFBundleIconFile = AppIcon.icns` to `Info.plist`.
- Commit `docs/icon.png` from the same renderer and show it in the README header.
- Verify with `make bundle`, `codesign -dv`, and a Finder/Login Items visual
  check; keep `scripts/test.sh` green.
