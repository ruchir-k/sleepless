import AppKit
import OSLog
import SleeplessCore

final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let preferences = Preferences()
    private let logger = Logger(subsystem: "com.ruchirkumbhare.sleepless", category: "status")
    private var timer: Timer?
    private var state: ProtectionState = .atRisk

    private var statusLineItem: NSMenuItem!
    private var holdersItem: NSMenuItem!
    private var turnOnItem: NSMenuItem!
    private var idleSleepItem: NSMenuItem!
    private var systemSleepItem: NSMenuItem!
    private var launchAtLoginItem: NSMenuItem!

    override init() {
        super.init()
        buildMenu()
        render(.atRisk)
        timer = Timer.scheduledTimer(timeInterval: 2, target: self, selector: #selector(refresh), userInfo: nil, repeats: true)
    }

    var hasActiveSession: Bool { false }

    func stopCaffeinate() {
        // Wired in Task 7.
    }

    @objc func refresh() {
        guard let assertions = AssertionMonitor().read() else {
            logger.warning("Could not read sleep assertions; rendering at risk")
            render(.atRisk)
            return
        }
        render(evaluateProtection(assertions: assertions, ownPIDs: []))
    }

    private func buildMenu() {
        let menu = NSMenu()

        let header = NSMenuItem(title: "Sleepless", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        statusLineItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        statusLineItem.isEnabled = false
        menu.addItem(statusLineItem)

        holdersItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        holdersItem.isEnabled = false
        holdersItem.isHidden = true
        menu.addItem(holdersItem)
        menu.addItem(NSMenuItem.separator())

        turnOnItem = NSMenuItem(title: "Turn On", action: #selector(toggleCaffeinate(_:)), keyEquivalent: "")
        turnOnItem.target = self
        menu.addItem(turnOnItem)

        idleSleepItem = NSMenuItem(title: "Prevent idle sleep", action: #selector(toggleIdleSleep(_:)), keyEquivalent: "")
        idleSleepItem.target = self
        menu.addItem(idleSleepItem)

        systemSleepItem = NSMenuItem(title: "Prevent system sleep on AC", action: #selector(toggleSystemSleep(_:)), keyEquivalent: "")
        systemSleepItem.target = self
        menu.addItem(systemSleepItem)
        menu.addItem(NSMenuItem.separator())

        launchAtLoginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin(_:)), keyEquivalent: "")
        launchAtLoginItem.target = self
        menu.addItem(launchAtLoginItem)

        let quit = NSMenuItem(title: "Quit", action: #selector(quit(_:)), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    private func render(_ newState: ProtectionState, duration: String = "—") {
        if state != newState {
            logger.info("State changed to \(String(describing: newState), privacy: .public)")
            state = newState
        }
        statusItem.button?.image = StatusIconRenderer.image(for: newState)

        switch newState {
        case .protected(let holders):
            let holder = holders.first?.name ?? "caffeinate"
            statusLineItem.title = "● Protected · \(holder) · \(duration)"
            holdersItem.isHidden = true
        case .incidentallyAwake(let holders):
            statusLineItem.title = "◐ Awake, but not by caffeinate"
            holdersItem.title = holders.map(\.name).joined(separator: ", ")
            holdersItem.isHidden = holders.isEmpty
        case .atRisk:
            statusLineItem.title = "○ At risk — the Mac can sleep"
            holdersItem.isHidden = true
        }

        let label = tooltip(for: newState)
        statusItem.button?.toolTip = label
        statusItem.button?.setAccessibilityLabel(label)
    }

    private func tooltip(for state: ProtectionState) -> String {
        switch state {
        case .protected: return "Sleepless — protected by caffeinate"
        case .incidentallyAwake: return "Sleepless — awake, but not by caffeinate"
        case .atRisk: return "Sleepless — at risk"
        }
    }

    @objc private func toggleCaffeinate(_ sender: NSMenuItem) {
        // Wired in Task 7.
    }

    @objc private func toggleIdleSleep(_ sender: NSMenuItem) {
        // Wired in Task 7.
    }

    @objc private func toggleSystemSleep(_ sender: NSMenuItem) {
        // Wired in Task 7.
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        // Wired in Task 8.
    }

    @objc private func quit(_ sender: NSMenuItem) {
        NSApp.terminate(nil)
    }
}
