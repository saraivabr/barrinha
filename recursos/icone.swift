import AppKit
let destino = CommandLine.arguments[1]
for (n, px) in [("16x16",16),("16x16@2x",32),("32x32",32),("32x32@2x",64),("128x128",128),("128x128@2x",256),("256x256",256),("256x256@2x",512),("512x512",512),("512x512@2x",1024)] {
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
    let t = NSAffineTransform(); t.scale(by: CGFloat(px) / 1024); t.concat()
    let base = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: NSColor(red: 0.33, green: 0.68, blue: 1, alpha: 1), ending: NSColor(red: 0.10, green: 0.36, blue: 0.86, alpha: 1))!.draw(in: base, angle: -90)
    NSColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 190, y: 500, width: 644, height: 220), xRadius: 60, yRadius: 60).fill()
    let s = NSBezierPath(); s.move(to: NSPoint(x: 442, y: 505)); s.line(to: NSPoint(x: 582, y: 505)); s.line(to: NSPoint(x: 512, y: 425)); s.close(); s.fill()
    for (i, c) in [NSColor.white, NSColor(red: 1, green: 0.80, blue: 0.30, alpha: 1), NSColor.white].enumerated() {
        c.setFill(); NSBezierPath(ovalIn: NSRect(x: 285 + i * 182, y: 565, width: 90, height: 90)).fill()
    }
    NSColor.white.withAlphaComponent(0.9).setFill()
    NSBezierPath(roundedRect: NSRect(x: 270, y: 290, width: 484, height: 64), xRadius: 32, yRadius: 32).fill()
    try! r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(destino)/icon_\(n).png"))
}
