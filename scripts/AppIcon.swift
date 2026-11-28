import AppKit
import CoreGraphics

@main
struct AppIconGenerator {
    private static let tileColor = NSColor(calibratedRed: 28 / 255, green: 28 / 255, blue: 30 / 255, alpha: 1)
    private static let dotColor = NSColor(calibratedRed: 48 / 255, green: 209 / 255, blue: 88 / 255, alpha: 1)

    static func main() {
        let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
        let docs = root.appendingPathComponent("docs")
        let output = root.appendingPathComponent(".build/icon")
        let iconset = output.appendingPathComponent("AppIcon.iconset")
        try? FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

        if let png = pngData(size: 1024) {
            try? png.write(to: docs.appendingPathComponent("icon.png"))
        }

        for size in [16, 32, 128, 256, 512] {
            if let png = pngData(size: size) {
                try? png.write(to: iconset.appendingPathComponent("icon_\(size)x\(size).png"))
            }
            if let png = pngData(size: size * 2) {
                try? png.write(to: iconset.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
            }
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
        process.arguments = [
            "-c", "icns", iconset.path,
            "-o", output.appendingPathComponent("AppIcon.icns").path
        ]
        do {
            try process.run()
        } catch {
            fputs("iconutil failed: \(error)\n", stderr)
            exit(1)
        }
        process.waitUntilExit()
        if process.terminationStatus != 0 {
            fputs("iconutil exited with status \(process.terminationStatus)\n", stderr)
            exit(process.terminationStatus)
        }
    }

    private static func pngData(size: Int) -> Data? {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()

        let dimension = CGFloat(size)
        let tile = NSRect(x: 0, y: 0, width: dimension, height: dimension)
        let radius = dimension * 224 / 1024
        tileColor.setFill()
        NSBezierPath(roundedRect: tile, xRadius: radius, yRadius: radius).fill()

        let markSize = dimension * 0.62
        let markRect = NSRect(
            x: (dimension - markSize) / 2,
            y: (dimension - markSize) / 2,
            width: markSize,
            height: markSize
        )
        drawCoffeeMark(in: markRect, color: .white)

        let dotRadius = dimension * 0.12
        let dotCenter = NSPoint(x: dimension * 0.79, y: dimension * 0.22)
        let outlineRadius = dotRadius + max(1, dimension * 0.012)
        tileColor.setFill()
        NSBezierPath(ovalIn: NSRect(
            x: dotCenter.x - outlineRadius,
            y: dotCenter.y - outlineRadius,
            width: outlineRadius * 2,
            height: outlineRadius * 2
        )).fill()
        dotColor.setFill()
        NSBezierPath(ovalIn: NSRect(
            x: dotCenter.x - dotRadius,
            y: dotCenter.y - dotRadius,
            width: dotRadius * 2,
            height: dotRadius * 2
        )).fill()

        image.unlockFocus()

        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else { return nil }
        return png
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
