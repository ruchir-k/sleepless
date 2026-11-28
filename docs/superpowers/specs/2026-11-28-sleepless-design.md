# Sleepless — Design

**Date**: 2026-11-28
**Status**: Draft — awaiting approval
**Repo**: `~/Documents/codebases/sleepless`

## Intent

The user runs coding agents locally and uses `caffeinate` to keep the Mac from sleeping while they run. They want two things in one menu bar item:

1. **Reassurance**: at a glance, is the Mac currently protected from system sleep by caffeinate?
2. **Control**: turn caffeinate on or off, with the flags that matter, without going back to a terminal.

The app is deliberately agent-agnostic. It does not know or care which agent, harness, or terminal is running. It answers one question: **will the Mac system-sleep right now, and is caffeinate the reason it won't?**

### Why not "any sleep assertion"

macOS daemons routinely hold system-sleep assertions (`coreaudiod`, `powerd` while the display is on, `bluetoothd`). A light based on any assertion would be green almost all the time and would not tell the user whether *their* protection is active. See [ADR 0001](../../adr/0001-caffeinate-specific-status.md).

## Goals

- Show, at a glance, whether a `caffeinate` process is holding a system-sleep assertion.
- Distinguish **Protected** (caffeinate is doing it), **Incidentally awake** (something else is), and **At risk** (nothing is).
- Start and stop Sleepless's own caffeinate with `-i` and `-s`.
- Never interfere with caffeinate started outside the app.
- Stay lightweight: one small native AppKit process, no third-party dependencies.
- Work with any agent or harness, because it does not model agents at all.

## Non-goals

- A general sleep-prevention manager for other apps (Amphetamine, KeepingYouAwake, etc.).
- An agent supervisor, process monitor, or job runner.
- A timer or scheduler for sessions (v1).
- Display-sleep control (the user wants the screen off).
- Notarized distribution or a Mac App Store build (v1 is personal).
- Full `caffeinate` flag coverage (`-d`, `-m`, `-u` are not exposed in v1).

## Anti-goals

- Green when caffeinate is not actually protecting the Mac (false reassurance).
- Killing or altering a caffeinate the user started elsewhere.
- Leaving an orphaned caffeinate behind after the app quits.
- Being heavier than the thing it monitors.
- A light that is noisy or ambiguous enough that the user stops trusting it.

## Constraints

- macOS 13+ (the target machine is macOS 27.0.1).
- Only Command Line Tools are installed; no full Xcode. Build with SwiftPM.
- Non-sandboxed in v1 for simplicity. A sandboxed app can technically call IOKit and spawn `/usr/bin/caffeinate`, but staying unsandboxed keeps the build and login-item setup straightforward.
- Menu-bar-only (`LSUIElement=1`), no Dock icon.
- Personal use: ad-hoc code signing, no notarization. Ad-hoc signing is mandatory on macOS 27 — unsigned bundles are refused at launch.

## Domain terms

See [`GLOSSARY.md`](../../../GLOSSARY.md) for **System sleep**, **Display sleep**, **Sleep assertion**, **Holder**, **Protected**, **Incidentally awake**, **At risk**, **Caffeinate**, **Own caffeinate**, **External caffeinate**, **Session**, and **Agent**.

## Approaches considered

| Approach | What it is | Trade-off | Verdict |
|---|---|---|---|
| Native AppKit `NSStatusItem` app | A small Swift app owning a status item, reading IOKit directly | Leanest runtime, no dependencies, precise process ownership; more code than a script | **Chosen** |
| SwiftUI `MenuBarExtra` app | SwiftUI wrapper around a status item | Simpler UI code, but heavier runtime and a higher macOS floor | Rejected — AppKit is leaner |
| SwiftBar plugin | A shell script rendered by SwiftBar | Fastest to build, but adds a third-party host and requires scraping `pmset` | Rejected — not standalone, noisier detection |
| Übersicht / Hammerspoon | Widget/automation hosts | Visual flexibility, but heavy and niche | Rejected |

## The design

### Shape

A menu-bar-only AppKit app. One `NSStatusItem`; left-click opens an `NSMenu`. No window, no Dock icon. The app polls the system's sleep assertions on a short timer and updates the icon and menu when the state changes.

### State model

Three states, derived from the current set of **Sleep assertions**:

| State | Condition | Icon |
|---|---|---|
| **Protected** | At least one `caffeinate` process holds a system-sleep assertion (`PreventUserIdleSystemSleep`, `PreventSystemSleep`, or any caffeinate-held assertion that prevents system sleep) | Green |
| **Incidentally awake** | No caffeinate system-sleep assertion, but at least one other process holds one | Amber |
| **At risk** | No process holds a system-sleep assertion | Grey |

Display-sleep assertions (`PreventUserIdleDisplaySleep`) are ignored for the state: they keep the screen on, not the system awake, and do not protect agents.

The menu always lists the current holders and, when the state is **Incidentally awake**, names them as the reason.

### Detection

- Read sleep assertions through `IOPMCopyAssertionsByProcess` (IOKit `pwr_mgt`), not by parsing `pmset` output. It returns a `CFDictionary` keyed by PID; each value is an array of assertion dictionaries with `AssertType`, `AssertLevel`, `AssertName`, `Process Name`, `AssertPID`, and other keys. Swift bridges the top level as `[Int: [[String: Any]]]`.
- A holder is **caffeinate** when its `AssertType` (or `AssertionTrueType`) is `PreventUserIdleSystemSleep` or `PreventSystemSleep` and the owning PID resolves to `/usr/bin/caffeinate` (or the assertion's `Process Name` is `"caffeinate"`). Do not key off `AssertName`; use it only as a fallback.
- Map PIDs to names with `proc_pidpath` (reliable for root-owned daemons) and fall back to the assertion's `Process Name`. `proc_name` returns empty for root-owned processes, and `NSRunningApplication` is `nil` for daemons; reserve it for GUI apps.
- Poll on a short timer (initial: 2 seconds; a 1-second poll costs about 78 µs per call). Update the status item only when the derived state or holder list changes.
- There is no public notification API for assertion changes, so polling is the practical path.
- Read undocumented dictionary keys defensively (`as?`), and match on both `AssertType` and `AssertionTrueType` because the OS may substitute a support type.

#### Verified API notes

- `IOPMCopyAssertionsByProcess(&raw)` returns an owned `CFDictionary` (`takeRetainedValue()`); bridge as `[Int: [[String: Any]]]`.
- `caffeinate`'s assertion is owned by the caffeinate PID, with `AssertName = "caffeinate command-line tool"` and `Process Name = "caffeinate"`. With a utility argument, it is still caffeinate's, with `Details = "caffeinate asserting on behalf of '<cmd>' (pid N)"`.
- Flag → assertion type: `-i` → `PreventUserIdleSystemSleep`; `-s` → `PreventSystemSleep`; `-d` → `PreventUserIdleDisplaySleep`; `-m` → `PreventDiskIdle`; `-u` → `UserIsActive` (5 s default). `-s` silently does nothing on battery.
- `proc_name` returns empty for root-owned daemons; `proc_pidpath` works. `PROC_PIDPATHINFO_MAXSIZE` is not importable into Swift; use `4 * Int(MAXPATHLEN)`.
- No public assertion-change notification exists; polling is the path. A 1-second poll costs about 78 µs.

### Control

- **Turn On** spawns `/usr/bin/caffeinate` with `-i` and/or `-s` per the checkboxes, plus `-w <our pid>`, as a child `Process`. `-w` makes caffeinate self-release if Sleepless dies unexpectedly, so there is no orphan even on a crash. The app records the PID and start time.
- **Turn Off** terminates only that child. If it does not exit promptly, escalate to `SIGKILL` after a short timeout.
- The checkboxes (`-i` and `-s`, both on by default) are preferences. Changing one during an active session restarts the child with the new flags; the gap is sub-second.
- **External caffeinate is read-only.** The menu shows `caffeinate — Terminal` (or similar) as a holder, but Turn Off only controls the app's own child. The app never signals a process it did not start.
- If the child exits unexpectedly, the state simply falls to **Incidentally awake** or **At risk**; the app does not auto-restart in v1.
- We spawn `caffeinate` rather than creating an in-process `IOPMAssertion`, so the app's own protection is visible to the same detection path as external caffeinate.

### Quitting

- If **Own caffeinate** is running, Quit shows a confirmation: quitting stops caffeinate. Confirm stops the child and exits; cancel keeps the app running.
- `applicationWillTerminate` terminates the child immediately. The `-w <our pid>` argument is the safety net if the app dies without a clean quit.
- No orphaned caffeinate: the child is tied to the app's lifetime.

### Launch at login

- A menu toggle, **default off** (the user's choice).
- Implemented with `SMAppService.mainApp` (macOS 13+). Ad-hoc signing is sufficient; the app must be a real `.app` bundle with a stable `CFBundleIdentifier` in a stable location (`~/Applications` via `make install`).
- `SMAppService.status == .notFound` before the first registration is normal, not an error. `register()` moves it to `.enabled`; if the user revokes it in System Settings, it becomes `.requiresApproval` and the app should deep-link to Login Items.
- Registration is tied to the bundle path; moving or rebuilding the app requires re-registration. The toggle reflects the actual `SMAppService` status, not just a stored boolean.
- A LaunchAgent in `~/Library/LaunchAgents` is the fallback if `SMAppService` proves unreliable for the dev build.

### Menu bar icon

A template coffee cup (SF Symbol `cup.and.saucer.fill`) rendered in the menu bar's native text color, with a small status dot in the lower-right corner:

- **Green** dot: **Protected**
- **Amber** dot: **Incidentally awake**
- **Grey** dot: **At risk**

The template cup adapts to light and dark menu bars; the dot carries the state. The status item's tooltip and accessibility label read "Sleepless — protected by caffeinate" (or the matching state).

### Menu layout

Compact, one screen, no submenus:

```
Sleepless
──────────────────────────────
● Protected · caffeinate (this app) · 42m
──────────────────────────────
Turn Off
☑ Prevent idle sleep            -i
☑ Prevent system sleep on AC    -s
──────────────────────────────
Launch at Login
Quit
```

In **Incidentally awake**, the status line becomes `◐ Awake, but not by caffeinate`, with the other holders on the next line, and Turn On is offered. In **At risk**, it becomes `○ At risk — the Mac can sleep`. The app name is a disabled header; the duration is shown; the "also keeping awake" names appear only in the amber state.

### Preferences

- `preventIdleSleep` (`-i`): default `true`
- `preventSystemSleep` (`-s`): default `true`
- `launchAtLogin`: default `false`
- Stored in `UserDefaults`. Session state (running or not) is not persisted; on launch, caffeinate is off.

### Build and packaging

- SwiftPM executable target, platform `.macOS(.v13)`, linking `IOKit` and `ServiceManagement`.
- `Sources/Sleepless/main.swift` sets up `NSApplication.shared`, `setActivationPolicy(.accessory)`, an `AppDelegate`, and `app.run()`. A file named `main.swift` cannot use `@main`.
- `Info.plist`: `CFBundleIdentifier`, `CFBundleExecutable` (must match the binary), `CFBundlePackageType=APPL`, `CFBundleName`, `CFBundleShortVersionString`, `CFBundleVersion`, `LSMinimumSystemVersion=13.0`, `LSUIElement=true`, `NSHighResolutionCapable=true`.
- `scripts/bundle.sh` builds a release binary, assembles `Sleepless.app`, copies the binary and plist, and ad-hoc signs it: `codesign --force --sign - Sleepless.app`. Ad-hoc signing is mandatory on macOS 27; unsigned bundles are refused at launch.
- `make build`, `make bundle`, `make test`, `make install` (copies to `~/Applications` for a stable login-item path), `make run`.
- No Xcode project, no notarization, no sandbox. `swift build` under CLT-only emits two harmless `ld` search-path warnings.

### Testing

- Unit tests for the state reducer: given a set of assertions and PIDs, derive **Protected** / **Incidentally awake** / **At risk**.
- Unit tests for flag assembly (`-i`, `-s`, both, plus `-w`).
- Manual checks:
  - Run `caffeinate -i` in a terminal → **Protected**.
  - Kill it → **Incidentally awake** or **At risk**, depending on other holders.
  - Turn on from the app → **Protected**, holder is "this app".
  - Turn off from the app → child exits, state updates.
  - Quit while active → confirmation, no orphan.
  - Kill the app while active → caffeinate exits within ~1 s (the `-w` safety net).
  - Toggle launch at login → registration state matches.

### Logging

- `os_log` for child spawn/exit, state transitions, and assertion-read failures.
- No telemetry, no network.

## What's left to the builder

- Tune the polling interval and the child-termination timeout.
- Implement the status-item icon rendering (template cup + status dot).
- Implement and verify launch-at-login registration from the installed `~/Applications/Sleepless.app`.
- Format holder names for display, including multiple holders and the "this app" label.
- Handle edge cases: no `caffeinate` binary, spawn failure, IOKit read failure, multiple holders, and caffeinate assertions whose `AssertionTrueType` differs from `AssertType`.
- Decide whether to surface a one-time notification when launch-at-login registration needs approval.

## Approval

This is the short design for approval. Once approved, the next step is a written implementation plan (writing-plans), then code.
