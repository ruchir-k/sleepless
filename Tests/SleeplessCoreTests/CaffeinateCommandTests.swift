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
