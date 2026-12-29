// Source of the BlueToothPins app icon. Usage: swift icon.swift <output-1024.png>
// Run make-app-icon.sh to regenerate every size in Assets.xcassets/AppIcon.appiconset.
// The Bluetooth rune is drawn by hand: SF Symbols must not be used in app icons.
import AppKit

// Renders the BlueToothPins app icon at 1024x1024 following the macOS icon grid
// (824pt rounded-rect body centered in a 1024 canvas, with a soft drop shadow).
// The foreground (rune + pushpin) is composed on its own layer so a transparent gap can be
// cut around the pin wherever it overlaps the rune.
let canvas = 1024
let size = CGFloat(canvas)
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func makeContext() -> CGContext {
    let c = CGContext(data: nil, width: canvas, height: canvas, bitsPerComponent: 8, bytesPerRow: 0,
                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setShouldAntialias(true)
    c.interpolationQuality = .high
    return c
}

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}

// MARK: - Layout

// The rune and pin are positioned as one group whose visual center sits on the canvas center.
let runeCenter = CGPoint(x: 432, y: 540)
let runeHalfHeight: CGFloat = 240     // spine runs from center - h to center + h
let runeArmWidth: CGFloat = 124       // horizontal reach of the arrowheads/tails from the spine
let runeStroke: CGFloat = 60

let pinTip = CGPoint(x: 536, y: 240)  // where the needle point lands (overlapping the rune's lower arrow)
let pinAngle: CGFloat = -38           // degrees; head leans to the upper right
let pinScale: CGFloat = 1.12
let gap: CGFloat = 20                 // transparent border cut around the pin

// MARK: - Background

let ctx = makeContext()
let body = CGRect(x: 100, y: 100, width: 824, height: 824)
let bodyPath = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)

// Drop shadow under the body.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 30, color: rgb(0, 0, 0, 0.32))
ctx.addPath(bodyPath)
ctx.setFillColor(rgb(0.05, 0.35, 0.85))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(bodyPath)
ctx.clip()
// Body gradient: bright azure at the top to deep blue at the bottom.
let bodyGradient = CGGradient(colorsSpace: space,
                              colors: [rgb(0.36, 0.73, 1.00), rgb(0.12, 0.50, 0.98), rgb(0.03, 0.28, 0.80)] as CFArray,
                              locations: [0, 0.5, 1])!
ctx.drawLinearGradient(bodyGradient, start: CGPoint(x: 0, y: body.maxY), end: CGPoint(x: 0, y: body.minY), options: [])
// Soft radial glow behind the glyphs for depth.
let glow = CGGradient(colorsSpace: space, colors: [rgb(1, 1, 1, 0.16), rgb(1, 1, 1, 0)] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 600), startRadius: 0,
                       endCenter: CGPoint(x: 512, y: 600), endRadius: 460, options: [])
ctx.restoreGState()

// Thin inner rim highlight along the top edge.
ctx.saveGState()
ctx.addPath(bodyPath)
ctx.clip()
ctx.addPath(bodyPath)
ctx.setLineWidth(6)
let rim = CGGradient(colorsSpace: space, colors: [rgb(1, 1, 1, 0.45), rgb(1, 1, 1, 0)] as CFArray, locations: [0, 0.5])!
ctx.replacePathWithStrokedPath()
ctx.clip()
ctx.drawLinearGradient(rim, start: CGPoint(x: 0, y: body.maxY), end: CGPoint(x: 0, y: body.minY), options: [])
ctx.restoreGState()

// MARK: - Foreground layer

let fg = makeContext()

// Bluetooth rune as a single stroked polyline with round joins and caps.
let rune = CGMutablePath()
let cx = runeCenter.x, cy = runeCenter.y, h = runeHalfHeight, w = runeArmWidth
rune.move(to: CGPoint(x: cx - w, y: cy - h / 2))       // lower-left tail
rune.addLine(to: CGPoint(x: cx + w, y: cy + h / 2))    // up to upper-right arrow
rune.addLine(to: CGPoint(x: cx, y: cy + h))            // top point
rune.addLine(to: CGPoint(x: cx, y: cy - h))            // spine down to bottom point
rune.addLine(to: CGPoint(x: cx + w, y: cy - h / 2))    // lower-right arrow
rune.addLine(to: CGPoint(x: cx - w, y: cy + h / 2))    // up to upper-left tail
fg.addPath(rune)
fg.setLineWidth(runeStroke)
fg.setLineJoin(.round)
fg.setLineCap(.round)
fg.setStrokeColor(rgb(1, 1, 1))
fg.strokePath()

// Pushpin, authored upright with the needle tip at the origin, then rotated into place.
// Parts (bottom to top): needle, collar disc, waisted body, rounded head.
func pinParts() -> [CGPath] {
    let needle = CGMutablePath()
    needle.move(to: CGPoint(x: 0, y: 0))
    needle.addLine(to: CGPoint(x: 11, y: 30))
    needle.addLine(to: CGPoint(x: 11, y: 130))
    needle.addLine(to: CGPoint(x: -11, y: 130))
    needle.addLine(to: CGPoint(x: -11, y: 30))
    needle.closeSubpath()

    let collar = CGPath(roundedRect: CGRect(x: -92, y: 118, width: 184, height: 40),
                        cornerWidth: 20, cornerHeight: 20, transform: nil)

    let waist = CGMutablePath()
    waist.move(to: CGPoint(x: -52, y: 150))
    waist.addCurve(to: CGPoint(x: -36, y: 250), control1: CGPoint(x: -30, y: 185), control2: CGPoint(x: -30, y: 220))
    waist.addLine(to: CGPoint(x: 36, y: 250))
    waist.addCurve(to: CGPoint(x: 52, y: 150), control1: CGPoint(x: 30, y: 220), control2: CGPoint(x: 30, y: 185))
    waist.closeSubpath()

    let head = CGPath(roundedRect: CGRect(x: -72, y: 236, width: 144, height: 60),
                      cornerWidth: 30, cornerHeight: 30, transform: nil)
    return [needle, collar, waist, head]
}

var pinTransform = CGAffineTransform(translationX: pinTip.x, y: pinTip.y)
    .rotated(by: pinAngle * .pi / 180)
    .scaledBy(x: pinScale, y: pinScale)
// Parts are kept separate: merged into one path, their opposite windings would punch holes.
let pinPaths = pinParts().map { $0.copy(using: &pinTransform)! }

// Cut the transparent border: clear the pin silhouette grown by `gap` out of the rune.
fg.saveGState()
fg.setBlendMode(.clear)
fg.setLineWidth(gap * 2)
fg.setLineJoin(.round)
fg.setLineCap(.round)
for part in pinPaths {
    fg.addPath(part)
    fg.drawPath(using: .fillStroke)
}
fg.restoreGState()

// Draw the pin itself.
fg.setFillColor(rgb(1, 1, 1))
for part in pinPaths {
    fg.addPath(part)
    fg.fillPath()
}

// Composite the foreground with a soft shadow.
let fgImage = fg.makeImage()!
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: rgb(0, 0.08, 0.3, 0.30))
ctx.draw(fgImage, in: CGRect(x: 0, y: 0, width: size, height: size))
ctx.restoreGState()

// MARK: - Output

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
