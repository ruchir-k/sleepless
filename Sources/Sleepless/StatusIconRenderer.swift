import AppKit
import CoreGraphics
import SleeplessCore

enum StatusIconRenderer {
    static func dotColor(for state: ProtectionState) -> NSColor {
        switch state {
        case .protected: return .systemGreen
        case .incidentallyAwake: return .systemOrange
        case .atRisk: return .systemGray
        }
    }

    static func image(for state: ProtectionState) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        image.isTemplate = false
        image.lockFocus()

        let cupRect = NSRect(x: 0.5, y: 2, width: 14, height: 14)
        drawCoffeeMark(in: cupRect, color: NSColor.labelColor)

        let dotRect = NSRect(x: 11, y: 11, width: 6, height: 6)
        NSColor.labelColor.setFill()
        NSBezierPath(ovalIn: dotRect.insetBy(dx: -0.75, dy: -0.75)).fill()
        dotColor(for: state).setFill()
        NSBezierPath(ovalIn: dotRect).fill()

        image.unlockFocus()
        return image
    }

    private static func drawCoffeeMark(in rect: NSRect, color: NSColor) {
        let scale = min(rect.width, rect.height) / 24
        let origin = NSPoint(
            x: rect.midX - 12 * scale,
            y: rect.midY - 12 * scale
        )
        func point(_ value: CGPoint) -> NSPoint {
            let flipped = CoffeeMarkGeometry.appKitPoint(value)
            return NSPoint(x: origin.x + flipped.x * scale, y: origin.y + flipped.y * scale)
        }

        color.setStroke()
        for path in [CoffeeMarkGeometry.mug] + CoffeeMarkGeometry.steam {
            let bezier = NSBezierPath()
            for segment in path.segments {
                switch segment {
                case .move(let value):
                    bezier.move(to: point(value))
                case .line(let value):
                    bezier.line(to: point(value))
                case .curve(let control1, let control2, let value):
                    bezier.curve(
                        to: point(value),
                        controlPoint1: point(control1),
                        controlPoint2: point(control2)
                    )
                }
            }
            bezier.lineWidth = max(1, 2 * scale)
            bezier.lineCapStyle = .round
            bezier.lineJoinStyle = .round
            bezier.stroke()
        }
    }
}
