---
status: accepted
---

# Watch caffeinate, not any sleep assertion

macOS daemons routinely hold system-sleep assertions — `coreaudiod` during audio playback, `powerd` while the display is on, `bluetoothd` — so a menu bar light that turns green for *any* system-sleep assertion is green almost all the time and gives false reassurance. Sleepless therefore reports **Protected** only when a `caffeinate` process holds a system-sleep assertion; other holders produce **Incidentally awake** and are listed as secondary information. We chose this over "any assertion" (noisy) and over tying the light to a specific agent process (not agent-agnostic). Consequence: other sleep blockers such as Amphetamine read as **Incidentally awake**, not **Protected**; supporting them later means extending the holder filter.
