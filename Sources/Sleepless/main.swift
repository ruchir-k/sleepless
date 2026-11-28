import AppKit
import Darwin

if CommandLine.arguments.contains("--dump-assertions") {
    for record in AssertionMonitor().read() ?? [] {
        print("\(record.pid)\t\(record.type)\t\(record.processName ?? "-")\t\(record.path ?? "-")")
    }
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
