# Sleepless

Sleepless is a macOS menu bar app that reports whether `caffeinate` is currently preventing system sleep, and lets the user start or stop its own `caffeinate` session.

## Language

### Sleep and power

**System sleep**:
The macOS low-power state that suspends running processes; the state that can interrupt an **Agent**.
_Avoid_: sleep, idle sleep, suspend

**Display sleep**:
The screen turning off while the system keeps running; it does not interrupt an **Agent**.
_Avoid_: screen sleep, screen off

**Sleep assertion**:
A power-management claim held by a process that blocks a specific kind of sleep.
_Avoid_: power assertion, wake lock

**Holder**:
The process that owns a **Sleep assertion**.
_Avoid_: owner, claimant

### Sleepless states

**Protected**:
The state in which a **Caffeinate** process holds a **System sleep** assertion, so the Mac will not system-sleep while idle.
_Avoid_: awake, safe, active, green

**Incidentally awake**:
The state in which no **Caffeinate** process holds a **System sleep** assertion, but some other **Holder** does, so the Mac is currently prevented from sleeping but not by the user's protection.
_Avoid_: accidentally awake, amber, other

**At risk**:
The state in which no process holds a **System sleep** assertion, so the Mac can system-sleep and interrupt an **Agent**.
_Avoid_: unprotected, unsafe, asleep, grey

### Caffeinate

**Caffeinate**:
The macOS `/usr/bin/caffeinate` command, which holds **Sleep assertions**; also the tool whose activity Sleepless reports.
_Avoid_: caffeine, coffee

**Own caffeinate**:
A **Caffeinate** process started and owned by Sleepless.
_Avoid_: managed caffeinate, app caffeinate

**External caffeinate**:
A **Caffeinate** process started outside Sleepless, such as in a terminal.
_Avoid_: manual caffeinate, foreign caffeinate

**Session**:
A period during which Sleepless's **Own caffeinate** is running, from Turn On to Turn Off or quit.
_Avoid_: run, instance

**Agent**:
Any external process or harness whose uninterrupted execution the user cares about; Sleepless does not identify or track agents.
_Avoid_: job, task, bot
