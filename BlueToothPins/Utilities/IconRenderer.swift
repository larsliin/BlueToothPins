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
