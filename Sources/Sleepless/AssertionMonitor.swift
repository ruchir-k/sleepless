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
