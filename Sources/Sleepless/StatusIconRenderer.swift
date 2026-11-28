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
        if let context = NSGraphicsContext.current?.cgContext {
            CoffeeMarkRenderer.stroke(
                in: cupRect,
                color: NSColor.labelColor.cgColor,
                context: context
            )
        }

        let dotRect = NSRect(x: 11, y: 11, width: 6, height: 6)
        NSColor.labelColor.setFill()
        NSBezierPath(ovalIn: dotRect.insetBy(dx: -0.75, dy: -0.75)).fill()
        dotColor(for: state).setFill()
        NSBezierPath(ovalIn: dotRect).fill()

        image.unlockFocus()
        return image
    }
}
