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
