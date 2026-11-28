# Sleepless Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a native macOS menu bar app that shows whether caffeinate is preventing system sleep and controls its own caffeinate session.

**Architecture:** A SwiftPM package with a pure `SleeplessCore` library (state reducer, assertion parser, command and preferences) and an AppKit executable (status item, IOKit monitor, process controller). Core logic is TDD-tested with XCTest; UI, IOKit, and login-item behavior get manual integration checks.

**Tech Stack:** Swift 6, AppKit, IOKit `pwr_mgt`, ServiceManagement `SMAppService`, SwiftPM, XCTest, ad-hoc code signing.

**Spec:** `docs/superpowers/specs/2026-11-28-sleepless-design.md`

## Global Constraints

- macOS 13+; target machine is macOS 27.0.1.
- SwiftPM only; no full Xcode.
- Ad-hoc code signing is mandatory; no notarization.
- Non-sandboxed.
- Menu-bar-only (`LSUIElement=1`); no Dock icon.
- Bundle id `com.ruchirkumbhare.sleepless`; app name `Sleepless`.
- Own caffeinate is `/usr/bin/caffeinate` with `-i`/`-s` and `-w <parent pid>`.
- Never signal a caffeinate process the app did not start.
- No network, no telemetry.
- UI copy: "Protected", "Awake, but not by caffeinate", "At risk".

## Review Focus

1. **False green**: a process named `caffeinate` that is not `/usr/bin/caffeinate`, or an assertion whose `AssertionTrueType` differs from `AssertType`. Expected: only a real caffeinate system-sleep assertion yields **Protected**.
2. **Killing someone else's caffeinate**: Turn Off while an external caffeinate is the holder. Expected: the external process survives; Turn Off only affects the app's child.
3. **Orphan after a crash**: `kill -9` the app while its caffeinate runs. Expected: caffeinate exits within ~1 s because of `-w`.
4. **Both flags off**: unchecking `-i` and `-s` then pressing Turn On. Expected: no caffeinate is spawned (a bare `-w` would still hold a default assertion).
5. **Login-item drift**: move or rebuild the app after enabling launch at login. Expected: the menu reflects the real `SMAppService` status and re-registration is possible.

---

### Task 1: Package scaffold and protection state reducer

**Files:**
- Create: `Package.swift`
- Create: `Sources/SleeplessCore/ProtectionState.swift`
- Create: `Sources/Sleepless/main.swift`
- Create: `Tests/SleeplessCoreTests/ProtectionStateTests.swift`

**Interfaces:**
- Produces: `AssertionRecord`, `Holder`, `ProtectionState`, `evaluateProtection(assertions:ownPIDs:)`.

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import SleeplessCore

final class ProtectionStateTests: XCTestCase {
    func testNoAssertionsIsAtRisk() {
        XCTAssertEqual(evaluateProtection(assertions: [], ownPIDs: []), .atRisk)
    }

    func testNonCaffeinateSystemSleepIsIncidentallyAwake() {
        let a = AssertionRecord(pid: 100, type: "PreventUserIdleSystemSleep", processName: "coreaudiod", path: "/usr/sbin/coreaudiod")
        XCTAssertEqual(
            evaluateProtection(assertions: [a], ownPIDs: []),
            .incidentallyAwake(holders: [Holder(pid: 100, name: "coreaudiod", isOwn: false)])
        )
    }

    func testCaffeinateSystemSleepIsProtected() {
        let a = AssertionRecord(pid: 200, type: "PreventSystemSleep", processName: "caffeinate", path: "/usr/bin/caffeinate")
        XCTAssertEqual(
            evaluateProtection(assertions: [a], ownPIDs: []),
            .protected(holders: [Holder(pid: 200, name: "caffeinate", isOwn: false)])
        )
    }

    func testDisplaySleepDoesNotProtect() {
        let display = AssertionRecord(pid: 200, type: "PreventUserIdleDisplaySleep", processName: "caffeinate", path: "/usr/bin/caffeinate")
        let system = AssertionRecord(pid: 300, type: "PreventUserIdleSystemSleep", processName: "powerd", path: "/usr/libexec/powerd")
        XCTAssertEqual(
            evaluateProtection(assertions: [display, system], ownPIDs: []),
            .incidentallyAwake(holders: [Holder(pid: 300, name: "powerd", isOwn: false)])
        )
    }

    func testCaffeinateNameWithDifferentPathIsNotCaffeinate() {
        let fake = AssertionRecord(pid: 500, type: "PreventUserIdleSystemSleep", processName: "caffeinate", path: "/tmp/caffeinate")
        XCTAssertEqual(
            evaluateProtection(assertions: [fake], ownPIDs: []),
            .incidentallyAwake(holders: [Holder(pid: 500, name: "caffeinate", isOwn: false)])
        )
    }

    func testOwnCaffeinateIsMarkedOwn() {
        let a = AssertionRecord(pid: 400, type: "PreventUserIdleSystemSleep", processName: "caffeinate", path: "/usr/bin/caffeinate")
        XCTAssertEqual(
            evaluateProtection(assertions: [a], ownPIDs: [400]),
            .protected(holders: [Holder(pid: 400, name: "caffeinate", isOwn: true)])
        )
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test`
Expected: compile failure — `SleeplessCore` / `evaluateProtection` not found.

- [ ] **Step 3: Implement the core types and reducer**

In `Sources/SleeplessCore/ProtectionState.swift`:

```swift
import Foundation

public struct AssertionRecord: Equatable, Sendable {
    public let pid: pid_t
    public let type: String
    public let assertName: String?
    public let processName: String?
    public let path: String?

    public init(pid: pid_t, type: String, assertName: String? = nil, processName: String? = nil, path: String? = nil) {
        self.pid = pid
        self.type = type
        self.assertName = assertName
        self.processName = processName
        self.path = path
    }

    public var isSystemSleep: Bool { type == "PreventUserIdleSystemSleep" || type == "PreventSystemSleep" }

    // Path wins when present; the process name is only a fallback.
    public var isCaffeinate: Bool {
        if let path { return path == "/usr/bin/caffeinate" }
        return processName == "caffeinate"
    }
}

public struct Holder: Equatable, Sendable {
    public let pid: pid_t
    public let name: String
    public let isOwn: Bool
    public init(pid: pid_t, name: String, isOwn: Bool) {
        self.pid = pid
        self.name = name
        self.isOwn = isOwn
    }
}

public enum ProtectionState: Equatable, Sendable {
    case protected(holders: [Holder])
    case incidentallyAwake(holders: [Holder])
    case atRisk
}

public func evaluateProtection(assertions: [AssertionRecord], ownPIDs: Set<pid_t>) -> ProtectionState {
    let system = assertions.filter(\.isSystemSleep)
    let caffeinate = system.filter(\.isCaffeinate)
    if !caffeinate.isEmpty { return .protected(holders: makeHolders(caffeinate, ownPIDs: ownPIDs)) }
    if !system.isEmpty { return .incidentallyAwake(holders: makeHolders(system, ownPIDs: ownPIDs)) }
    return .atRisk
}

private func makeHolders(_ assertions: [AssertionRecord], ownPIDs: Set<pid_t>) -> [Holder] {
    var seen = Set<pid_t>()
    var holders: [Holder] = []
    for a in assertions where seen.insert(a.pid).inserted {
        holders.append(Holder(pid: a.pid, name: a.processName ?? a.assertName ?? "pid \(a.pid)", isOwn: ownPIDs.contains(a.pid)))
    }
    return holders.sorted { ($0.name, $0.pid) < ($1.name, $1.pid) }
}
```

In `Package.swift`:

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Sleepless",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "SleeplessCore", path: "Sources/SleeplessCore"),
        .executableTarget(
            name: "Sleepless",
            dependencies: ["SleeplessCore"],
            path: "Sources/Sleepless",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(name: "SleeplessCoreTests", dependencies: ["SleeplessCore"], path: "Tests/SleeplessCoreTests")
    ]
)
```

In `Sources/Sleepless/main.swift`:

```swift
import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.run()
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `swift test`
Expected: PASS (6 tests).

- [ ] **Step 5: Build the executable**

Run: `swift build`
Expected: builds `Sleepless`; CLT-only may print two harmless `ld` search-path warnings.

- [ ] **Step 6: Commit**

```bash
git add Package.swift Sources Tests
git commit -m "feat: add package scaffold and protection state reducer"
```

---

### Task 2: Assertion parser

**Files:**
- Create: `Sources/SleeplessCore/AssertionParser.swift`
- Create: `Tests/SleeplessCoreTests/AssertionParserTests.swift`

**Interfaces:**
- Consumes: `AssertionRecord`.
- Produces: `AssertionParser.parse(_ raw: [Int: [[String: Any]]], pathProvider: (pid_t) -> String?) -> [AssertionRecord]`.

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import SleeplessCore

final class AssertionParserTests: XCTestCase {
    func testParsesCaffeinateAssertion() {
        let raw: [Int: [[String: Any]]] = [
            200: [[
                "AssertType": "PreventUserIdleSystemSleep",
                "AssertName": "caffeinate command-line tool",
                "Process Name": "caffeinate"
            ]]
        ]
        XCTAssertEqual(
            AssertionParser.parse(raw, pathProvider: { _ in "/usr/bin/caffeinate" }),
            [AssertionRecord(
                pid: 200,
                type: "PreventUserIdleSystemSleep",
                assertName: "caffeinate command-line tool",
                processName: "caffeinate",
                path: "/usr/bin/caffeinate"
            )]
        )
    }

    func testUsesAssertionTrueType() {
        let raw: [Int: [[String: Any]]] = [7: [["AssertionTrueType": "PreventSystemSleep"]]]
        let records = AssertionParser.parse(raw, pathProvider: { _ in nil })
        XCTAssertEqual(records, [AssertionRecord(pid: 7, type: "PreventSystemSleep")])
    }

    func testPrefersAssertionTrueTypeWhenBothPresent() {
        let raw: [Int: [[String: Any]]] = [
            9: [["AssertType": "InternalPreventSleep", "AssertionTrueType": "PreventSystemSleep"]]
        ]
        let records = AssertionParser.parse(raw, pathProvider: { _ in nil })
        XCTAssertEqual(records.first?.type, "PreventSystemSleep")
    }

    func testMissingKeysProduceNils() {
        let raw: [Int: [[String: Any]]] = [8: [["AssertType": "PreventSystemSleep"]]]
        let records = AssertionParser.parse(raw, pathProvider: { _ in nil })
        XCTAssertEqual(records, [AssertionRecord(pid: 8, type: "PreventSystemSleep", assertName: nil, processName: nil, path: nil)])
    }

    func testPathProviderReceivesPID() {
        var seen: [pid_t] = []
        _ = AssertionParser.parse([42: [["AssertType": "PreventUserIdleSystemSleep"]]], pathProvider: { pid in
            seen.append(pid)
            return nil
        })
        XCTAssertEqual(seen, [42])
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test`
Expected: compile failure — `AssertionParser` not found.

- [ ] **Step 3: Implement `AssertionParser.parse`**

```swift
import Foundation

public enum AssertionParser {
    public static func parse(_ raw: [Int: [[String: Any]]], pathProvider: (pid_t) -> String?) -> [AssertionRecord] {
        raw.flatMap { pid, entries in
            entries.compactMap { entry in
                guard let type = (entry["AssertionTrueType"] as? String) ?? (entry["AssertType"] as? String) else {
                    return nil
                }
                let pid = pid_t(pid)
                return AssertionRecord(
                    pid: pid,
                    type: type,
                    assertName: entry["AssertName"] as? String,
                    processName: entry["Process Name"] as? String,
                    path: pathProvider(pid)
                )
            }
        }
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `swift test`
Expected: PASS (5 new tests; 11 total).

- [ ] **Step 5: Commit**

```bash
git add Sources/SleeplessCore/AssertionParser.swift Tests/SleeplessCoreTests/AssertionParserTests.swift
git commit -m "feat: parse IOKit sleep assertions"
```

---

### Task 3: Caffeinate command and preferences

**Files:**
- Create: `Sources/SleeplessCore/CaffeinateCommand.swift`
- Create: `Sources/SleeplessCore/Preferences.swift`
- Create: `Tests/SleeplessCoreTests/CaffeinateCommandTests.swift`
- Create: `Tests/SleeplessCoreTests/PreferencesTests.swift`

**Interfaces:**
- Produces: `CaffeinateOptions`, `CaffeinateCommand.make(options:parentPID:) -> CaffeinateCommand?`, `Preferences.init(defaults:)`, `Preferences.options`.

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import SleeplessCore

final class CaffeinateCommandTests: XCTestCase {
    func testBothFlags() {
        let command = CaffeinateCommand.make(
            options: CaffeinateOptions(preventIdleSleep: true, preventSystemSleep: true),
            parentPID: 123
        )
        XCTAssertEqual(command?.executableURL.path, "/usr/bin/caffeinate")
        XCTAssertEqual(command?.arguments, ["-i", "-s", "-w", "123"])
    }

    func testOnlyIdle() {
        let command = CaffeinateCommand.make(
            options: CaffeinateOptions(preventIdleSleep: true, preventSystemSleep: false),
            parentPID: 123
        )
        XCTAssertEqual(command?.arguments, ["-i", "-w", "123"])
    }

    func testOnlySystem() {
        let command = CaffeinateCommand.make(
            options: CaffeinateOptions(preventIdleSleep: false, preventSystemSleep: true),
            parentPID: 123
        )
        XCTAssertEqual(command?.arguments, ["-s", "-w", "123"])
    }

    func testNoFlagsReturnsNil() {
        let command = CaffeinateCommand.make(
            options: CaffeinateOptions(preventIdleSleep: false, preventSystemSleep: false),
            parentPID: 123
        )
        XCTAssertNil(command)
    }
}
```

```swift
import XCTest
@testable import SleeplessCore

final class PreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        suiteName = "SleeplessTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testDefaultsAreBothOn() {
        let prefs = Preferences(defaults: defaults)
        XCTAssertEqual(prefs.options, CaffeinateOptions(preventIdleSleep: true, preventSystemSleep: true))
    }

    func testPersistsChanges() {
        let prefs = Preferences(defaults: defaults)
        prefs.options = CaffeinateOptions(preventIdleSleep: false, preventSystemSleep: true)
        XCTAssertEqual(prefs.options, CaffeinateOptions(preventIdleSleep: false, preventSystemSleep: true))
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test`
Expected: compile failure — `CaffeinateOptions` / `CaffeinateCommand` / `Preferences` not found.

- [ ] **Step 3: Implement the command and preferences**

```swift
import Foundation

public struct CaffeinateOptions: Equatable, Sendable {
    public var preventIdleSleep: Bool
    public var preventSystemSleep: Bool

    public init(preventIdleSleep: Bool = true, preventSystemSleep: Bool = true) {
        self.preventIdleSleep = preventIdleSleep
        self.preventSystemSleep = preventSystemSleep
    }

    public var hasAnyFlag: Bool { preventIdleSleep || preventSystemSleep }
}

public struct CaffeinateCommand: Equatable, Sendable {
    public let executableURL: URL
    public let arguments: [String]

    public init(executableURL: URL, arguments: [String]) {
        self.executableURL = executableURL
        self.arguments = arguments
    }

    public static func make(options: CaffeinateOptions, parentPID: pid_t) -> CaffeinateCommand? {
        guard options.hasAnyFlag else { return nil }
        var arguments: [String] = []
        if options.preventIdleSleep { arguments.append("-i") }
        if options.preventSystemSleep { arguments.append("-s") }
        arguments += ["-w", String(parentPID)]
        return CaffeinateCommand(executableURL: URL(fileURLWithPath: "/usr/bin/caffeinate"), arguments: arguments)
    }
}
```

```swift
import Foundation

public final class Preferences {
    public enum Key {
        public static let preventIdleSleep = "preventIdleSleep"
        public static let preventSystemSleep = "preventSystemSleep"
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.preventIdleSleep: true,
            Key.preventSystemSleep: true
        ])
    }

    public var options: CaffeinateOptions {
        get {
            CaffeinateOptions(
                preventIdleSleep: defaults.bool(forKey: Key.preventIdleSleep),
                preventSystemSleep: defaults.bool(forKey: Key.preventSystemSleep)
            )
        }
        set {
            defaults.set(newValue.preventIdleSleep, forKey: Key.preventIdleSleep)
            defaults.set(newValue.preventSystemSleep, forKey: Key.preventSystemSleep)
        }
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `swift test`
Expected: PASS (6 new tests; 17 total).

- [ ] **Step 5: Commit**

```bash
git add Sources/SleeplessCore/CaffeinateCommand.swift Sources/SleeplessCore/Preferences.swift Tests/SleeplessCoreTests
git commit -m "feat: add caffeinate command and preferences"
```

---

### Task 4: IOKit assertion monitor and dump mode

**Files:**
- Create: `Sources/Sleepless/AssertionMonitor.swift`
- Modify: `Sources/Sleepless/main.swift`

**Interfaces:**
- Consumes: `AssertionParser`, `AssertionRecord`.
- Produces: `AssertionMonitor.read() -> [AssertionRecord]?`.

- [ ] **Step 1: Implement `AssertionMonitor.read()`**

```swift
import Darwin
import Foundation
import IOKit.pwr_mgt
import SleeplessCore

struct AssertionMonitor {
    func read() -> [AssertionRecord]? {
        var raw: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&raw) == kIOReturnSuccess,
              let dictionary = raw?.takeRetainedValue(),
              let byPID = dictionary as? [Int: [[String: Any]]] else {
            return nil
        }
        return AssertionParser.parse(byPID, pathProvider: Self.path(for:))
    }

    private static func path(for pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return nil }
        return String(cString: buffer)
    }
}
```

- [ ] **Step 2: Add `--dump-assertions` to `main.swift`**

Place this before `NSApplication.shared`:

```swift
if CommandLine.arguments.contains("--dump-assertions") {
    for record in AssertionMonitor().read() ?? [] {
        print("\(record.pid)\t\(record.type)\t\(record.processName ?? "-")\t\(record.path ?? "-")")
    }
    exit(0)
}
```

- [ ] **Step 3: Build**

Run: `swift build`
Expected: builds.

- [ ] **Step 4: Integration check against a real caffeinate**

```bash
/usr/bin/caffeinate -i -t 10 &
.build/debug/Sleepless --dump-assertions | grep -i caffeinate
```

Expected: a line containing `caffeinate` and `PreventUserIdleSystemSleep`. Clean up with `pkill -f 'caffeinate -i -t 10'` if it is still running.

- [ ] **Step 5: Commit**

```bash
git add Sources/Sleepless/AssertionMonitor.swift Sources/Sleepless/main.swift
git commit -m "feat: read sleep assertions from IOKit"
```

---

### Task 5: Status item shell, icon, and bundle

**Files:**
- Create: `Sources/Sleepless/StatusIconRenderer.swift`
- Create: `Sources/Sleepless/StatusItemController.swift`
- Create: `Sources/Sleepless/AppDelegate.swift`
- Modify: `Sources/Sleepless/main.swift`
- Create: `Info.plist`
- Create: `scripts/bundle.sh`
- Create: `Makefile`

**Interfaces:**
- Consumes: `ProtectionState`.
- Produces: `StatusItemController.init()`, `StatusItemController.hasActiveSession`, `StatusItemController.stopCaffeinate()`, `StatusIconRenderer.dotColor(for:)`, `StatusIconRenderer.image(for:)`, `AppDelegate`.

- [ ] **Step 1: Implement `StatusIconRenderer`**

`dotColor(for:)` returns `.systemGreen` for `.protected`, `.systemOrange` for `.incidentallyAwake`, and `.systemGray` for `.atRisk`. `image(for:)` returns an 18×18 `NSImage` with a template coffee cup and a 6×6 dot in the lower-right; rebuild it when `NSApp.effectiveAppearance` changes so the cup stays legible in light and dark menu bars.

- [ ] **Step 2: Implement `StatusItemController` shell**

Create the `NSStatusItem`, set the `.atRisk` icon, and build the compact menu with these items: a disabled `Sleepless` header, a disabled status line, `Turn On`, `Prevent idle sleep` (`-i`), `Prevent system sleep on AC` (`-s`), `Launch at Login`, `Quit`. Set the button's `toolTip` and accessibility label from the state. Actions are placeholders until Tasks 7 and 8. Add a 2-second timer that calls `refresh()`.

- [ ] **Step 3: Implement `AppDelegate` and update `main.swift`**

```swift
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItemController = StatusItemController()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        .terminateNow
    }

    func applicationWillTerminate(_ notification: Notification) {
        statusItemController?.stopCaffeinate()
    }
}
```

In `main.swift`, after the dump-mode branch:

```swift
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
```

- [ ] **Step 4: Create `Info.plist` and bundle script**

`Info.plist` keys: `CFBundleIdentifier=com.ruchirkumbhare.sleepless`, `CFBundleExecutable=Sleepless`, `CFBundlePackageType=APPL`, `CFBundleName=Sleepless`, `CFBundleShortVersionString=1.0`, `CFBundleVersion=1`, `LSMinimumSystemVersion=13.0`, `LSUIElement=true`, `NSHighResolutionCapable=true`.

`scripts/bundle.sh` builds `.build/release/Sleepless`, assembles `Sleepless.app/Contents/{MacOS,Resources}`, copies the binary and plist, and runs `codesign --force --sign - Sleepless.app`.

`Makefile` targets: `build` (`swift build`), `test` (`swift test`), `bundle` (`swift build -c release && scripts/bundle.sh`), `run` (`make bundle && open Sleepless.app`).

- [ ] **Step 5: Build, launch, and check manually**

Run: `make bundle && open Sleepless.app`
Expected: a cup with a grey dot in the menu bar; clicking it shows `Sleepless`, `○ At risk — the Mac can sleep`, `Turn On`, both checkboxes, `Launch at Login`, `Quit`.

- [ ] **Step 6: Commit**

```bash
git add Sources/Sleepless/StatusIconRenderer.swift Sources/Sleepless/StatusItemController.swift Sources/Sleepless/AppDelegate.swift Sources/Sleepless/main.swift Info.plist scripts/bundle.sh Makefile
git commit -m "feat: add menu bar status item and app bundle"
```

---

### Task 6: Wire live assertion state

**Files:**
- Modify: `Sources/Sleepless/StatusItemController.swift`

**Interfaces:**
- Consumes: `AssertionMonitor.read()`, `evaluateProtection`, `ProtectionState`.

- [ ] **Step 1: Read and render the live state**

In `refresh()`, call `AssertionMonitor().read()`, evaluate with the current own PIDs (empty until Task 7), and update the icon and status line:

- `.protected`: `● Protected · <holder> · <duration>`
- `.incidentallyAwake`: `◐ Awake, but not by caffeinate` plus a second line naming the holders
- `.atRisk`: `○ At risk — the Mac can sleep`

For now, render duration as `—`; Task 7 adds the real duration. A failed IOKit read renders `.atRisk` rather than a false green. Use `os_log` (or `Logger`) for assertion-read failures and state transitions.

- [ ] **Step 2: Build and run**

Run: `make run`
Expected: the app launches with the current real state.

- [ ] **Step 3: Manual checks**

```bash
/usr/bin/caffeinate -i -t 30 &
```

Expected: the icon turns green and the status line names `caffeinate`. Kill it with `pkill -f 'caffeinate -i -t 30'`; the icon turns amber (if other holders remain) or grey. Repeat with `caffeinate -d -t 10`; the icon must not turn green.

- [ ] **Step 4: Commit**

```bash
git add Sources/Sleepless/StatusItemController.swift
git commit -m "feat: render live sleep protection state"
```

---

### Task 7: Caffeinate control and quit safety

**Files:**
- Create: `Sources/Sleepless/CaffeinateController.swift`
- Modify: `Sources/Sleepless/StatusItemController.swift`
- Modify: `Sources/Sleepless/AppDelegate.swift`

**Interfaces:**
- Consumes: `CaffeinateOptions`, `CaffeinateCommand`, `Preferences`.
- Produces: `CaffeinateController.start(options:)`, `CaffeinateController.stop()`, `CaffeinateController.isRunning`, `CaffeinateController.ownPID`, `CaffeinateController.startedAt`.

- [ ] **Step 1: Implement `CaffeinateController`**

Wrap `Process`: `start(options:)` builds `CaffeinateCommand.make(options:parentPID: getpid())`, runs it, and records `ownPID`/`startedAt`. `stop()` sends `terminate()` and schedules `SIGKILL` after 2 seconds if still running. Clear state in the termination handler. Log child spawn and exit with `os_log`.

- [ ] **Step 2: Wire the controls**

- `Turn On` starts caffeinate with `preferences.options`; `Turn Off` stops it.
- The `-i` and `-s` menu items toggle `preferences.options`; if a session is running, restart the child with the new flags.
- Disable `Turn On` when `!preferences.options.hasAnyFlag`.
- Pass `Set([caffeinate.ownPID].compactMap { $0 })` as `ownPIDs` to `evaluateProtection`; render an own holder as `caffeinate (this app)`.
- Use `startedAt` for the duration.
- If `start` throws (missing binary, spawn failure), show an `NSAlert` with the error and leave the state unchanged.

- [ ] **Step 3: Wire quit safety**

In `AppDelegate.applicationShouldTerminate`, when `statusItemController?.hasActiveSession == true`, show an `NSAlert` with "Quit and Stop Caffeinate" and "Cancel"; return `.terminateNow` or `.terminateCancel`. `applicationWillTerminate` keeps calling `stopCaffeinate()`.

- [ ] **Step 4: Build and run**

Run: `make run`

- [ ] **Step 5: Manual checks**

- Turn On → green, holder `caffeinate (this app)`.
- Turn Off → child exits; state updates.
- Start `caffeinate -i -t 60` in a terminal → green; press Turn Off → the external caffeinate survives.
- Uncheck both flags → Turn On is disabled.
- Quit while active → confirmation; confirm stops the child.
- `kill -9` the app while active → caffeinate exits within ~1 s (the `-w` safety net).

- [ ] **Step 6: Commit**

```bash
git add Sources/Sleepless/CaffeinateController.swift Sources/Sleepless/StatusItemController.swift Sources/Sleepless/AppDelegate.swift
git commit -m "feat: control caffeinate and protect against orphans"
```

---

### Task 8: Launch at login

**Files:**
- Create: `Sources/Sleepless/LaunchAtLoginController.swift`
- Modify: `Sources/Sleepless/StatusItemController.swift`

**Interfaces:**
- Produces: `LaunchAtLoginController.isEnabled`, `LaunchAtLoginController.needsApproval`, `LaunchAtLoginController.setEnabled(_:)`, `LaunchAtLoginController.openLoginItemsSettings()`.

- [ ] **Step 1: Implement the `SMAppService` wrapper**

```swift
import ServiceManagement

final class LaunchAtLoginController {
    var isEnabled: Bool { SMAppService.mainApp.status == .enabled }
    var needsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    func setEnabled(_ enabled: Bool) throws {
        if enabled { try SMAppService.mainApp.register() }
        else { try SMAppService.mainApp.unregister() }
    }

    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
```

- [ ] **Step 2: Wire the menu item**

The `Launch at Login` item reflects `isEnabled`; toggling calls `setEnabled`. When `needsApproval`, open Login Items settings instead of silently failing. Treat `.notFound` before the first registration as "off", not an error.

- [ ] **Step 3: Build, install, and check manually**

Run: `make bundle && mkdir -p ~/Applications && cp -R Sleepless.app ~/Applications/ && open ~/Applications/Sleepless.app`
Expected: toggling on adds Sleepless to System Settings → General → Login Items & Extensions; toggling off removes it. Move or rebuild the app and confirm the menu reflects the real status.

- [ ] **Step 4: Commit**

```bash
git add Sources/Sleepless/LaunchAtLoginController.swift Sources/Sleepless/StatusItemController.swift
git commit -m "feat: add launch at login"
```

---

### Task 9: Bundle, install, and full smoke test

**Files:**
- Modify: `Makefile`
- Create: `README.md`

- [ ] **Step 1: Add `make install` and write the README**

`make install` copies `Sleepless.app` to `~/Applications`. The README documents `make build`, `make test`, `make bundle`, `make install`, and the manual checklist.

- [ ] **Step 2: Run the full verification**

```bash
swift test
make bundle
codesign -dv --verbose=4 Sleepless.app
make install
open ~/Applications/Sleepless.app
```

Expected: tests pass; `codesign` reports `flags=0x2(adhoc)`; the app launches from `~/Applications`.

- [ ] **Step 3: Walk the design's manual checklist**

- Terminal `caffeinate -i` → green.
- Kill it → amber or grey.
- Turn on from the app → green, holder `caffeinate (this app)`.
- Turn off from the app → child exits, state updates.
- External caffeinate → read-only; Turn Off does not kill it.
- Quit while active → confirmation; no orphan.
- `kill -9` the app while active → caffeinate exits within ~1 s.
- Launch at login toggles the real login item.

- [ ] **Step 4: Commit**

```bash
git add Makefile README.md
git commit -m "docs: add install target and usage notes"
```
