// Renders AppIcon.iconset PNGs: the Tidewater mark — a brass sun rising
// over the ink gulf on oyster paper. Run via scripts/build_app.sh.
import AppKit

let paper = NSColor(red: 0.976, green: 0.961, blue: 0.922, alpha: 1)
let paperHi = NSColor(red: 0.992, green: 0.984, blue: 0.957, alpha: 1)
let ink = NSColor(red: 0.133, green: 0.188, blue: 0.235, alpha: 1)
let inkDeep = NSColor(red: 0.090, green: 0.133, blue: 0.173, alpha: 1)
let brass = NSColor(red: 0.663, green: 0.463, blue: 0.169, alpha: 1)
let brassHi = NSColor(red: 0.850, green: 0.640, blue: 0.310, alpha: 1)
let rule = NSColor(red: 0.847, green: 0.804, blue: 0.714, alpha: 1)

func draw(size s: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: s, height: s))
    image.lockFocus()

    // Paper field, macOS rounded square
    let pad = s * 0.09
    let bgRect = NSRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2)
    let bg = NSBezierPath(roundedRect: bgRect, xRadius: s * 0.185, yRadius: s * 0.185)
    NSGradient(starting: paperHi, ending: paper)!.draw(in: bg, angle: -90)

    NSGraphicsContext.current?.saveGraphicsState()
    bg.addClip()

    // The gulf: ink band across the lower third
    let horizonY = bgRect.minY + bgRect.height * 0.34
    NSGradient(starting: ink, ending: inkDeep)!.draw(
        in: NSRect(x: bgRect.minX, y: bgRect.minY, width: bgRect.width, height: horizonY - bgRect.minY),
        angle: -90)

    // Brass sun, half-risen on the horizon
    let sunR = s * 0.17
    let sunCenter = NSPoint(x: bgRect.midX, y: horizonY)
    let sunRect = NSRect(x: sunCenter.x - sunR, y: sunCenter.y - sunR, width: sunR * 2, height: sunR * 2)
    let clipTop = NSBezierPath(rect: NSRect(x: bgRect.minX, y: horizonY,
                                            width: bgRect.width, height: bgRect.maxY - horizonY))
    NSGraphicsContext.current?.saveGraphicsState()
    clipTop.addClip()
    NSGradient(starting: brassHi, ending: brass)!.draw(in: NSBezierPath(ovalIn: sunRect), angle: -90)
    NSGraphicsContext.current?.restoreGraphicsState()

    // Rays — thin brass strokes fanned above the sun
    brass.setStroke()
    for angle in stride(from: 25.0, through: 155.0, by: 26.0) {
        let rad = angle * .pi / 180
        let path = NSBezierPath()
        path.lineWidth = s * 0.014
        path.lineCapStyle = .round
        path.move(to: NSPoint(x: sunCenter.x + cos(rad) * sunR * 1.35,
                              y: sunCenter.y + sin(rad) * sunR * 1.35))
        path.line(to: NSPoint(x: sunCenter.x + cos(rad) * sunR * 1.75,
                              y: sunCenter.y + sin(rad) * sunR * 1.75))
        path.stroke()
    }

    // Brass reflection shimmer on the water
    brassHi.withAlphaComponent(0.75).setFill()
    var y = horizonY - s * 0.05
    var w = sunR * 1.15
    while y > bgRect.minY + s * 0.07 {
        NSRect(x: sunCenter.x - w / 2, y: y, width: w, height: s * 0.016).fill()
        y -= s * 0.055
        w *= 0.68
    }

    // Hairline almanac rules top and bottom, like a set page
    rule.setFill()
    NSRect(x: bgRect.minX + s * 0.09, y: bgRect.maxY - s * 0.085,
           width: bgRect.width - s * 0.18, height: s * 0.010).fill()
    NSRect(x: bgRect.minX + s * 0.14, y: bgRect.maxY - s * 0.115,
           width: bgRect.width - s * 0.28, height: s * 0.006).fill()

    NSGraphicsContext.current?.restoreGraphicsState()
    image.unlockFocus()
    return image
}

let sizes: [(CGFloat, String)] = [
    (16, "16x16"), (32, "16x16@2x"), (32, "32x32"), (64, "32x32@2x"),
    (128, "128x128"), (256, "128x128@2x"), (256, "256x256"), (512, "256x256@2x"),
    (512, "512x512"), (1024, "512x512@2x"),
]

let outDir = CommandLine.arguments[1]
for (size, name) in sizes {
    let image = draw(size: size)
    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) else { continue }
    try! png.write(to: URL(fileURLWithPath: "\(outDir)/icon_\(name).png"))
}
print("Icon PNGs written to \(outDir)")
