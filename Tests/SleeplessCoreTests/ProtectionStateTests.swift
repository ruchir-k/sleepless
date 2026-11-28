import XCTest
@testable import SleeplessCore

final class ProtectionStateTests: XCTestCase {
    func testNoAssertionsIsAtRisk() {
        XCTAssertEqual(evaluateProtection(assertions: [], ownPIDs: []), .atRisk)
    }

    func testNonCaffeinateSystemSleepIsIncidentallyAwake() {
        let a = AssertionRecord(pid: 100, type: "PreventUserIdleSystemSleep", processName: "coreaudiod", path: "/usr/sbin/coreaudiod")
        XCTAssertEqual(
            evaluateProtection(assertions: [a], ownPIDs: []),
            .incidentallyAwake(holders: [Holder(pid: 100, name: "coreaudiod", isOwn: false)])
        )
    }

    func testCaffeinateSystemSleepIsProtected() {
        let a = AssertionRecord(pid: 200, type: "PreventSystemSleep", processName: "caffeinate", path: "/usr/bin/caffeinate")
        XCTAssertEqual(
            evaluateProtection(assertions: [a], ownPIDs: []),
            .protected(holders: [Holder(pid: 200, name: "caffeinate", isOwn: false)])
        )
    }

    func testDisplaySleepDoesNotProtect() {
        let display = AssertionRecord(pid: 200, type: "PreventUserIdleDisplaySleep", processName: "caffeinate", path: "/usr/bin/caffeinate")
        let system = AssertionRecord(pid: 300, type: "PreventUserIdleSystemSleep", processName: "powerd", path: "/usr/libexec/powerd")
        XCTAssertEqual(
            evaluateProtection(assertions: [display, system], ownPIDs: []),
            .incidentallyAwake(holders: [Holder(pid: 300, name: "powerd", isOwn: false)])
        )
    }

    func testCaffeinateNameWithDifferentPathIsNotCaffeinate() {
        let fake = AssertionRecord(pid: 500, type: "PreventUserIdleSystemSleep", processName: "caffeinate", path: "/tmp/caffeinate")
        XCTAssertEqual(
            evaluateProtection(assertions: [fake], ownPIDs: []),
            .incidentallyAwake(holders: [Holder(pid: 500, name: "caffeinate", isOwn: false)])
        )
    }

    func testOwnCaffeinateIsMarkedOwn() {
        let a = AssertionRecord(pid: 400, type: "PreventUserIdleSystemSleep", processName: "caffeinate", path: "/usr/bin/caffeinate")
        XCTAssertEqual(
            evaluateProtection(assertions: [a], ownPIDs: [400]),
            .protected(holders: [Holder(pid: 400, name: "caffeinate", isOwn: true)])
        )
    }
}
