import XCTest
@testable import SleeplessCore

final class AssertionParserTests: XCTestCase {
    func testParsesCaffeinateAssertion() {
        let raw: [Int: [[String: Any]]] = [
            200: [[
                "AssertType": "PreventUserIdleSystemSleep",
                "AssertName": "caffeinate command-line tool",
                "Process Name": "caffeinate"
            ]]
        ]
        XCTAssertEqual(
            AssertionParser.parse(raw, pathProvider: { _ in "/usr/bin/caffeinate" }),
            [AssertionRecord(
                pid: 200,
                type: "PreventUserIdleSystemSleep",
                assertName: "caffeinate command-line tool",
                processName: "caffeinate",
                path: "/usr/bin/caffeinate"
            )]
        )
    }

    func testUsesAssertionTrueType() {
        let raw: [Int: [[String: Any]]] = [7: [["AssertionTrueType": "PreventSystemSleep"]]]
        let records = AssertionParser.parse(raw, pathProvider: { _ in nil })
        XCTAssertEqual(records, [AssertionRecord(pid: 7, type: "PreventSystemSleep")])
    }

    func testPrefersAssertionTrueTypeWhenBothPresent() {
        let raw: [Int: [[String: Any]]] = [
            9: [["AssertType": "InternalPreventSleep", "AssertionTrueType": "PreventSystemSleep"]]
        ]
        let records = AssertionParser.parse(raw, pathProvider: { _ in nil })
        XCTAssertEqual(records.first?.type, "PreventSystemSleep")
    }

    func testMissingKeysProduceNils() {
        let raw: [Int: [[String: Any]]] = [8: [["AssertType": "PreventSystemSleep"]]]
        let records = AssertionParser.parse(raw, pathProvider: { _ in nil })
        XCTAssertEqual(records, [AssertionRecord(pid: 8, type: "PreventSystemSleep", assertName: nil, processName: nil, path: nil)])
    }

    func testPathProviderReceivesPID() {
        var seen: [pid_t] = []
        _ = AssertionParser.parse([42: [["AssertType": "PreventUserIdleSystemSleep"]]], pathProvider: { pid in
            seen.append(pid)
            return nil
        })
        XCTAssertEqual(seen, [42])
    }
}
