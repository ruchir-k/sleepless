<p align="center">
  <img src="docs/icon.png" width="96" alt="Sleepless icon">
</p>

<h1 align="center">Sleepless</h1>

<p align="center">
  <strong>Your Mac won't sleep while your agents run. And you'll know — at a glance — that it won't.</strong>
</p>

A tiny macOS menu bar app that watches sleep assertions and gives you one-tap
control over `/usr/bin/caffeinate`. It is agent-agnostic: it does not care which
coding agent, terminal, or harness you use.

![Sleepless Protected state](docs/screenshots/protected.png)

## The problem

Your agents can run for hours. macOS will happily system-sleep in the middle of
them — unless something holds a sleep assertion. Daemons like `bluetoothd`,
`coreaudiod`, and `powerd` hold those assertions all the time, so an indicator
that lights up on *any* assertion is green almost always and tells you nothing.
Sleepless turns green only when a `caffeinate` process actually holds a
system-sleep assertion.

## Three states, one glance

**Green — Protected.** A caffeinate process holds a system-sleep assertion.
That is the only signal that means your Mac will stay awake.

![Sleepless Protected state](docs/screenshots/protected.png)

**Amber — Awake, but not by caffeinate.** Something else holds the assertion.
The Mac may sleep later, so this is not protection.

![Sleepless incidentally awake state](docs/screenshots/incidentally-awake.png)

**Flags off — Turn On disabled.** With neither `-i` nor `-s` selected, Sleepless
refuses to start caffeinate.

![Sleepless with both flags off](docs/screenshots/both-flags-off.png)

When no system-sleep assertion exists at all, the dot goes **grey — At risk**.
If reading assertions fails, Sleepless shows grey rather than a false green.

## Quick start

```bash
git clone https://github.com/ruchir-k/sleepless.git
cd sleepless
make install
open ~/Applications/Sleepless.app
```

Then click the coffee cup in the menu bar and choose **Turn On**.

## Safe to trust

- **No network, no telemetry.** Sleepless never phones home.
- **Only its own caffeinate.** Sleepless controls only the child it started;
  external caffeinate processes are read-only.
- **Ad-hoc signed**, with no helper daemons and no sandbox.
- **Open source** — every line of it is in this repo.
- **Launch at Login off by default**, and the caffeinate session is off on
  every launch. You still need to press **Turn On**.

## Why this isn't just another keep-awake toggle

Plenty of tools keep a Mac awake. Sleepless answers a different question: *is
caffeinate actually the reason it's awake right now?* Daemons such as
`bluetoothd` and `coreaudiod` hold sleep assertions constantly, so a light based
on any assertion is meaningless. Sleepless turns green only when a `caffeinate`
process holds a system-sleep assertion — the signal that tells you your
long-running work will survive.

## For developers

### Menu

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

### Status at a glance

| Icon dot | Status line | Meaning |
| :--- | :--- | :--- |
| Green | `● Protected · caffeinate (this app) · 00:42` | A caffeinate process holds a system-sleep assertion. |
| Amber | `◐ Awake, but not by caffeinate` | Some other process holds an assertion; this is temporary and not reliable protection. |
| Grey | `○ At risk — the Mac can sleep` | No system-sleep assertion was found. |

The status is polled every 2 seconds. If reading assertions fails, Sleepless
renders **At risk** rather than showing a false green.

### Safety behavior

- Sleepless spawns its own `/usr/bin/caffeinate` with `-w <app pid>`. If the app
  crashes or is killed with `kill -9`, the child exits on its own.
- **External caffeinate is read-only.** Sleepless reports it in the menu but
  never signals a process it did not start. Turn Off stops only Sleepless's
  own child.
- Display-sleep assertions (`caffeinate -d`) do not count as protection.
- No per-agent tracking, network access, or telemetry.
- No session state is persisted: each launch starts with caffeinate off.

### Build and test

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

### Manual checklist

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

### Project layout

```
Sources/SleeplessCore/  pure state + command logic and unit tests
Sources/Sleepless/      AppKit status item, IOKit monitor, controllers
Tests/Support/          CLT-compatible XCTest shim and runner
scripts/                local test runner and bundle assembler
docs/screenshots/       real screenshots used in this README
docs/icon.png           reusable logo, generated by `make icon`
```

### Credits

The coffee mark is based on [Lucide's `coffee` icon](https://github.com/lucide-icons/lucide/blob/main/icons/coffee.svg) (ISC licensed); see [LICENSES.md](LICENSES.md).
