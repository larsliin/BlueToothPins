// Renders the DMG installer window background.
// Usage: swift background.swift <output.png> <app name> <version>
//
// Canvas is 600x400 points rendered @2x. The layout matches make-installer.sh:
// app icon centered at (150, 190) and the Applications link at (450, 190),
// measured from the top-left of the Finder window.
import AppKit

let args = CommandLine.arguments
guard args.count == 4 else {
    FileHandle.standardError.write("usage: background.swift <output.png> <app name> <version>\n".data(using: .utf8)!)
    exit(64)
}
let outputPath = args[1], appName = args[2], version = args[3]

let size = NSSize(width: 600, height: 400)
let scale: CGFloat = 2
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = size
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Soft vertical gradient.
NSGradient(colors: [NSColor(calibratedRed: 0.97, green: 0.98, blue: 1.0, alpha: 1),
                    NSColor(calibratedRed: 0.86, green: 0.90, blue: 0.97, alpha: 1)])!
    .draw(in: NSRect(origin: .zero, size: size), angle: -90)

func draw(_ text: String, font: NSFont, color: NSColor, y: CGFloat) {
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: para]
    NSAttributedString(string: text, attributes: attrs).draw(in: NSRect(x: 0, y: y, width: size.width, height: 40))
}
draw(appName, font: .systemFont(ofSize: 26, weight: .semibold), color: NSColor(calibratedWhite: 0.15, alpha: 1), y: 330)
draw("Drag \(appName) to the Applications folder to install", font: .systemFont(ofSize: 13),
     color: NSColor(calibratedWhite: 0.40, alpha: 1), y: 300)

// Arrow between the icon slots: a gentle arc with an open, rounded chevron head aligned to the
// curve's end tangent. The color is opaque on purpose: translucent strokes darken where they overlap.
NSColor(calibratedRed: 0.52, green: 0.64, blue: 0.84, alpha: 1).setStroke()
let start = NSPoint(x: 238, y: 222), end = NSPoint(x: 362, y: 222), control = NSPoint(x: 300, y: 258)
let arc = NSBezierPath()
arc.lineWidth = 4
arc.lineCapStyle = .round
arc.move(to: start)
// Quadratic curve expressed as a cubic.
arc.curve(to: end,
          controlPoint1: NSPoint(x: (start.x + 2 * control.x) / 3, y: (start.y + 2 * control.y) / 3),
          controlPoint2: NSPoint(x: (end.x + 2 * control.x) / 3, y: (end.y + 2 * control.y) / 3))
arc.stroke()
let angle = atan2(end.y - control.y, end.x - control.x)
let headLength: CGFloat = 15, spread: CGFloat = .pi / 5
let head = NSBezierPath()
head.lineWidth = 4
head.lineCapStyle = .round
head.lineJoinStyle = .round
head.move(to: NSPoint(x: end.x - headLength * cos(angle - spread), y: end.y - headLength * sin(angle - spread)))
head.line(to: end)
head.line(to: NSPoint(x: end.x - headLength * cos(angle + spread), y: end.y - headLength * sin(angle + spread)))
head.stroke()

draw("Version \(version)", font: .systemFont(ofSize: 11), color: NSColor(calibratedWhite: 0.5, alpha: 1), y: 0)

NSGraphicsContext.restoreGraphicsState()
try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outputPath))
