import AppKit

// Draw the same vector design at every iconset resolution.
func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1)
}

func render(_ pixels: Int) -> Data {
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    let context = NSGraphicsContext(bitmapImageRep: image)!
    NSGraphicsContext.current = context
    context.cgContext.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)

    func fill(_ path: NSBezierPath, _ top: NSColor, _ bottom: NSColor) {
        NSGraphicsContext.saveGraphicsState()
        let shade = NSShadow()
        shade.shadowColor = color(9, 23, 77).withAlphaComponent(0.3)
        shade.shadowOffset = NSSize(width: 0, height: -16)
        shade.shadowBlurRadius = 24
        shade.set()
        top.setFill()
        path.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting: bottom, ending: top)!.draw(in: path, angle: 65)
    }

    func line(_ points: [(Int, Int)], _ width: CGFloat, _ tint: NSColor) {
        let path = NSBezierPath()
        path.lineWidth = width
        path.lineJoinStyle = .round
        path.lineCapStyle = .round
        for (i, point) in points.enumerated() {
            let p = CGPoint(x: point.0, y: point.1)
            if i == 0 { path.move(to: p) } else { path.line(to: p) }
        }
        tint.setStroke()
        path.stroke()
    }

    let base = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                            xRadius: 182, yRadius: 182)
    fill(base, color(48, 183, 255), color(48, 58, 212))
    let paper = NSBezierPath()
    paper.move(to: .init(x: 346, y: 814))
    paper.line(to: .init(x: 574, y: 814))
    paper.line(to: .init(x: 731, y: 657))
    paper.line(to: .init(x: 731, y: 297))
    paper.curve(to: .init(x: 659, y: 225), controlPoint1: .init(x: 731, y: 250), controlPoint2: .init(x: 706, y: 225))
    paper.line(to: .init(x: 346, y: 225))
    paper.curve(to: .init(x: 274, y: 297), controlPoint1: .init(x: 301, y: 225), controlPoint2: .init(x: 274, y: 252))
    paper.line(to: .init(x: 274, y: 742))
    paper.curve(to: .init(x: 346, y: 814), controlPoint1: .init(x: 274, y: 788), controlPoint2: .init(x: 300, y: 814))
    paper.close()
    fill(paper, .white, color(210, 230, 255))
    let fold = NSBezierPath()
    fold.move(to: .init(x: 574, y: 814))
    fold.line(to: .init(x: 574, y: 710))
    fold.curve(to: .init(x: 627, y: 657), controlPoint1: .init(x: 574, y: 671), controlPoint2: .init(x: 589, y: 657))
    fold.line(to: .init(x: 731, y: 657))
    fold.close()
    fill(fold, color(180, 216, 255), .white)
    let ink = color(41, 84, 203)
    line([(419, 596), (350, 532), (419, 468)], 40, ink)
    line([(535, 626), (470, 436)], 38, ink)
    line([(584, 596), (653, 532), (584, 468)], 40, ink)
    let check = NSBezierPath(ovalIn: NSRect(x: 541, y: 145, width: 310, height: 310))
    fill(check, color(40, 221, 164), color(0, 158, 116))
    line([(622, 298), (674, 248), (774, 354)], 44, .white)
    return image.representation(using: .png, properties: [:])!
}

let directory = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    for scale in 1...2 {
        let filename = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try render(size * scale).write(to: directory.appendingPathComponent(filename))
    }
}
