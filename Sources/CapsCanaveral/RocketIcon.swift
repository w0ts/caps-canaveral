import AppKit

/// The menu bar icon: a rocket on its flame. SF Symbols has no rocket, so it is drawn here as a template
/// image (macOS tints it for light/dark menu bars).
enum RocketIcon {
    static func image(size: CGFloat = 18) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            let scale = rect.width / 18
            let transform = AffineTransform(scaleByX: scale, byY: scale)
            NSColor.black.setFill()
            for path in [body(), fins(), flame()] {
                path.transform(using: transform)
                path.fill()
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Caps Canaveral"
        return image
    }

    /// Nose cone and hull, with a round window cut out.
    private static func body() -> NSBezierPath {
        let path = NSBezierPath()
        path.move(to: NSPoint(x: 9, y: 17.5))
        path.curve(to: NSPoint(x: 12, y: 6.5), controlPoint1: NSPoint(x: 11.6, y: 15.2), controlPoint2: NSPoint(x: 12.1, y: 11))
        path.line(to: NSPoint(x: 6, y: 6.5))
        path.curve(to: NSPoint(x: 9, y: 17.5), controlPoint1: NSPoint(x: 5.9, y: 11), controlPoint2: NSPoint(x: 6.4, y: 15.2))
        path.close()
        path.appendOval(in: NSRect(x: 7.5, y: 10.3, width: 3, height: 3))
        path.windingRule = .evenOdd
        return path
    }

    private static func fins() -> NSBezierPath {
        let path = NSBezierPath()
        path.move(to: NSPoint(x: 6.1, y: 10))
        path.line(to: NSPoint(x: 3, y: 6.5))
        path.line(to: NSPoint(x: 3, y: 4.5))
        path.line(to: NSPoint(x: 6, y: 6.5))
        path.close()
        path.move(to: NSPoint(x: 11.9, y: 10))
        path.line(to: NSPoint(x: 15, y: 6.5))
        path.line(to: NSPoint(x: 15, y: 4.5))
        path.line(to: NSPoint(x: 12, y: 6.5))
        path.close()
        return path
    }

    private static func flame() -> NSBezierPath {
        let path = NSBezierPath()
        path.move(to: NSPoint(x: 7.2, y: 5.6))
        path.curve(to: NSPoint(x: 9, y: 0.6), controlPoint1: NSPoint(x: 7.2, y: 3.6), controlPoint2: NSPoint(x: 8.4, y: 2))
        path.curve(to: NSPoint(x: 10.8, y: 5.6), controlPoint1: NSPoint(x: 9.6, y: 2), controlPoint2: NSPoint(x: 10.8, y: 3.6))
        path.close()
        return path
    }
}
