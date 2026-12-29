import CoreGraphics

private typealias P = GridPath

// MARK: - Phones & tablets (4)

enum PhoneIcons {
    static let all: [IconGlyph] = [
        glyph("Modern Phone") { g in
            g.body(P.rect(7, 2.5, 10, 19, r: 2.6))
            g.hole(P.rect(10.4, 4.6, 3.2, 1.2, r: 0.6))
        },
        glyph("Classic Phone") { g in
            g.body(P.rect(6.5, 2.5, 11, 19, r: 2.4))
            g.detail(P.line((6.5, 5.6), (17.5, 5.6)))
            g.detail(P.line((6.5, 17.6), (17.5, 17.6)))
            g.hole(P.circle(12, 19.6, 0.9))
        },
        glyph("Tablet") { g in
            g.body(P.rect(4.5, 2.5, 15, 19, r: 2.5))
            g.hole(P.circle(12, 4.5, 0.7))
        },
        glyph("Tablet Landscape") { g in
            g.body(P.rect(2, 5, 20, 14, r: 2.5))
            g.hole(P.circle(4, 12, 0.7))
        },
    ]
}
