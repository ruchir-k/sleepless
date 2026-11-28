import CoreGraphics

/// A vector path for the Lucide coffee mark, plus the stroke width it needs.
public struct CoffeeMarkDrawing {
    public let path: CGPath
    public let lineWidth: CGFloat

    public init(path: CGPath, lineWidth: CGFloat) {
        self.path = path
        self.lineWidth = lineWidth
    }
}

/// Shared geometry-to-path conversion used by both the menu bar and app icon.
public enum CoffeeMarkRenderer {
    public static func drawing(in rect: CGRect) -> CoffeeMarkDrawing {
        let scale = min(rect.width, rect.height) / 24
        let origin = CGPoint(
            x: rect.midX - 12 * scale,
            y: rect.midY - 12 * scale
        )

        func point(_ value: CGPoint) -> CGPoint {
            let flipped = CoffeeMarkGeometry.appKitPoint(value)
            return CGPoint(
                x: origin.x + flipped.x * scale,
                y: origin.y + flipped.y * scale
            )
        }

        let path = CGMutablePath()
        for mark in [CoffeeMarkGeometry.mug] + CoffeeMarkGeometry.steam {
            for segment in mark.segments {
                switch segment {
                case .move(let value):
                    path.move(to: point(value))
                case .line(let value):
                    path.addLine(to: point(value))
                case .curve(let control1, let control2, let value):
                    path.addCurve(
                        to: point(value),
                        control1: point(control1),
                        control2: point(control2)
                    )
                }
            }
        }

        return CoffeeMarkDrawing(path: path, lineWidth: max(1, 2 * scale))
    }

    /// Strokes the mark into a Core Graphics context (macOS 13 compatible).
    public static func stroke(in rect: CGRect, color: CGColor, context: CGContext) {
        let drawing = drawing(in: rect)
        context.saveGState()
        context.setStrokeColor(color)
        context.setLineWidth(drawing.lineWidth)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.addPath(drawing.path)
        context.strokePath()
        context.restoreGState()
    }
}
