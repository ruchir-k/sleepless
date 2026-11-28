import AppKit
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

        let cupColor = NSColor.labelColor
        let cupRect = NSRect(x: 0.5, y: 2, width: 14, height: 14)
        if let symbol = NSImage(systemSymbolName: "cup.and.saucer.fill", accessibilityDescription: nil),
           let tinted = symbol.withSymbolConfiguration(
             NSImage.SymbolConfiguration(pointSize: 14, weight: .regular)
               .applying(NSImage.SymbolConfiguration(paletteColors: [cupColor]))
           ) {
            tinted.draw(in: cupRect)
        } else {
            drawFallbackCup(in: cupRect, color: cupColor)
        }

        let dotRect = NSRect(x: 11, y: 11, width: 6, height: 6)
        NSColor.labelColor.setFill()
        NSBezierPath(ovalIn: dotRect.insetBy(dx: -0.75, dy: -0.75)).fill()
        dotColor(for: state).setFill()
        NSBezierPath(ovalIn: dotRect).fill()

        image.unlockFocus()
        return image
    }

    private static func drawFallbackCup(in rect: NSRect, color: NSColor) {
        color.setStroke()
        color.setFill()

        let saucer = NSBezierPath()
        saucer.move(to: NSPoint(x: rect.minX + 2, y: rect.minY + 2))
        saucer.line(to: NSPoint(x: rect.maxX - 4, y: rect.minY + 2))
        saucer.lineWidth = 1.5
        saucer.stroke()

        let body = NSBezierPath(roundedRect: NSRect(
            x: rect.minX + 3,
            y: rect.minY + 3.5,
            width: rect.width - 8,
            height: rect.height - 7
        ), xRadius: 2, yRadius: 2)
        body.fill()

        let handle = NSBezierPath(ovalIn: NSRect(
            x: rect.maxX - 6,
            y: rect.minY + 5.5,
            width: 5,
            height: 6
        ))
        handle.lineWidth = 1.5
        handle.stroke()
    }
}
