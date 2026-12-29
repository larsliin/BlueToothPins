import CoreGraphics

private typealias P = GridPath

// MARK: - Keyboards (6)

enum KeyboardIcons {
    static let all: [IconGlyph] = [
        glyph("Full Keyboard") { g in
            g.body(P.rect(1.5, 6, 21, 12, r: 2.5))
            for x in [4.5, 7.5, 10.5, 13.5, 16.5, 19.5] as [CGFloat] {
                g.hole(P.rect(x - 0.9, 8.2, 1.8, 1.6, r: 0.4))
            }
            for x in [6.0, 9.0, 12.0, 15.0, 18.0] as [CGFloat] {
                g.hole(P.rect(x - 0.9, 11.2, 1.8, 1.6, r: 0.4))
            }
            g.hole(P.rect(7, 14.2, 10, 1.6, r: 0.8))
        },
        glyph("Compact") { g in
            g.body(P.rect(2, 8, 20, 9, r: 2))
            for x in [5.0, 8.5, 12.0, 15.5, 19.0] as [CGFloat] {
                g.hole(P.rect(x - 1, 10.2, 2, 1.5, r: 0.4))
            }
            g.hole(P.rect(4, 13.4, 2, 1.5, r: 0.4))
            g.hole(P.rect(7.5, 13.4, 9, 1.5, r: 0.75))
            g.hole(P.rect(18, 13.4, 2, 1.5, r: 0.4))
        },
        glyph("With Numpad") { g in
            g.body(P.rect(1.5, 7, 14, 11, r: 2))
            g.body(P.rect(17.5, 7, 5, 11, r: 1.8))
            for y in [9.2, 12.2] as [CGFloat] {
                for x in [4.0, 6.75, 9.5, 12.25] as [CGFloat] {
                    g.hole(P.rect(x - 0.8, y, 1.6, 1.4, r: 0.4))
                }
            }
            g.hole(P.rect(5, 15, 7, 1.5, r: 0.75))
            for y in [9.2, 12.2, 15.2] as [CGFloat] {
                g.hole(P.rect(18.9, y, 2.2, 1.4, r: 0.4))
            }
        },
        glyph("Split Ergonomic") { g in
            // Two separate halves, each with two key rows and half a space bar.
            for (left, keys) in [(1.5, [3.8, 6.25, 8.7]), (13, [15.3, 17.75, 20.2])] as [(CGFloat, [CGFloat])] {
                g.body(P.rect(left, 7.5, 9.5, 9.5, r: 2))
                for y in [9.6, 12.2] as [CGFloat] {
                    for x in keys {
                        g.hole(P.rect(x - 0.8, y, 1.6, 1.5, r: 0.4))
                    }
                }
                g.hole(P.rect(left + 2.5, 14.8, 4.5, 1.4, r: 0.7))
            }
        },
        glyph("Folio") { g in
            // A tablet standing behind its keyboard case.
            g.body(P.rect(5, 2, 14, 10.5, r: 1.6))
            g.body(P.rect(2, 14, 20, 7.5, r: 1.8))
            for x in [4.5, 7.5, 10.5, 13.5, 16.5, 19.5] as [CGFloat] {
                g.hole(P.rect(x - 0.9, 15.8, 1.8, 1.5, r: 0.4))
            }
            g.hole(P.rect(7, 18.6, 10, 1.5, r: 0.75))
        },
        glyph("Command Key") { g in
            // A single key cap with the ⌘ symbol.
            g.body(P.rect(3, 3, 18, 18, r: 4.5))
            g.detail(P.rect(9.2, 9.2, 5.6, 5.6))
            for (x, y) in [(9.2, 9.2), (14.8, 9.2), (9.2, 14.8), (14.8, 14.8)] as [(CGFloat, CGFloat)] {
                g.detail(P.circle(x, y, 1.9))
            }
        },
    ]
}

// MARK: - Mice (3)

enum MouseIcons {
    static let all: [IconGlyph] = [
        glyph("Classic Mouse") { g in
            g.body(P.rect(6.5, 3, 11, 18, r: 5.5))
            g.detail(P.line((12, 3), (12, 10)))
            g.detail(P.line((6.5, 10), (17.5, 10)))
        },
        glyph("Slim Mouse") { g in
            g.body(P.rect(7, 3, 10, 18, r: 5))
            g.detail(P.line((12, 5.8), (12, 8.8)))
        },
        glyph("Gaming Mouse") { g in
            g.body(P.rect(5.5, 3, 13, 18, r: 5.5))
            g.hole(P.rect(11, 5, 2, 4, r: 1))
            g.detail(P.line((5.5, 11), (18.5, 11)))
            g.hole(P.rect(6.8, 12.3, 1.5, 2.2, r: 0.6))
            g.hole(P.rect(6.8, 14.9, 1.5, 2.2, r: 0.6))
        },
    ]
}

// MARK: - Game controllers (3)

enum ControllerIcons {
    static let all: [IconGlyph] = [
        glyph("Gamepad") { g in
            g.body(P.rect(2, 6.5, 20, 9.5, r: 4.75),
                   P.circle(6.5, 15.5, 3.6),
                   P.circle(17.5, 15.5, 3.6))
            g.detail(P.line((5, 11), (9, 11)))
            g.detail(P.line((7, 9), (7, 13)))
            g.hole(P.circle(15.8, 12.2, 1.0))
            g.hole(P.circle(18.2, 9.8, 1.0))
        },
        glyph("Retro Pad") { g in
            g.body(P.rect(1.5, 7.5, 21, 9, r: 2.5))
            g.detail(P.line((4, 12), (8, 12)))
            g.detail(P.line((6, 10), (6, 14)))
            g.detail(P.line((10.2, 12.5), (11.2, 12.5)))
            g.detail(P.line((12.8, 12.5), (13.8, 12.5)))
            g.hole(P.circle(16.2, 13, 1.1))
            g.hole(P.circle(19, 11, 1.1))
        },
        glyph("Arcade Stick") { g in
            g.stroke(P.line((12, 14.5), (12, 8.5)))
            g.body(P.circle(12, 6.5, 3))
            g.body(P.rect(3.5, 14.5, 17, 6.5, r: 2))
            g.hole(P.circle(7, 17.75, 1.1))
            g.hole(P.circle(17, 17.75, 1.1))
        },
    ]
}

// MARK: - Generic Bluetooth devices (7)

enum GenericIcons {
    static let all: [IconGlyph] = [
        glyph("Badge") { g in
            g.body(P.rect(3, 3, 18, 18, r: 5))
            g.detail(P.line((8.5, 8.75), (15.5, 15.25), (12, 18.5), (12, 5.5), (15.5, 8.75), (8.5, 15.25)))
        },
        glyph("Round") { g in
            g.body(P.circle(12, 12, 9.5))
            g.detail(P.line((8.75, 9), (15, 14.75), (12, 17.5), (12, 6.5), (15, 9.25), (8.75, 15)))
        },
        glyph("Wireless Device") { g in
            g.stroke(P.quad((6.5, 6.2), (12, 0.8), (17.5, 6.2)))
            g.stroke(P.quad((9, 7.8), (12, 5), (15, 7.8)))
            g.body(P.rect(6.5, 10, 11, 11.5, r: 3))
            g.hole(P.circle(12, 15.75, 1.4))
        },
        glyph("Watch") { g in
            g.body(P.rect(8.5, 1.5, 7, 21, r: 2), P.rect(6.5, 5.5, 11, 13, r: 3), P.rect(17, 9.5, 1.8, 3, r: 0.8))
            g.detail(P.rect(8.7, 7.7, 6.6, 8.6, r: 1.6))
        },
        glyph("Tracker") { g in
            g.body(P.circle(12, 12, 9))
            g.detail(P.circle(12, 12, 5))
        },
        glyph("Remote") { g in
            g.body(P.rect(8, 2, 8, 20, r: 3))
            g.hole(P.circle(12, 7, 2.2))
            g.hole(P.circle(12, 12.5, 1))
            g.hole(P.rect(10.9, 15.5, 2.2, 4, r: 1.1))
        },
        glyph("Car") { g in
            let roof = P.path { p in
                p.move(5.5, 11); p.line(7.8, 5.5); p.line(16.2, 5.5); p.line(18.5, 11); p.closeSubpath()
            }
            g.body(P.rect(2, 10.5, 20, 6.5, r: 2), roof, P.circle(7, 17, 2.6), P.circle(17, 17, 2.6))
            g.hole(P.rect(8.6, 7, 6.8, 3.2, r: 0.6))
            g.hole(P.circle(7, 17, 1))
            g.hole(P.circle(17, 17, 1))
        },
    ]
}
