import AppKit

/// Renders device icons into resolution-independent template `NSImage`s.
///
/// Images use a drawing handler, so AppKit redraws them at whatever backing scale the
/// destination needs (Retina included). They are template images, so the menu bar and
/// SwiftUI tint them automatically for light, dark and highlighted appearances.
enum IconRenderer {
    private static var cache: [String: NSImage] = [:]

    /// - Parameters:
    ///   - icon: Icon to draw.
    ///   - style: Filled (used for device icons) or outline (the app's own menu bar icon).
    ///   - size: Point size of the square image.
    ///   - badge: Draws a small dot in the bottom-right corner, marking the active sound output.
    ///   - symbolPointSize: Point size for the SF Symbol of filled icons. Defaults to a size
    ///     proportional to `size`; the menu bar passes a larger value to match system extras.
    static func image(for icon: DeviceIcon, style: IconStyle, size: CGFloat, badge: Bool = false,
                      symbolPointSize: CGFloat? = nil) -> NSImage {
        let icon = icon.clamped
        let pointSize = symbolPointSize ?? (size * 0.62).rounded()
        let key = "\(icon.category.rawValue)-\(icon.variant)-\(style.rawValue)-\(size)-\(pointSize)-\(badge)"
        if let cached = cache[key] { return cached }

        // Filled icons use the same SF Symbols as the menu bar panel, so every part of the app
        // shows identical, system-style icons. The outline style and missing symbols fall back
        // to the app's vector glyphs.
        let glyph = IconLibrary.glyph(for: icon)
        let symbol = style == .filled ? symbolImage(for: icon, pointSize: pointSize) : nil
        let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { @Sendable rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            if let symbol {
                drawSymbol(symbol.image, badge: badge, in: rect, context: context)
            } else {
                draw(glyph, style: style, badge: badge, in: rect, context: context)
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "\(icon.category.displayName) – \(glyph.name)"
        cache[key] = image
        return image
    }

    /// The app's own menu bar icon: a Bluetooth rune with a tilted pushpin beside it, echoing
    /// the app icon. Simplified for menu bar size: the pin sits clear of the rune (instead of
    /// overlapping it like the app icon) so both shapes stay crisp at 18 pt. Template image.
    static let appStatusIcon: NSImage = {
        let image = NSImage(size: NSSize(width: 22, height: 18), flipped: false) { @Sendable _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            drawAppStatusIcon(context)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "BlueToothPins"
        return image
    }()

    /// Draws the app status icon in a 22 × 18 pt, y-up context.
    nonisolated private static func drawAppStatusIcon(_ context: CGContext) {
        inTransparencyLayer(context) {
            context.setFillColor(CGColor.black)
            context.setStrokeColor(CGColor.black)

            // Bluetooth rune as one stroked polyline, spine centered vertically.
            let cx: CGFloat = 6.6, cy: CGFloat = 9, h: CGFloat = 6.5, w: CGFloat = 3.1
            let rune = CGMutablePath()
            rune.move(to: CGPoint(x: cx - w, y: cy - h / 2))     // lower-left tail
            rune.addLine(to: CGPoint(x: cx + w, y: cy + h / 2))  // upper-right arrow
            rune.addLine(to: CGPoint(x: cx, y: cy + h))          // top point
            rune.addLine(to: CGPoint(x: cx, y: cy - h))          // spine down
            rune.addLine(to: CGPoint(x: cx + w, y: cy - h / 2))  // lower-right arrow
            rune.addLine(to: CGPoint(x: cx - w, y: cy + h / 2))  // upper-left tail
            context.addPath(rune)
            context.setLineWidth(1.1)  // matches the system Bluetooth menu bar icon
            context.setLineJoin(.round)
            context.setLineCap(.round)
            context.strokePath()

            // Pushpin authored upright with the needle tip at the origin, then tilted so the
            // head leans to the upper right. Parts: needle, collar, waisted body, head.
            let needle = CGMutablePath()
            needle.move(to: .zero)
            needle.addLine(to: CGPoint(x: 0.45, y: 1.2))
            needle.addLine(to: CGPoint(x: 0.45, y: 3.4))
            needle.addLine(to: CGPoint(x: -0.45, y: 3.4))
            needle.addLine(to: CGPoint(x: -0.45, y: 1.2))
            needle.closeSubpath()
            let collar = CGPath(roundedRect: CGRect(x: -2.8, y: 3.1, width: 5.6, height: 1.2),
                                cornerWidth: 0.6, cornerHeight: 0.6, transform: nil)
            let waist = CGMutablePath()
            waist.move(to: CGPoint(x: -1.4, y: 4.2))
            waist.addCurve(to: CGPoint(x: -1, y: 7), control1: CGPoint(x: -0.8, y: 5.2), control2: CGPoint(x: -0.8, y: 6.2))
            waist.addLine(to: CGPoint(x: 1, y: 7))
            waist.addCurve(to: CGPoint(x: 1.4, y: 4.2), control1: CGPoint(x: 0.8, y: 6.2), control2: CGPoint(x: 0.8, y: 5.2))
            waist.closeSubpath()
            let head = CGPath(roundedRect: CGRect(x: -2.2, y: 6.7, width: 4.4, height: 1.4),
                              cornerWidth: 0.7, cornerHeight: 0.7, transform: nil)

            var transform = CGAffineTransform(translationX: 11.6, y: 2)
                .rotated(by: -38 * .pi / 180)
                .scaledBy(x: 1.15, y: 1.15)
            // Kept as separate paths: merged, their opposite windings would punch holes.
            for part in [needle, collar, waist, head] {
                guard let path = part.copy(using: &transform) else { continue }
                fill(path, in: context)
            }
        }
    }

    /// Wraps a symbol image so it can be captured by the image's drawing handler.
    private struct SymbolBox: @unchecked Sendable {
        let image: NSImage
    }

    /// The icon's SF Symbol configured at `pointSize`, or `nil` if unavailable.
    private static func symbolImage(for icon: DeviceIcon, pointSize: CGFloat) -> SymbolBox? {
        // Monochrome so multi-layer symbols (e.g. AirPods Max, HomePod) draw as one solid color
        // instead of mixing in lighter grey layers.
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .medium)
            .applying(.preferringMonochrome())
        guard let name = icon.systemSymbolName,
              let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(config) else { return nil }
        return SymbolBox(image: image)
    }

    // MARK: Drawing (into flipped, y-down contexts)

    /// Draws a vector glyph.
    nonisolated private static func draw(_ glyph: IconGlyph, style: IconStyle, badge: Bool,
                                         in rect: CGRect, context: CGContext) {
        inTransparencyLayer(context) {
            inGrid(rect, context) {
                context.setLineWidth(IconGlyph.lineWidth)
                context.setLineCap(.round)
                context.setLineJoin(.round)
                context.setStrokeColor(CGColor.black)

                for element in glyph.elements {
                    switch (element.role, style) {
                    case (.body, .outline), (.stroke, _), (.detail, .outline):
                        stroke(element.path, in: context)
                    case (.body, .filled), (.hole, .outline), (.solid, _):
                        fill(element.path, in: context)
                    case (.detail, .filled):
                        knockOut(context) { stroke(element.path, in: context) }
                    case (.hole, .filled):
                        knockOut(context) { fill(element.path, in: context) }
                    }
                }
                if badge { drawBadge(context) }
            }
        }
    }

    /// Draws a symbol centered in `rect`, scaled down if needed so wide symbols (e.g. a stereo
    /// pair) still fit, plus the optional badge.
    nonisolated private static func drawSymbol(_ symbol: NSImage, badge: Bool, in rect: CGRect, context: CGContext) {
        inTransparencyLayer(context) {
            let maxSide = min(rect.width, rect.height) * 0.92
            let natural = symbol.size
            let fit = min(1, maxSide / max(natural.width, 1), maxSide / max(natural.height, 1))
            let drawSize = CGSize(width: natural.width * fit, height: natural.height * fit)
            symbol.draw(in: CGRect(x: rect.midX - drawSize.width / 2, y: rect.midY - drawSize.height / 2,
                                   width: drawSize.width, height: drawSize.height))
            if badge {
                inGrid(rect, context) { drawBadge(context) }
            }
        }
    }

    /// The "active sound output" dot, in grid units, with a knocked-out ring around it.
    nonisolated private static func drawBadge(_ context: CGContext) {
        knockOut(context) { fill(GridPath.circle(20.5, 20.5, 3.7), in: context) }
        fill(GridPath.circle(20.5, 20.5, 2.5), in: context)
    }

    // MARK: Helpers

    /// Knock-outs use the `.clear` blend mode. A transparency layer confines them to the icon
    /// so they never punch through whatever the image is drawn on top of.
    nonisolated private static func inTransparencyLayer(_ context: CGContext, _ body: () -> Void) {
        context.saveGState()
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        body()
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// Runs `body` with the context mapped to the 24 × 24 glyph grid spanning `rect`.
    nonisolated private static func inGrid(_ rect: CGRect, _ context: CGContext, _ body: () -> Void) {
        context.saveGState()
        let scale = min(rect.width, rect.height) / IconGlyph.gridSize
        context.translateBy(x: rect.minX, y: rect.minY)
        context.scaleBy(x: scale, y: scale)
        context.setFillColor(CGColor.black)
        body()
        context.restoreGState()
    }

    nonisolated private static func knockOut(_ context: CGContext, _ body: () -> Void) {
        context.setBlendMode(.clear)
        body()
        context.setBlendMode(.normal)
    }

    nonisolated private static func stroke(_ path: CGPath, in context: CGContext) {
        context.addPath(path)
        context.strokePath()
    }

    nonisolated private static func fill(_ path: CGPath, in context: CGContext) {
        context.addPath(path)
        context.fillPath()
    }
}
