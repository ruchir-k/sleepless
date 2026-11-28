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
