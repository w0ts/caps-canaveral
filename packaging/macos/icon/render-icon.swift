// Renders the app icon (night sky, orange rocket) as a macOS .iconset, every size from 16 to 1024.
// Usage: swift packaging/macos/icon/render-icon.swift <out.iconset>   (packaging/macos/icon/make-icon.sh wraps it)
import AppKit

let args = CommandLine.arguments
guard args.count == 2 else {
    FileHandle.standardError.write("usage: render-icon.swift <out.iconset>\n".data(using: .utf8)!)
    exit(2)
}
let out = URL(fileURLWithPath: args[1], isDirectory: true)
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

/// The rocket in an 18 x 18 box, y up: the same shape as the menu bar icon (Sources/CapsCanaveral/RocketIcon.swift).
func rocket() -> (body: NSBezierPath, window: NSBezierPath, fins: NSBezierPath, flame: NSBezierPath) {
    let body = NSBezierPath()
    body.move(to: NSPoint(x: 9, y: 17.5))
    body.curve(to: NSPoint(x: 12, y: 6.5), controlPoint1: NSPoint(x: 11.6, y: 15.2), controlPoint2: NSPoint(x: 12.1, y: 11))
    body.line(to: NSPoint(x: 6, y: 6.5))
    body.curve(to: NSPoint(x: 9, y: 17.5), controlPoint1: NSPoint(x: 5.9, y: 11), controlPoint2: NSPoint(x: 6.4, y: 15.2))
    body.close()
    let window = NSBezierPath(ovalIn: NSRect(x: 7.5, y: 10.3, width: 3, height: 3))
    let fins = NSBezierPath()
    for side in [-1.0, 1.0] {
        fins.move(to: NSPoint(x: 9 + side * 2.9, y: 10))
        fins.line(to: NSPoint(x: 9 + side * 6, y: 6.5))
        fins.line(to: NSPoint(x: 9 + side * 6, y: 4.5))
        fins.line(to: NSPoint(x: 9 + side * 3, y: 6.5))
        fins.close()
    }
    let flame = NSBezierPath()
    flame.move(to: NSPoint(x: 7.2, y: 5.6))
    flame.curve(to: NSPoint(x: 9, y: 0.6), controlPoint1: NSPoint(x: 7.2, y: 3.6), controlPoint2: NSPoint(x: 8.4, y: 2))
    flame.curve(to: NSPoint(x: 10.8, y: 5.6), controlPoint1: NSPoint(x: 9.6, y: 2), controlPoint2: NSPoint(x: 10.8, y: 3.6))
    flame.close()
    return (body, window, fins, flame)
}

func drawIcon(pixels: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    rep.size = NSSize(width: 1024, height: 1024)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // macOS icon grid: an 824 pt rounded square centred in 1024.
    let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)
    NSGradient(colors: [NSColor(red: 0.10, green: 0.13, blue: 0.30, alpha: 1),
                        NSColor(red: 0.03, green: 0.04, blue: 0.10, alpha: 1)])!.draw(in: shape, angle: -90)
    NSGraphicsContext.current?.saveGraphicsState()
    shape.addClip()
    // A few stars.
    NSColor(white: 1, alpha: 0.55).setFill()
    for (x, y, r) in [(230.0, 760.0, 6.0), (330, 640, 4), (760, 790, 5), (690, 600, 3.5), (820, 700, 4), (250, 470, 3.5)] {
        NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: r * 2, height: r * 2)).fill()
    }
    // The rocket, 18 units -> 560 pt, centred.
    let scale = 560.0 / 18
    var transform = AffineTransform(translationByX: 512 - 9 * scale, byY: 512 - 9 * scale + 10)
    transform.scale(scale)
    let (body, window, fins, flame) = rocket()
    for path in [body, window, fins, flame] { path.transform(using: transform) }
    NSGradient(colors: [NSColor(red: 1, green: 0.85, blue: 0.30, alpha: 1),
                        NSColor(red: 1, green: 0.42, blue: 0.24, alpha: 1)])!.draw(in: flame, angle: 90)
    NSColor(red: 1, green: 0.42, blue: 0.24, alpha: 1).setFill()
    fins.fill()
    NSGradient(colors: [NSColor(white: 0.98, alpha: 1), NSColor(white: 0.80, alpha: 1)])!.draw(in: body, angle: 0)
    NSColor(red: 0.10, green: 0.13, blue: 0.30, alpha: 1).setFill()
    window.fill()
    NSGraphicsContext.current?.restoreGraphicsState()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
        let data = drawIcon(pixels: points * scale).representation(using: .png, properties: [:])!
        try data.write(to: out.appendingPathComponent(name))
    }
}
print("wrote \(out.path)")
