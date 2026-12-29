import CoreGraphics

/// One drawable part of a glyph. The role decides how the part renders in each `IconStyle`.
///
/// | Role   | Outline style          | Filled style                    |
/// |--------|------------------------|---------------------------------|
/// | body   | stroked                | filled                          |
/// | stroke | stroked                | stroked                         |
/// | detail | stroked                | stroked as a knock-out (clear)  |
/// | hole   | filled                 | filled as a knock-out (clear)   |
/// | solid  | filled                 | filled                          |
nonisolated struct IconElement: @unchecked Sendable {
    enum Role: Sendable { case body, stroke, detail, hole, solid }
    let role: Role
    let path: CGPath
}

/// A vector glyph drawn on a 24 × 24 unit grid (origin top-left, y pointing down).
nonisolated struct IconGlyph: @unchecked Sendable {
    /// The grid size every glyph is designed on.
    static let gridSize: CGFloat = 24
    /// Stroke width in grid units (≈1.2 pt at 18 pt menu bar size).
    static let lineWidth: CGFloat = 1.6

    let name: String
    let elements: [IconElement]
}

/// Collects elements for a glyph. Used through `glyph(_:_:)`.
struct GlyphBuilder {
    fileprivate(set) var elements: [IconElement] = []

    /// A primary silhouette. Multiple paths are unioned so outlines don't cross each other.
    mutating func body(_ paths: CGPath...) {
        guard var merged = paths.first else { return }
        for path in paths.dropFirst() {
            merged = merged.union(path)
        }
        elements.append(IconElement(role: .body, path: merged))
    }

    mutating func stroke(_ path: CGPath) { elements.append(IconElement(role: .stroke, path: path)) }
    mutating func detail(_ path: CGPath) { elements.append(IconElement(role: .detail, path: path)) }
    mutating func hole(_ path: CGPath) { elements.append(IconElement(role: .hole, path: path)) }
    mutating func solid(_ path: CGPath) { elements.append(IconElement(role: .solid, path: path)) }
}

/// Builds a named glyph.
func glyph(_ name: String, _ build: (inout GlyphBuilder) -> Void) -> IconGlyph {
    var builder = GlyphBuilder()
    build(&builder)
    return IconGlyph(name: name, elements: builder.elements)
}

/// Small path vocabulary used to author glyphs in grid units.
nonisolated enum GridPath {
    static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, r: CGFloat = 0) -> CGPath {
        let radius = min(r, w / 2, h / 2)
        return CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h),
                      cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2), transform: nil)
    }

    static func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x, y: y, width: w, height: h), transform: nil)
    }

    /// An open polyline through the given (x, y) pairs.
    static func line(_ points: (CGFloat, CGFloat)...) -> CGPath {
        let path = CGMutablePath()
        for (index, point) in points.enumerated() {
            let p = CGPoint(x: point.0, y: point.1)
            if index == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        return path
    }

    /// A cubic Bézier segment.
    static func curve(_ from: (CGFloat, CGFloat), _ c1: (CGFloat, CGFloat),
                      _ c2: (CGFloat, CGFloat), _ to: (CGFloat, CGFloat)) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: from.0, y: from.1))
        path.addCurve(to: CGPoint(x: to.0, y: to.1),
                      control1: CGPoint(x: c1.0, y: c1.1),
                      control2: CGPoint(x: c2.0, y: c2.1))
        return path
    }

    /// A quadratic Bézier segment.
    static func quad(_ from: (CGFloat, CGFloat), _ control: (CGFloat, CGFloat), _ to: (CGFloat, CGFloat)) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: from.0, y: from.1))
        path.addQuadCurve(to: CGPoint(x: to.0, y: to.1), control: CGPoint(x: control.0, y: control.1))
        return path
    }

    /// Free-form path authoring.
    static func path(_ build: (CGMutablePath) -> Void) -> CGPath {
        let path = CGMutablePath()
        build(path)
        return path
    }
}

nonisolated extension CGMutablePath {
    func move(_ x: CGFloat, _ y: CGFloat) { move(to: CGPoint(x: x, y: y)) }
    func line(_ x: CGFloat, _ y: CGFloat) { addLine(to: CGPoint(x: x, y: y)) }
    func quad(_ cx: CGFloat, _ cy: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
    }
}
