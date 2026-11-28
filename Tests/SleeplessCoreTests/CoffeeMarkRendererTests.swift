import XCTest
import CoreGraphics
@testable import SleeplessCore

final class CoffeeMarkRendererTests: XCTestCase {
    func testDrawingScalesLineWidth() {
        let drawing = CoffeeMarkRenderer.drawing(in: CGRect(x: 0, y: 0, width: 24, height: 24))
        XCTAssertTrue(abs(drawing.lineWidth - 2) < 0.001)
    }

    func testDrawingFlipsSVGCoordinatesIntoRect() {
        let drawing = CoffeeMarkRenderer.drawing(in: CGRect(x: 0, y: 0, width: 24, height: 24))
        let box = drawing.path.boundingBox
        XCTAssertTrue(abs(box.minY - 3) < 0.001)
        XCTAssertTrue(abs(box.maxY - 22) < 0.001)
    }

    func testStrokeDrawsOpaquePixels() {
        guard let context = CGContext(
            data: nil,
            width: 24,
            height: 24,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            XCTAssertTrue(false, "could not create test context")
            return
        }
        let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)
        CoffeeMarkRenderer.stroke(
            in: CGRect(x: 0, y: 0, width: 24, height: 24),
            color: white,
            context: context
        )
        guard let image = context.makeImage(),
              let data = image.dataProvider?.data,
              let bytes = CFDataGetBytePtr(data) else {
            XCTAssertTrue(false, "could not read rendered image")
            return
        }
        var opaque = 0
        for offset in stride(from: 3, to: CFDataGetLength(data), by: 4) {
            if bytes[offset] > 0 { opaque += 1 }
        }
        XCTAssertTrue(opaque > 0)
    }
}
