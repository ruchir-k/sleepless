import CoreGraphics

/// Normalized 24×24 geometry for Lucide's ISC-licensed `coffee` icon.
/// Source: https://github.com/lucide-icons/lucide/blob/main/icons/coffee.svg
public struct CoffeeMarkPath: Equatable {
    public enum Segment: Equatable {
        case move(CGPoint)
        case line(CGPoint)
        case curve(CGPoint, CGPoint, CGPoint)
    }

    public let segments: [Segment]

    public init(segments: [Segment]) {
        self.segments = segments
    }
}

public enum CoffeeMarkGeometry {
    private static let kappa: CGFloat = 0.5522847498

    /// Lucide's paths use SVG's y-down coordinates; AppKit draws y-up.
    public static func appKitPoint(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x, y: 24 - point.y)
    }

    public static let steam: [CoffeeMarkPath] = [
        CoffeeMarkPath(segments: [
            .move(CGPoint(x: 10, y: 2)), .line(CGPoint(x: 10, y: 4))
        ]),
        CoffeeMarkPath(segments: [
            .move(CGPoint(x: 14, y: 2)), .line(CGPoint(x: 14, y: 4))
        ]),
        CoffeeMarkPath(segments: [
            .move(CGPoint(x: 6, y: 2)), .line(CGPoint(x: 6, y: 4))
        ])
    ]

    public static let mug = CoffeeMarkPath(segments: [
        .move(CGPoint(x: 16, y: 8)),
        .curve(
            CGPoint(x: 16 + kappa, y: 8),
            CGPoint(x: 17, y: 9 - kappa),
            CGPoint(x: 17, y: 9)
        ),
        .line(CGPoint(x: 17, y: 17)),
        .curve(
            CGPoint(x: 17, y: 17 + 4 * kappa),
            CGPoint(x: 13 + 4 * kappa, y: 21),
            CGPoint(x: 13, y: 21)
        ),
        .line(CGPoint(x: 7, y: 21)),
        .curve(
            CGPoint(x: 7 - 4 * kappa, y: 21),
            CGPoint(x: 3, y: 17 + 4 * kappa),
            CGPoint(x: 3, y: 17)
        ),
        .line(CGPoint(x: 3, y: 9)),
        .curve(
            CGPoint(x: 3, y: 9 - kappa),
            CGPoint(x: 3 + kappa, y: 8),
            CGPoint(x: 4, y: 8)
        ),
        .line(CGPoint(x: 18, y: 8)),
        .curve(
            CGPoint(x: 18 + 4 * kappa, y: 8),
            CGPoint(x: 22, y: 12 - 4 * kappa),
            CGPoint(x: 22, y: 12)
        ),
        .curve(
            CGPoint(x: 22, y: 12 + 4 * kappa),
            CGPoint(x: 18 + 4 * kappa, y: 16),
            CGPoint(x: 18, y: 16)
        ),
        .line(CGPoint(x: 17, y: 16))
    ])
}
