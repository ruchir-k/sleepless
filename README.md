# Sleepless

<img src="docs/icon.png" width="96" alt="Sleepless icon">

<p align="center">
  <strong>A tiny macOS menu bar app that tells you — at a glance — whether caffeinate is really keeping your Mac awake.</strong>
</p>

Sleepless watches macOS sleep assertions and gives you one-tap control over
`/usr/bin/caffeinate`. It is deliberately agent-agnostic: it does not care
which coding agent, terminal, or harness you use. It answers one question:

> Will the Mac system-sleep right now, and is caffeinate the reason it won't?

## Why it exists

macOS daemons such as `bluetoothd`, `coreaudiod`, and `powerd` routinely hold
system-sleep assertions. A light based on *any* assertion would be green almost
all the time and would tell you nothing about your own protection. Sleepless
only turns green when a `caffeinate` process actually holds a system-sleep
assertion.

![Sleepless Protected state](docs/screenshots/protected.png)

<details>
<summary>More states</summary>

**Incidentally awake** — the Mac is awake because something else holds an
assertion. This can still sleep later; it is not protection.

![Sleepless incidentally awake state](docs/screenshots/incidentally-awake.png)

**Both flags off** — with neither `-i` nor `-s` selected, Turn On is disabled.

![Sleepless with both flags off](docs/screenshots/both-flags-off.png)

</details>

## Status at a glance

| Icon dot | Status line | Meaning |
| :--- | :--- | :--- |
| Green | `● Protected · caffeinate (this app) · 00:42` | A caffeinate process holds a system-sleep assertion. |
| Amber | `◐ Awake, but not by caffeinate` | Some other process holds an assertion; this is temporary and not reliable protection. |
| Grey | `○ At risk — the Mac can sleep` | No system-sleep assertion was found. |

The status is polled every 2 seconds. If reading assertions fails, Sleepless
renders **At risk** rather than showing a false green.

## Quick start

```bash
git clone https://github.com/ruchir-k/sleepless.git
cd sleepless
make install
open ~/Applications/Sleepless.app
```

Then click the coffee-cup icon in the menu bar and choose **Turn On**.

> **Note:** Launch at Login starts Sleepless, but the caffeinate session is
> intentionally **off** on every launch. You still need to press Turn On.

## Menu

| Item | What it does |
| :--- | :--- |
| `Turn On` / `Turn Off` | Starts or stops Sleepless's own `/usr/bin/caffeinate` child. |
| `Prevent idle sleep` | Toggles `-i` (`PreventUserIdleSystemSleep`). On by default. |
| `Prevent system sleep on AC` | Toggles `-s` (`PreventSystemSleep`). On by default. `-s` only applies on AC power. |
| `Launch at Login` | Controls the real `SMAppService` login item. Off by default. |
| `Quit` | Confirms before quitting while a session is active, then stops the child. |

Changing a flag during an active session restarts the child with the new
flags. If both flags are turned off, the child is stopped and `Turn On` becomes
disabled.

## Safety behavior

- Sleepless spawns its own `/usr/bin/caffeinate` with `-w <app pid>`. If the app
  crashes or is killed with `kill -9`, the child exits on its own.
- **External caffeinate is read-only.** Sleepless reports it in the menu but
  never signals a process it did not start. Turn Off stops only Sleepless's
  own child.
- Display-sleep assertions (`caffeinate -d`) do not count as protection.
- No per-agent tracking, network access, or telemetry.
- No session state is persisted: each launch starts with caffeinate off.

## Build and test

Requirements: macOS 13+ and Swift 5.9+ (Command Line Tools or Xcode).

```bash
make build   # debug build
make test    # runs the XCTest-shaped suite via a CLT-compatible harness
make bundle  # builds release and creates an ad-hoc signed Sleepless.app
make install # copies Sleepless.app to ~/Applications
make run     # builds, bundles, and opens Sleepless.app
```

`swift test` also works when XCTest is installed with Xcode. On Command Line
Tools-only machines, `scripts/test.sh` builds a minimal XCTest-compatible shim
and runs the same test files. `bundle.sh` consumes the release binary built by
the Makefile; it does not build Swift itself.

The bundle is ad-hoc signed with `codesign --force --sign -`, has
`LSUIElement = true`, and uses the bundle identifier
`com.ruchirkumbhare.sleepless`.

## Manual checklist

After `make install`, launch from `~/Applications` and verify:

1. Run `/usr/bin/caffeinate -i -t 60` in a terminal → the menu turns green.
2. Stop that process → the menu returns to amber or grey.
3. Choose **Turn On** → green, with holder `caffeinate (this app)`.
4. Choose **Turn Off** → the child exits.
5. Start an external caffeinate, press **Turn Off**, and confirm the external
   process survives.
6. Uncheck both flags → **Turn On** becomes disabled.
7. Quit while active → confirmation stops only Sleepless's child.
8. `kill -9` the Sleepless process while active → its child exits within about
   one second.
9. Toggle **Launch at Login** and check System Settings → General → Login Items
   & Extensions.

## Project layout

```
Sources/SleeplessCore/  pure state + command logic and unit tests
Sources/Sleepless/      AppKit status item, IOKit monitor, controllers
Tests/Support/          CLT-compatible XCTest shim and runner
scripts/                local test runner and bundle assembler
docs/screenshots/       real screenshots used in this README
docs/icon.png           reusable logo, generated by `make icon`
```

## Credits

The coffee mark is based on [Lucide's `coffee` icon](https://github.com/lucide-icons/lucide/blob/main/icons/coffee.svg) (ISC licensed); see [LICENSES.md](LICENSES.md).
