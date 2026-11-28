import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItemController = StatusItemController()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard statusItemController?.hasActiveSession == true else { return .terminateNow }

        let alert = NSAlert()
        alert.messageText = "Quit Sleepless?"
        alert.informativeText = "Quitting will stop the caffeinate session started by Sleepless."
        alert.addButton(withTitle: "Quit and Stop Caffeinate")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning
        return alert.runModal() == .alertFirstButtonReturn ? .terminateNow : .terminateCancel
    }

    func applicationWillTerminate(_ notification: Notification) {
        statusItemController?.stopCaffeinate()
    }
}
