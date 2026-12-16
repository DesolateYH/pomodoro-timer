#!/usr/bin/env swift
import AppKit
import Foundation

// Renders the app icon into an .iconset directory (consumed by `iconutil`).
// Usage: swift scripts/make-icon.swift <output.iconset>

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: make-icon.swift <output.iconset>\n".utf8))
    exit(1)
}

let outputDirectory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
do {
    try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
} catch {
    FileHandle.standardError.write(Data("failed to create \(outputDirectory.path): \(error)\n".utf8))
    exit(1)
}

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func linearGradient(_ colors: [NSColor]) -> NSGradient {
    NSGradient(colors: colors)!
}

func radialGradient(_ start: NSColor, _ end: NSColor) -> NSGradient {
    NSGradient(starting: start, ending: end)!
}

func leafPath(center: CGPoint, tip: CGPoint, bulge: CGFloat) -> NSBezierPath {
    let vx = tip.x - center.x
    let vy = tip.y - center.y
    let length = max(0.0001, sqrt(vx * vx + vy * vy))
    let nx = -vy / length
    let ny = vx / length

    let c1 = CGPoint(x: center.x + vx * 0.30 + nx * bulge, y: center.y + vy * 0.30 + ny * bulge)
    let c2 = CGPoint(x: center.x + vx * 0.72 + nx * bulge * 0.9, y: center.y + vy * 0.72 + ny * bulge * 0.9)
    let c3 = CGPoint(x: center.x + vx * 0.72 - nx * bulge * 0.9, y: center.y + vy * 0.72 - ny * bulge * 0.9)
    let c4 = CGPoint(x: center.x + vx * 0.30 - nx * bulge, y: center.y + vy * 0.30 - ny * bulge)

    let path = NSBezierPath()
    path.move(to: center)
    path.curve(to: tip, controlPoint1: c1, controlPoint2: c2)
    path.curve(to: center, controlPoint1: c3, controlPoint2: c4)
    path.close()
    return path
}

func drawTomato() {
    let bodyRect = NSRect(x: 188, y: 170, width: 648, height: 548)
    let body = NSBezierPath(ovalIn: bodyRect)

    // Soft drop shadow under the fruit.
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = color(0x8E2A1B, 0.28)
    shadow.shadowBlurRadius = 52
    shadow.shadowOffset = NSSize(width: 0, height: -26)
    shadow.set()
    color(0xE04A32).setFill()
    body.fill()
    NSGraphicsContext.restoreGraphicsState()

    // Fruit body with a warm radial gradient.
    linearGradient([color(0xFF9C78), color(0xEE5A3D), color(0xD83B2B)])
        .draw(in: body, relativeCenterPosition: NSPoint(x: -0.26, y: 0.36))

    // Glossy highlights clipped to the fruit.
    NSGraphicsContext.saveGraphicsState()
    body.addClip()
    let transform = NSAffineTransform()
    transform.translateX(by: 386, yBy: 576)
    transform.rotate(byDegrees: -24)
    transform.concat()
    color(0xFFFFFF, 0.32).setFill()
    NSBezierPath(ovalIn: NSRect(x: -88, y: -42, width: 176, height: 84)).fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    body.addClip()
    color(0xFFFFFF, 0.26).setFill()
    NSBezierPath(ovalIn: NSRect(x: 520, y: 604, width: 42, height: 42)).fill()
    NSGraphicsContext.restoreGraphicsState()

    // Curved stem.
    let center = CGPoint(x: 512, y: 690)
    let stem = NSBezierPath()
    stem.move(to: CGPoint(x: 512, y: 694))
    stem.curve(
        to: CGPoint(x: 606, y: 900),
        controlPoint1: CGPoint(x: 498, y: 796),
        controlPoint2: CGPoint(x: 548, y: 872)
    )
    stem.lineWidth = 56
    stem.lineCapStyle = .round
    color(0x3F8F53).setStroke()
    stem.stroke()

    // Calyx leaves.
    let leaves: [(tip: CGPoint, bulge: CGFloat)] = [
        (CGPoint(x: 152, y: 728), 68),
        (CGPoint(x: 872, y: 728), 68),
        (CGPoint(x: 262, y: 532), 54),
        (CGPoint(x: 762, y: 532), 54),
    ]
    let leafGradient = linearGradient([color(0x50AE67), color(0x7FD88E), color(0x46A05E)])
    for leaf in leaves {
        leafGradient.draw(in: leafPath(center: center, tip: leaf.tip, bulge: leaf.bulge), angle: -90)
    }
}

func drawIcon() {
    let tile = NSBezierPath(
        roundedRect: NSRect(x: 64, y: 64, width: 896, height: 896),
        xRadius: 214,
        yRadius: 214
    )

    NSGraphicsContext.saveGraphicsState()
    tile.addClip()

    // Cream base, lighter near the top.
    linearGradient([color(0xF4E1CD), color(0xFDF7EF)]).draw(in: tile, angle: 90)

    // Soft white glow near the top-left.
    radialGradient(color(0xFFFFFF, 0.8), color(0xFFFFFF, 0))
        .draw(
            fromCenter: NSPoint(x: 260, y: 800),
            radius: 0,
            toCenter: NSPoint(x: 300, y: 760),
            radius: 580,
            options: []
        )

    // Warm peach glow near the bottom-right.
    radialGradient(color(0xEFC39E, 0.5), color(0xEFC39E, 0))
        .draw(
            fromCenter: NSPoint(x: 850, y: 160),
            radius: 0,
            toCenter: NSPoint(x: 830, y: 180),
            radius: 440,
            options: []
        )

    drawTomato()

    // Subtle inner highlight along the tile edge.
    color(0xFFFFFF, 0.65).setStroke()
    let inner = NSBezierPath(
        roundedRect: NSRect(x: 78, y: 78, width: 868, height: 868),
        xRadius: 202,
        yRadius: 202
    )
    inner.lineWidth = 5
    inner.stroke()

    NSGraphicsContext.restoreGraphicsState()

    // Outer edge definition.
    color(0xDCC2A8, 0.85).setStroke()
    tile.lineWidth = 4
    tile.stroke()
}

func renderIcon(pixelSize: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    context.cgContext.clear(CGRect(x: 0, y: 0, width: 1024, height: 1024))
    context.cgContext.scaleBy(x: CGFloat(pixelSize) / 1024.0, y: CGFloat(pixelSize) / 1024.0)
    drawIcon()
    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let specs: [(name: String, pixels: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

for spec in specs {
    let rep = renderIcon(pixelSize: spec.pixels)
    guard let png = rep.representation(using: .png, properties: [:]) else {
        FileHandle.standardError.write(Data("failed to encode \(spec.name)\n".utf8))
        exit(1)
    }
    let destination = outputDirectory.appendingPathComponent(spec.name)
    do {
        try png.write(to: destination)
    } catch {
        FileHandle.standardError.write(Data("failed to write \(destination.path): \(error)\n".utf8))
        exit(1)
    }
}

print("Wrote \(specs.count) icon files to \(outputDirectory.path)")
