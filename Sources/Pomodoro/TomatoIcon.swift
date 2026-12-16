import AppKit
import SwiftUI

/// Compact monochrome template icon for the menu bar, used while the timer is idle.
/// Template images adapt to light/dark menu bars automatically.
enum TomatoStatusIcon {
    static let image: NSImage = makeImage()

    private static func makeImage() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            NSColor.black.setFill()
            NSColor.black.setStroke()

            let body = NSBezierPath(ovalIn: NSRect(x: 2.0, y: 1.7, width: 14.0, height: 10.9))
            body.lineWidth = 1.45
            body.stroke()

            // Curved stem.
            let stem = NSBezierPath()
            stem.move(to: NSPoint(x: 9.0, y: 13.2))
            stem.curve(
                to: NSPoint(x: 10.8, y: 16.8),
                controlPoint1: NSPoint(x: 8.9, y: 14.8),
                controlPoint2: NSPoint(x: 9.6, y: 15.9)
            )
            stem.lineWidth = 1.5
            stem.lineCapStyle = .round
            stem.stroke()

            // Four lens-shaped calyx leaves radiating from the top of the fruit.
            let center = NSPoint(x: 9.0, y: 13.2)
            let leaves: [(tip: NSPoint, bulge: CGFloat)] = [
                (NSPoint(x: 2.3, y: 13.5), 1.15),
                (NSPoint(x: 15.7, y: 13.5), 1.15),
                (NSPoint(x: 4.8, y: 10.9), 0.85),
                (NSPoint(x: 13.2, y: 10.9), 0.85),
            ]
            for leaf in leaves {
                Self.leafPath(center: center, tip: leaf.tip, bulge: leaf.bulge).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func leafPath(center: NSPoint, tip: NSPoint, bulge: CGFloat) -> NSBezierPath {
        let vx = tip.x - center.x
        let vy = tip.y - center.y
        let length = max(0.0001, sqrt(vx * vx + vy * vy))
        let nx = -vy / length
        let ny = vx / length

        let c1 = NSPoint(x: center.x + vx * 0.30 + nx * bulge, y: center.y + vy * 0.30 + ny * bulge)
        let c2 = NSPoint(x: center.x + vx * 0.72 + nx * bulge * 0.9, y: center.y + vy * 0.72 + ny * bulge * 0.9)
        let c3 = NSPoint(x: center.x + vx * 0.72 - nx * bulge * 0.9, y: center.y + vy * 0.72 - ny * bulge * 0.9)
        let c4 = NSPoint(x: center.x + vx * 0.30 - nx * bulge, y: center.y + vy * 0.30 - ny * bulge)

        let path = NSBezierPath()
        path.move(to: center)
        path.curve(to: tip, controlPoint1: c1, controlPoint2: c2)
        path.curve(to: center, controlPoint1: c3, controlPoint2: c4)
        path.close()
        return path
    }
}

/// Small full-color tomato illustration used inside the popover UI.
struct TomatoMarkView: View {
    var size: CGFloat = 24

    var body: some View {
        Canvas { context, canvasSize in
            let s = min(canvasSize.width, canvasSize.height)
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x * s, y: y * s)
            }

            let bodyRect = CGRect(x: 0.06 * s, y: 0.25 * s, width: 0.88 * s, height: 0.70 * s)
            let body = Path(ellipseIn: bodyRect)
            context.fill(
                body,
                with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xFF8D66), Color(hex: 0xE34B35), Color(hex: 0xD13A2B)]),
                    startPoint: pt(0.30, 0.25),
                    endPoint: pt(0.72, 0.96)
                )
            )

            // Glossy highlight clipped to the fruit.
            context.drawLayer { layer in
                layer.clip(to: body)
                layer.fill(
                    Path(ellipseIn: CGRect(x: 0.21 * s, y: 0.36 * s, width: 0.18 * s, height: 0.075 * s)),
                    with: .color(.white.opacity(0.32))
                )
                layer.fill(
                    Path(ellipseIn: CGRect(x: 0.43 * s, y: 0.345 * s, width: 0.045 * s, height: 0.045 * s)),
                    with: .color(.white.opacity(0.28))
                )
            }

            // Stem.
            var stem = Path()
            stem.move(to: pt(0.50, 0.31))
            stem.addCurve(to: pt(0.59, 0.085), control1: pt(0.49, 0.22), control2: pt(0.54, 0.145))
            context.stroke(
                stem,
                with: .color(Color(hex: 0x3E8F53)),
                style: StrokeStyle(lineWidth: 0.075 * s, lineCap: .round)
            )

            // Calyx leaves.
            let center = pt(0.50, 0.31)
            let leaves: [(tip: CGPoint, bulge: CGFloat)] = [
                (pt(0.05, 0.295), 0.062),
                (pt(0.95, 0.295), 0.062),
                (pt(0.23, 0.455), 0.050),
                (pt(0.77, 0.455), 0.050),
            ]
            let leafGradient = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [Color(hex: 0x7AD48A), Color(hex: 0x42995B)]),
                startPoint: pt(0.5, 0.04),
                endPoint: pt(0.5, 0.47)
            )
            for leaf in leaves {
                context.fill(Self.leafPath(center: center, tip: leaf.tip, bulge: leaf.bulge), with: leafGradient)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private static func leafPath(center: CGPoint, tip: CGPoint, bulge: CGFloat) -> Path {
        let vx = tip.x - center.x
        let vy = tip.y - center.y
        let length = max(0.0001, sqrt(vx * vx + vy * vy))
        let nx = -vy / length
        let ny = vx / length

        let c1 = CGPoint(x: center.x + vx * 0.30 + nx * bulge, y: center.y + vy * 0.30 + ny * bulge)
        let c2 = CGPoint(x: center.x + vx * 0.72 + nx * bulge * 0.9, y: center.y + vy * 0.72 + ny * bulge * 0.9)
        let c3 = CGPoint(x: center.x + vx * 0.72 - nx * bulge * 0.9, y: center.y + vy * 0.72 - ny * bulge * 0.9)
        let c4 = CGPoint(x: center.x + vx * 0.30 - nx * bulge, y: center.y + vy * 0.30 - ny * bulge)

        var path = Path()
        path.move(to: center)
        path.addCurve(to: tip, control1: c1, control2: c2)
        path.addCurve(to: center, control1: c3, control2: c4)
        path.closeSubpath()
        return path
    }
}
