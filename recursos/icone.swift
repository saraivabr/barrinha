import AppKit
// O risco azul: o cursor que pisca, vira seleção e vira a barra.
let destino = CommandLine.arguments[1]
for (n, px) in [("16x16",16),("16x16@2x",32),("32x32",32),("32x32@2x",64),("128x128",128),("128x128@2x",256),("256x256",256),("256x256@2x",512),("512x512",512),("512x512@2x",1024)] {
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
    let t = NSAffineTransform(); t.scale(by: CGFloat(px) / 1024); t.concat()
    let base = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: .white, ending: NSColor(white: 0.92, alpha: 1))!.draw(in: base, angle: -90)
    // Sem este fio, o ícone branco some sobre fundo claro.
    NSColor(white: 0, alpha: 0.10).setStroke(); base.lineWidth = 4; base.stroke()
    // Nos tamanhos pequenos o risco engorda, para não virar um fio.
    let l: CGFloat = px <= 32 ? 116 : 76
    NSColor(red: 0.04, green: 0.42, blue: 1, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 512 - l / 2, y: 292, width: l, height: 440), xRadius: l / 2, yRadius: l / 2).fill()
    try! r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(destino)/icon_\(n).png"))
}
