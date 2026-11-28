import AppKit
import OSLog
import SleeplessCore

final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let preferences = Preferences()
    private let caffeinate = CaffeinateController()
    private let launchAtLogin = LaunchAtLoginController()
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
        refresh()
        timer = Timer.scheduledTimer(timeInterval: 2, target: self, selector: #selector(refresh), userInfo: nil, repeats: true)
    }

    var hasActiveSession: Bool { caffeinate.isRunning }

    func stopCaffeinate() {
        do {
            try caffeinate.stop()
        } catch {
            logger.error("Failed to stop caffeinate: \(error.localizedDescription, privacy: .public)")
        }
    }

    @objc func refresh() {
        let ownPIDs = Set([caffeinate.ownPID].compactMap { $0 })
        guard let assertions = AssertionMonitor().read() else {
            logger.warning("Could not read sleep assertions; rendering at risk")
            render(.atRisk)
            updateControls()
            return
        }
        render(
            evaluateProtection(assertions: assertions, ownPIDs: ownPIDs),
            duration: durationString(from: caffeinate.startedAt)
        )
        updateControls()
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
        updateControls()
    }

    private func updateControls() {
        let options = preferences.options
        turnOnItem.title = hasActiveSession ? "Turn Off" : "Turn On"
        turnOnItem.isEnabled = hasActiveSession || options.hasAnyFlag
        idleSleepItem.state = options.preventIdleSleep ? .on : .off
        systemSleepItem.state = options.preventSystemSleep ? .on : .off
        launchAtLoginItem.state = launchAtLogin.isEnabled ? .on : .off
    }

    private func render(_ newState: ProtectionState, duration: String = "—") {
        if state != newState {
            logger.info("State changed to \(String(describing: newState), privacy: .public)")
            state = newState
        }
        statusItem.button?.image = StatusIconRenderer.image(for: newState)

        switch newState {
        case .protected(let holders):
            let holder = holders.first(where: \.isOwn) ?? holders.first
            statusLineItem.title = "● Protected · \(displayName(for: holder)) · \(duration)"
            holdersItem.isHidden = true
        case .incidentallyAwake(let holders):
            statusLineItem.title = "◐ Awake, but not by caffeinate"
            holdersItem.title = holders.map(displayName(for:)).joined(separator: ", ")
            holdersItem.isHidden = holders.isEmpty
        case .atRisk:
            statusLineItem.title = "○ At risk — the Mac can sleep"
            holdersItem.isHidden = true
        }

        let label = tooltip(for: newState)
        statusItem.button?.toolTip = label
        statusItem.button?.setAccessibilityLabel(label)
    }

    private func displayName(for holder: Holder?) -> String {
        guard let holder else { return "caffeinate" }
        return holder.isOwn ? "caffeinate (this app)" : holder.name
    }

    private func durationString(from date: Date?) -> String {
        guard let date else { return "—" }
        let seconds = max(0, Int(Date().timeIntervalSince(date)))
        if seconds >= 3600 {
            return String(format: "%d:%02d:%02d", seconds / 3600, (seconds / 60) % 60, seconds % 60)
        }
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    private func tooltip(for state: ProtectionState) -> String {
        switch state {
        case .protected: return "Sleepless — protected by caffeinate"
        case .incidentallyAwake: return "Sleepless — awake, but not by caffeinate"
        case .atRisk: return "Sleepless — at risk"
        }
    }

    private func showAlert(messageText: String, informativeText: String) {
        let alert = NSAlert()
        alert.messageText = messageText
        alert.informativeText = informativeText
        alert.alertStyle = .warning
        alert.runModal()
    }

    private func showError(_ error: Error) {
        showAlert(
            messageText: "Sleepless could not start caffeinate",
            informativeText: error.localizedDescription
        )
    }

    @objc private func toggleCaffeinate(_ sender: NSMenuItem) {
        if hasActiveSession {
            stopCaffeinate()
        } else {
            do {
                try caffeinate.start(options: preferences.options)
            } catch {
                showError(error)
            }
        }
        updateControls()
        refresh()
    }

    private func restartCaffeinateIfNeeded() {
        guard hasActiveSession else { return }
        do {
            try caffeinate.start(options: preferences.options)
        } catch {
            showError(error)
        }
    }

    @objc private func toggleIdleSleep(_ sender: NSMenuItem) {
        toggleOption(\.preventIdleSleep)
    }

    @objc private func toggleSystemSleep(_ sender: NSMenuItem) {
        toggleOption(\.preventSystemSleep)
    }

    private func toggleOption(_ keyPath: WritableKeyPath<CaffeinateOptions, Bool>) {
        var options = preferences.options
        options[keyPath: keyPath].toggle()
        preferences.options = options
        restartCaffeinateIfNeeded()
        updateControls()
        refresh()
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        if launchAtLogin.needsApproval {
            launchAtLogin.openLoginItemsSettings()
            return
        }
        do {
            try launchAtLogin.setEnabled(!launchAtLogin.isEnabled)
        } catch {
            showAlert(
                messageText: "Sleepless could not change Login Items",
                informativeText: error.localizedDescription
            )
        }
        updateControls()
    }

    @objc private func quit(_ sender: NSMenuItem) {
        NSApp.terminate(nil)
    }
}
