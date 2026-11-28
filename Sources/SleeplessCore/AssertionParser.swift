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
