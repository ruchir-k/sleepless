# Sleepless

Sleepless is a small macOS menu bar app that reassures you your Mac will not
system-sleep while agents run. It watches system power assertions and gives
you direct control over `/usr/bin/caffeinate` without tracking individual
agents.

## Requirements

- macOS 13 or later
- Swift 5.9+ with Command Line Tools or Xcode

## Build and test

```bash
make build   # debug build
make test    # runs the XCTest-shaped suite via a CLT-compatible harness
make bundle  # builds release and creates an ad-hoc signed Sleepless.app
make install # copies Sleepless.app to ~/Applications
make run     # builds, bundles, and opens Sleepless.app
```

`swift test` works when XCTest is installed with Xcode. On Command Line Tools
only machines, `scripts/test.sh` builds a minimal XCTest-compatible shim and
runs the same test files. `bundle.sh` consumes the release binary built by the
Makefile; it does not build Swift itself.

## Menu

- Status line: `Protected`, `Awake, but not by caffeinate`, or `At risk`
- `Turn On` / `Turn Off`: start or stop Sleepless's own caffeinate child
- `Prevent idle sleep` (`-i`) and `Prevent system sleep on AC` (`-s`)
- `Launch at Login`: controls the real `SMAppService` login item (default off)
- `Quit`: asks for confirmation when a session is active, then stops it

The icon is a coffee cup with a status dot: green for protected, amber for
incidentally awake, grey for at risk.

## Safety behavior

- Sleepless starts its own `/usr/bin/caffeinate` with `-w <app pid>`, so the
  child exits if Sleepless crashes.
- A caffeinate process started elsewhere is read-only: Sleepless reports it
  but never signals it.
- Turning Sleepless off stops only its own child.
- Turning either sleep-prevention flag off with no flags left disables
  `Turn On`.
- Display-sleep assertions (`-d`) do not count as protection.
- No network access, telemetry, or per-agent tracking.

## Manual checklist

After `make install`:

```bash
open ~/Applications/Sleepless.app
```

1. Start `/usr/bin/caffeinate -i -t 60` in a terminal; the menu turns green.
2. Stop that process; the menu returns to amber or grey.
3. Choose `Turn On`; the menu turns green and shows
   `caffeinate (this app)`.
4. Choose `Turn Off`; the child exits.
5. Start an external caffeinate, press `Turn Off`, and confirm the external
   process is still running.
6. Uncheck both flags; `Turn On` becomes disabled.
7. Quit while active; confirm the prompt stops only Sleepless's child.
8. `kill -9` the Sleepless process while active; its caffeinate child exits
   within about one second.
9. Toggle `Launch at Login` and confirm the entry appears/disappears in
   System Settings → General → Login Items & Extensions.
