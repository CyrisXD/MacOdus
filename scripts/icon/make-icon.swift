// Draws the MacOdus app icon: swift scripts/icon/make-icon.swift <out.png> [size]
// A milled-aluminium controller on a dark Mac keyboard. Its D-pad is a machined
// Command (⌘) symbol: Xbox games on a Mac, in one mark. Pure CoreGraphics; the ⌘
// is drawn as geometry (SF Symbols' license does not allow app icons).
import AppKit

let out = CommandLine.arguments[1]
let size = CommandLine.arguments.count > 2 ? Int(CommandLine.arguments[2])! : 1024
let s = CGFloat(size) / 1024
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.translateBy(x: 0, y: CGFloat(size)); ctx.scaleBy(x: s, y: -s)   // y down, 1024 units

func rgb(_ h: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a)
}
func grad(_ c: [CGColor], _ l: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: c as CFArray, locations: l)!
}
func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
let extend: CGGradientDrawingOptions = [.drawsBeforeStartLocation, .drawsAfterEndLocation]

// The base: the macOS icon grid (824 squircle in 1024) in midnight graphite.
let squircle = NSBezierPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185).cgPath
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: 12), blur: 28, color: rgb(0, 0.45))
ctx.addPath(squircle); ctx.setFillColor(rgb(0x09090B)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState(); ctx.addPath(squircle); ctx.clip()
ctx.drawLinearGradient(grad([rgb(0x2E2E33), rgb(0x09090B)], [0, 1]), start: p(512, 100), end: p(512, 924), options: extend)

// Backdrop (3rd argument): keys (the icon; small sizes stay plain graphite so the
// keycaps do not turn to noise), graphite, hills, platinum, window.
let backdrop = CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : (size > 64 ? "keys" : "graphite")
func fill(_ path: CGPath, _ colors: [UInt32], from a: CGPoint, to b: CGPoint) {
    ctx.saveGState(); ctx.addPath(path); ctx.clip()
    ctx.drawLinearGradient(grad(colors.map { rgb($0) }, colors.indices.map { CGFloat($0) / CGFloat(colors.count - 1) }),
                           start: a, end: b, options: extend)
    ctx.restoreGState()
}
switch backdrop {
case "hills":
    // Wallpaper-style rolling hills of colour, back to front.
    ctx.setFillColor(rgb(0x1A1240)); ctx.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
    let hills: [(CGFloat, CGFloat, CGFloat, [UInt32])] = [
        (300, 420, 200, [0x7C4DFF, 0x3B1F99]), (460, 300, 560, [0x3D7BFF, 0x1C3AA6]),
        (620, 760, 420, [0xFF8A4C, 0xD2452B]), (760, 260, 760, [0xFF5A7A, 0x9E2550])]
    for (top, peak1, peak2, colors) in hills {
        let hill = CGMutablePath()
        hill.move(to: p(0, top + 120))
        hill.addCurve(to: p(1024, top + 40), control1: p(peak1, top - 160), control2: p(peak2, top + 260))
        hill.addLine(to: p(1024, 1024)); hill.addLine(to: p(0, 1024)); hill.closeSubpath()
        ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 30, color: rgb(0, 0.35))
        ctx.addPath(hill); ctx.setFillColor(rgb(colors[1])); ctx.fillPath(); ctx.restoreGState()
        fill(hill, colors, from: p(512, top - 40), to: p(512, top + 380))
    }
case "keys":
    // A dark aluminium keyboard: rows of keycaps, staggered like the real thing.
    let key: CGFloat = 118, gap: CGFloat = 16
    for row in 0..<8 {
        let y = 70 + CGFloat(row) * (key + gap), shift = CGFloat(row % 3) * 44
        var x = -60 + shift
        while x < 1024 {
            let cap = CGPath(roundedRect: CGRect(x: x, y: y, width: key, height: key), cornerWidth: 16, cornerHeight: 16, transform: nil)
            ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: 5), blur: 6, color: rgb(0, 0.6))
            ctx.addPath(cap); ctx.setFillColor(rgb(0x1E1E21)); ctx.fillPath(); ctx.restoreGState()
            fill(cap, [0x2E2E33, 0x1C1C1F], from: p(x, y), to: p(x, y + key))
            x += key + gap
        }
    }
    ctx.drawRadialGradient(grad([rgb(0x09090B, 0.0), rgb(0x09090B, 0.75)], [0, 1]), startCenter: p(512, 512), startRadius: 160,
                           endCenter: p(512, 512), endRadius: 620, options: extend)
case "platinum":
    // A classic Platinum-era Mac window: pinstriped title bar, close box, grey body.
    ctx.setFillColor(rgb(0xDCDCDC)); ctx.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
    fill(CGPath(rect: CGRect(x: 0, y: 0, width: 1024, height: 1024), transform: nil), [0xE6E6E6, 0xC4C4C4], from: p(512, 100), to: p(512, 924))
    ctx.setFillColor(rgb(0xEEEEEE)); ctx.fill(CGRect(x: 0, y: 100, width: 1024, height: 150))
    var stripe: CGFloat = 140
    while stripe < 230 {
        ctx.setFillColor(rgb(0x9C9C9C)); ctx.fill(CGRect(x: 120, y: stripe, width: 784, height: 5))
        ctx.setFillColor(rgb(0xFFFFFF)); ctx.fill(CGRect(x: 120, y: stripe + 5, width: 784, height: 4))
        stripe += 16
    }
    ctx.setFillColor(rgb(0xEEEEEE)); ctx.fill(CGRect(x: 196, y: 130, width: 92, height: 110))
    ctx.setStrokeColor(rgb(0x555555)); ctx.setLineWidth(6); ctx.stroke(CGRect(x: 214, y: 156, width: 56, height: 56))
    ctx.setFillColor(rgb(0x7A7A7A)); ctx.fill(CGRect(x: 0, y: 250, width: 1024, height: 5))
case "window":
    // A modern Mac window behind the controller, inactive grey controls.
    let window = CGPath(roundedRect: CGRect(x: 170, y: 220, width: 684, height: 560), cornerWidth: 52, cornerHeight: 52, transform: nil)
    ctx.saveGState(); ctx.setShadow(offset: CGSize(width: 0, height: 20), blur: 40, color: rgb(0, 0.6))
    ctx.addPath(window); ctx.setFillColor(rgb(0x2E3442)); ctx.fillPath(); ctx.restoreGState()
    fill(window, [0x3A4152, 0x232835], from: p(512, 220), to: p(512, 780))
    ctx.setFillColor(rgb(0x1A1E27)); ctx.fill(CGRect(x: 170, y: 300, width: 684, height: 3))
    for i in 0..<3 { ctx.addEllipse(in: CGRect(x: 208 + CGFloat(i) * 48, y: 246, width: 30, height: 30)) }
    ctx.setFillColor(rgb(0x5C6475)); ctx.fillPath()
default: break
}
ctx.restoreGState()

// The controller body, around its own centre.
let body = CGMutablePath()
body.move(to: p(-170, -128)); body.addLine(to: p(170, -128))
body.addCurve(to: p(262, -52), control1: p(228, -128), control2: p(252, -96))
body.addCurve(to: p(288, 112), control1: p(276, 8), control2: p(296, 70))
body.addCurve(to: p(214, 158), control1: p(284, 152), control2: p(246, 166))
body.addCurve(to: p(132, 80), control1: p(184, 150), control2: p(164, 100))
body.addCurve(to: p(84, 58), control1: p(116, 66), control2: p(104, 58))
body.addLine(to: p(-84, 58))
body.addCurve(to: p(-132, 80), control1: p(-104, 58), control2: p(-116, 66))
body.addCurve(to: p(-214, 158), control1: p(-164, 100), control2: p(-184, 150))
body.addCurve(to: p(-288, 112), control1: p(-246, 166), control2: p(-284, 152))
body.addCurve(to: p(-262, -52), control1: p(-296, 70), control2: p(-276, 8))
body.addCurve(to: p(-170, -128), control1: p(-252, -96), control2: p(-228, -128))
body.closeSubpath()

// The ⌘ in the D-pad's place: four lines on a square, each pair joined by a
// three-quarter loop at the corner (each loop tangent to both lines).
let command = CGMutablePath()
let cx: CGFloat = -136, cy: CGFloat = -30, h: CGFloat = 16, r: CGFloat = 18
for sign in [CGFloat(-1), 1] {
    command.move(to: p(cx + sign * h, cy - h - r)); command.addLine(to: p(cx + sign * h, cy + h + r))
    command.move(to: p(cx - h - r, cy + sign * h)); command.addLine(to: p(cx + h + r, cy + sign * h))
}
for (sx, sy) in [(1, 1), (1, -1), (-1, 1), (-1, -1)] as [(CGFloat, CGFloat)] {
    let c = p(cx + sx * (h + r), cy + sy * (h + r))
    let inward = atan2(-sy, -sx)
    command.move(to: p(c.x + r * cos(inward + .pi / 4), c.y + r * sin(inward + .pi / 4)))
    command.addArc(center: c, radius: r, startAngle: inward + .pi / 4, endAngle: inward + 7 * .pi / 4, clockwise: false)
}
let commandCut = command.copy(strokingWithWidth: 15, lineCap: .round, lineJoin: .round, miterLimit: 4).normalized()

// Face buttons.
let buttons = CGMutablePath()
for (bx, by) in [(138, -68), (178, -28), (138, 12), (98, -28)] as [(CGFloat, CGFloat)] {
    buttons.addEllipse(in: CGRect(x: bx - 20, y: by - 20, width: 40, height: 40))
}

var place = CGAffineTransform(translationX: 512, y: 520).scaledBy(x: 1.12, y: 1.12)
let pad = body.copy(using: &place)!
let cmd = commandCut.copy(using: &place)!
let face = buttons.copy(using: &place)!

// Milled aluminium: a soft cast shadow, a brushed gradient, a diamond-cut edge.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: 22), blur: 36, color: rgb(0, 0.7))
ctx.addPath(pad); ctx.setFillColor(rgb(0xC8C8CC)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState(); ctx.addPath(pad); ctx.clip()
ctx.drawLinearGradient(grad([rgb(0xFBFCFD), rgb(0xDEDEE1), rgb(0xABABB1), rgb(0xCBCBCF)], [0, 0.35, 0.8, 1]),
                       start: p(512, 370), end: p(512, 700), options: extend)
// Brushing: faint horizontal grain, the material's own texture.
var y: CGFloat = 360
while y < 720 {
    ctx.setStrokeColor(rgb(0xFFFFFF, Int(y) % 12 == 0 ? 0.10 : 0.05)); ctx.setLineWidth(1.2)
    ctx.move(to: p(170, y)); ctx.addLine(to: p(854, y)); ctx.strokePath()
    y += 5
}
ctx.restoreGState()
ctx.saveGState(); ctx.addPath(pad); ctx.setLineWidth(6); ctx.replacePathWithStrokedPath(); ctx.clip()
ctx.drawLinearGradient(grad([rgb(0xFFFFFF, 0.95), rgb(0xFFFFFF, 0.2), rgb(0x5E5E66, 0.8)], [0, 0.5, 1]),
                       start: p(512, 370), end: p(512, 700), options: extend)
ctx.restoreGState()

// Machined recesses (⌘ and the buttons): dark anodised floor, lit lower lip.
func recess(_ path: CGPath) {
    ctx.saveGState(); ctx.addPath(path); ctx.clip()
    ctx.drawLinearGradient(grad([rgb(0x0C0C0E), rgb(0x2E2E33)], [0, 1]),
                           start: path.boundingBox.origin, end: p(path.boundingBox.minX, path.boundingBox.maxY), options: extend)
    ctx.restoreGState()
    ctx.saveGState(); ctx.addPath(path); ctx.clip()
    ctx.setShadow(offset: CGSize(width: 0, height: 4), blur: 5, color: rgb(0, 0.85))
    ctx.addRect(path.boundingBox.insetBy(dx: -40, dy: -40)); ctx.addPath(path)
    ctx.setFillColor(rgb(0)); ctx.fillPath(using: .evenOdd)
    ctx.restoreGState()
}
recess(cmd)
recess(face)

ctx.addPath(squircle); ctx.setLineWidth(2); ctx.setStrokeColor(rgb(0xFFFFFF, 0.1)); ctx.strokePath()

let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, "public.png" as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dest)
