import XCTest
@testable import SleeplessCore

final class PreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        suiteName = "SleeplessTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testDefaultsAreBothOn() {
        let prefs = Preferences(defaults: defaults)
        XCTAssertEqual(prefs.options, CaffeinateOptions(preventIdleSleep: true, preventSystemSleep: true))
    }

    func testPersistsChanges() {
        let prefs = Preferences(defaults: defaults)
        prefs.options = CaffeinateOptions(preventIdleSleep: false, preventSystemSleep: true)
        XCTAssertEqual(prefs.options, CaffeinateOptions(preventIdleSleep: false, preventSystemSleep: true))
    }
}
