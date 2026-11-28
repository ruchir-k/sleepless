import Darwin
import Foundation
import OSLog
import SleeplessCore

final class CaffeinateController {
    private let logger = Logger(subsystem: "com.ruchirkumbhare.sleepless", category: "caffeinate")
    private var process: Process?
    private var killWorkItem: DispatchWorkItem?

    private(set) var ownPID: pid_t?
    private(set) var startedAt: Date?

    var isRunning: Bool { process?.isRunning == true }

    func start(options: CaffeinateOptions) throws {
        guard let command = CaffeinateCommand.make(options: options, parentPID: getpid()) else {
            try stop()
            return
        }
        try stop()

        let child = Process()
        child.executableURL = command.executableURL
        child.arguments = command.arguments
        child.terminationHandler = { [weak self, weak child] proc in
            guard let self, let child, self.process === child else {
                return
            }
            self.killWorkItem?.cancel()
            self.killWorkItem = nil
            self.process = nil
            self.ownPID = nil
            self.startedAt = nil
            self.logger.info("caffeinate exited (pid \(proc.processIdentifier), status \(proc.terminationStatus))")
        }
        try child.run()
        process = child
        ownPID = pid_t(child.processIdentifier)
        startedAt = Date()
        logger.info("started caffeinate pid \(child.processIdentifier) args \(command.arguments, privacy: .public)")
    }

    func stop() throws {
        guard let process else { return }
        killWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self, weak process] in
            guard let self, let process, self.process === process, process.isRunning else { return }
            kill(process.processIdentifier, SIGKILL)
            self.logger.warning("force-killed caffeinate pid \(process.processIdentifier) after graceful stop timeout")
        }
        killWorkItem = work
        process.terminate()
        DispatchQueue.global().asyncAfter(deadline: .now() + 2, execute: work)
    }
}
