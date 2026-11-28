import XCTest
import CoreGraphics
@testable import SleeplessCore

final class CoffeeMarkGeometryTests: XCTestCase {
    func testSteamStrokesMatchLucideCoffee() {
        XCTAssertEqual(CoffeeMarkGeometry.steam.count, 3)

        var xs: [CGFloat] = []
        for path in CoffeeMarkGeometry.steam {
            XCTAssertEqual(path.segments.count, 2)
            if case .move(let start)? = path.segments.first { xs.append(start.x) }
            var endY: CGFloat?
            if case .line(let end)? = path.segments.last { endY = end.y }
            XCTAssertEqual(endY, 4)
        }
        XCTAssertEqual(xs, [10, 14, 6])
    }

    func testMugIncludesLucideOpeningArc() {
        XCTAssertEqual(
            CoffeeMarkGeometry.mug.segments[0],
            .move(CGPoint(x: 16, y: 8))
        )
        guard case .curve(_, _, let end) = CoffeeMarkGeometry.mug.segments[1] else {
            XCTAssertTrue(false, "second mug segment must be a curve")
            return
        }
        XCTAssertEqual(end, CGPoint(x: 17, y: 9))
        XCTAssertTrue(CoffeeMarkGeometry.mug.segments.count > 4)
    }

    func testAppKitPointFlipsSVGCoordinates() {
        XCTAssertEqual(
            CoffeeMarkGeometry.appKitPoint(CGPoint(x: 10, y: 2)),
            CGPoint(x: 10, y: 22)
        )
        XCTAssertEqual(
            CoffeeMarkGeometry.appKitPoint(CGPoint(x: 17, y: 9)),
            CGPoint(x: 17, y: 15)
        )
    }
}
