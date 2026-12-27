// Usage: swift tools/make_icon.swift Fernword/Assets.xcassets/AppIcon.appiconset/icon.png
import AppKit

let side = 1024.0
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CGContext(
    data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: space,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue // the App Store rejects icons with alpha
)!
func color(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> CGColor {
    CGColor(colorSpace: space, components: [r, g, b, a])!
}

let sky = CGGradient(colorsSpace: space, colors: [color(0.55, 0.80, 0.62), color(0.13, 0.36, 0.25)] as CFArray, locations: [0, 1])!
context.drawLinearGradient(sky, start: CGPoint(x: 0, y: side), end: CGPoint(x: side, y: 0), options: [])

// A fern frond: paired leaflets that shrink along a curved stem.
func point(_ t: Double) -> CGPoint { CGPoint(x: 150 + 760 * t, y: 90 + 860 * pow(t, 0.8)) }
context.setStrokeColor(color(0.99, 0.97, 0.90, 0.35))
context.setFillColor(color(0.99, 0.97, 0.90, 0.35))
context.setLineWidth(14)
context.setLineCap(.round)
context.move(to: point(0))
for step in 1...60 { context.addLine(to: point(Double(step) / 60)) }
context.strokePath()
for step in 1..<34 {
    let t = Double(step) / 34, p = point(t), q = point(t + 0.01)
    let heading = atan2(q.y - p.y, q.x - p.x), length = 260 * (1 - t) + 40
    for turn in [1.0, -1.0] {
        context.saveGState()
        context.translateBy(x: p.x, y: p.y)
        context.rotate(by: heading + turn * 1.05)
        context.fillEllipse(in: CGRect(x: 0, y: -length * 0.075, width: length, height: length * 0.15))
        context.restoreGState()
    }
}

let tile = CGRect(x: 232, y: 232, width: 560, height: 560)
context.setShadow(offset: CGSize(width: 0, height: -14), blur: 40, color: color(0, 0.1, 0.05, 0.45))
context.setFillColor(color(0.99, 0.97, 0.90))
context.addPath(CGPath(roundedRect: tile, cornerWidth: 120, cornerHeight: 120, transform: nil))
context.fillPath()
context.setShadow(offset: .zero, blur: 0, color: nil)

let system = NSFont.systemFont(ofSize: 430, weight: .heavy)
let font = NSFont(descriptor: system.fontDescriptor.withDesign(.rounded)!, size: 430)!
let letter = CTLineCreateWithAttributedString(NSAttributedString(string: "F", attributes: [
    .font: font, .foregroundColor: NSColor(cgColor: color(0.13, 0.36, 0.25))!,
]))
let glyph = CTLineGetBoundsWithOptions(letter, .useGlyphPathBounds)
context.textPosition = CGPoint(x: tile.midX - glyph.midX, y: tile.midY - glyph.midY)
CTLineDraw(letter, context)

let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
