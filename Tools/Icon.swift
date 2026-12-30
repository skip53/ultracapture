import AppKit

for n in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let size = n * scale
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let t = AffineTransform(scale: Double(size) / 100)
    (t as NSAffineTransform).concat()
    let rect = NSBezierPath(
      roundedRect: NSRect(x: 8, y: 8, width: 84, height: 84), xRadius: 19, yRadius: 19)
    NSGradient(
      starting: NSColor(calibratedRed: 0.01, green: 0.32, blue: 0.94, alpha: 1),
      ending: NSColor(calibratedRed: 0.25, green: 0.75, blue: 1, alpha: 1))!.draw(
        in: rect, angle: 90)
    NSColor.white.setStroke()
    for r in [23.0, 12.0] {
      let path = NSBezierPath()
      path.lineWidth = 6.2
      path.lineCapStyle = .round
      path.move(to: NSPoint(x: 50 - r, y: 73))
      path.line(to: NSPoint(x: 50 - r, y: 49))
      path.appendArc(withCenter: NSPoint(x: 50, y: 49), radius: r, startAngle: 180, endAngle: 360)
      path.line(to: NSPoint(x: 50 + r, y: 73))
      path.stroke()
    }
    let p = NSBezierPath()
    p.lineCapStyle = .round
    p.lineWidth = 6.2
    p.move(to: NSPoint(x: 50, y: 49))
    p.line(to: NSPoint(x: 50, y: 66))
    p.stroke()
    NSGraphicsContext.current = nil
    let name = "build/Icon.iconset/icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"
    try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: name))
  }
}
