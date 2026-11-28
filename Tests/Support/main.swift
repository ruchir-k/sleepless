import Darwin
import XCTest
@testable import SleeplessCore

var tests: [() -> Void] = [
    { ProtectionStateTests().testNoAssertionsIsAtRisk() },
    { ProtectionStateTests().testNonCaffeinateSystemSleepIsIncidentallyAwake() },
    { ProtectionStateTests().testCaffeinateSystemSleepIsProtected() },
    { ProtectionStateTests().testDisplaySleepDoesNotProtect() },
    { ProtectionStateTests().testCaffeinateNameWithDifferentPathIsNotCaffeinate() },
    { ProtectionStateTests().testOwnCaffeinateIsMarkedOwn() },
    { AssertionParserTests().testParsesCaffeinateAssertion() },
    { AssertionParserTests().testUsesAssertionTrueType() },
    { AssertionParserTests().testPrefersAssertionTrueTypeWhenBothPresent() },
    { AssertionParserTests().testMissingKeysProduceNils() },
    { AssertionParserTests().testPathProviderReceivesPID() },
    { CaffeinateCommandTests().testBothFlags() },
    { CaffeinateCommandTests().testOnlyIdle() },
    { CaffeinateCommandTests().testOnlySystem() },
    { CaffeinateCommandTests().testNoFlagsReturnsNil() },
    {
        let suite = PreferencesTests()
        suite.setUp()
        suite.testDefaultsAreBothOn()
        suite.tearDown()
    },
    {
        let suite = PreferencesTests()
        suite.setUp()
        suite.testPersistsChanges()
        suite.tearDown()
    },
    { CoffeeMarkGeometryTests().testSteamStrokesMatchLucideCoffee() },
    { CoffeeMarkGeometryTests().testMugIncludesLucideOpeningArc() },
    { CoffeeMarkGeometryTests().testAppKitPointFlipsSVGCoordinates() },
    { CoffeeMarkRendererTests().testDrawingScalesLineWidth() },
    { CoffeeMarkRendererTests().testDrawingFlipsSVGCoordinatesIntoRect() },
    { CoffeeMarkRendererTests().testStrokeDrawsOpaquePixels() }
]

for test in tests { test() }

if xcFailures.isEmpty {
    print("Executed \(tests.count) tests, 0 failures")
    exit(0)
} else {
    for failure in xcFailures { print("FAILURE: \(failure)") }
    print("Executed \(tests.count) tests, \(xcFailures.count) failures")
    exit(1)
}
