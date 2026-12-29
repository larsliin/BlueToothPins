import CoreGraphics

private typealias P = GridPath

// MARK: - Headphones (7)

/// New variants are appended (never inserted) because persisted icon choices store the index.
/// "Classic", "Padded Band" and "Cushioned" form the automatic rotation (see `IconLibrary`).
enum HeadphoneIcons {
    static let all: [IconGlyph] = [
        glyph("Classic") { g in
            g.stroke(P.curve((5, 12.5), (5, 4), (19, 4), (19, 12.5)))
            g.body(P.rect(2.5, 12.5, 5, 8.5, r: 2.2))
            g.body(P.rect(16.5, 12.5, 5, 8.5, r: 2.2))
        },
        glyph("Studio") { g in
            g.stroke(P.curve((4.5, 11.5), (4.5, 2.5), (19.5, 2.5), (19.5, 11.5)))
            g.body(P.ellipse(1.5, 11.5, 6, 10))
            g.body(P.ellipse(16.5, 11.5, 6, 10))
            g.detail(P.line((6, 14.2), (6, 18.8)))
            g.detail(P.line((18, 14.2), (18, 18.8)))
        },
        glyph("On-Ear") { g in
            g.stroke(P.curve((6, 12.3), (6, 3.5), (18, 3.5), (18, 12.3)))
            g.body(P.circle(6, 16, 3.8))
            g.body(P.circle(18, 16, 3.8))
            g.hole(P.circle(6, 16, 1.1))
            g.hole(P.circle(18, 16, 1.1))
        },
        glyph("Gaming") { g in
            g.stroke(P.path { p in
                p.move(5, 12.5); p.line(5, 9); p.quad(5, 4, 10, 4)
                p.line(14, 4); p.quad(19, 4, 19, 9); p.line(19, 12.5)
            })
            g.body(P.rect(2, 12.5, 6, 9, r: 2.5))
            g.body(P.rect(16, 12.5, 6, 9, r: 2.5))
            g.detail(P.line((5, 15.2), (5, 18.8)))
            g.detail(P.line((19, 15.2), (19, 18.8)))
        },
        glyph("Minimal") { g in
            g.stroke(P.curve((5, 11), (5, 2.5), (19, 2.5), (19, 11)))
            g.body(P.rect(3.25, 11, 3.5, 11, r: 1.75))
            g.body(P.rect(17.25, 11, 3.5, 11, r: 1.75))
        },
        glyph("Padded Band") { g in
            // A thick, padded headband merged with the cups into one bold silhouette.
            let band = P.curve((5, 12.5), (5, 3.5), (19, 3.5), (19, 12.5))
                .copy(strokingWithWidth: 3.2, lineCap: .butt, lineJoin: .round, miterLimit: 10)
            g.body(band, P.rect(2.5, 11.5, 5, 9.5, r: 2.2), P.rect(16.5, 11.5, 5, 9.5, r: 2.2))
        },
        glyph("Cushioned") { g in
            // Thin band; each cup is a tall cushion with a smaller shell on the outside.
            g.stroke(P.curve((5.5, 10), (5.5, 2.5), (18.5, 2.5), (18.5, 10)))
            g.body(P.rect(3.5, 10, 4, 11, r: 2), P.rect(1.5, 12.5, 3, 6, r: 1.5))
            g.body(P.rect(16.5, 10, 4, 11, r: 2), P.rect(19.5, 12.5, 3, 6, r: 1.5))
        },
    ]
}

// MARK: - Headsets with microphone (6)

/// New variants are appended (never inserted) because persisted icon choices store the index.
/// "Microphone" replaced the former "Earpiece" at index 3.
enum HeadsetIcons {
    static let all: [IconGlyph] = [
        glyph("Boom Mic") { g in
            g.stroke(P.curve((5, 11.5), (5, 3), (19, 3), (19, 11.5)))
            g.body(P.rect(2.5, 11.5, 5, 8, r: 2.2))
            g.body(P.rect(16.5, 11.5, 5, 8, r: 2.2))
            g.stroke(P.curve((5, 19.5), (5, 22.3), (8, 22), (10.3, 21.5)))
            g.solid(P.circle(11.8, 21.2, 1.5))
        },
        glyph("Office") { g in
            g.stroke(P.curve((5, 11.5), (5, 3), (19, 3), (19, 11.5)))
            g.body(P.rect(2.5, 11.5, 5, 8, r: 2.2))
            g.body(P.rect(17.5, 11.5, 3, 5, r: 1.5))
            g.stroke(P.curve((6.5, 18), (9, 21.5), (12, 21.5), (14.3, 20.5)))
            g.solid(P.circle(15.8, 20, 1.5))
        },
        glyph("Gaming Headset") { g in
            g.stroke(P.path { p in
                p.move(5, 11.5); p.line(5, 9); p.quad(5, 4, 10, 4)
                p.line(14, 4); p.quad(19, 4, 19, 9); p.line(19, 11.5)
            })
            g.body(P.rect(2, 11.5, 6, 8.5, r: 2.5))
            g.body(P.rect(16, 11.5, 6, 8.5, r: 2.5))
            g.detail(P.line((5, 14.2), (5, 17.3)))
            g.detail(P.line((19, 14.2), (19, 17.3)))
            g.stroke(P.line((6.5, 19.5), (9.8, 21.8)))
            g.solid(P.circle(11, 22, 1.4))
        },
        glyph("Microphone") { g in
            g.body(P.rect(8.5, 2.5, 7, 11.5, r: 3.5))
            g.detail(P.line((8.5, 7), (15.5, 7)))
            g.stroke(P.curve((5.5, 10.5), (5.5, 18), (18.5, 18), (18.5, 10.5)))
            g.stroke(P.line((12, 16.1), (12, 21)))
            g.stroke(P.line((8.5, 21.2), (15.5, 21.2)))
        },
        glyph("Studio Headset") { g in
            // Over-ear cups with a boom mic curving from the left cup.
            g.stroke(P.curve((4.5, 10.5), (4.5, 2), (19.5, 2), (19.5, 10.5)))
            g.body(P.ellipse(1.5, 10.5, 6, 9))
            g.body(P.ellipse(16.5, 10.5, 6, 9))
            g.stroke(P.curve((4.5, 19.3), (4.8, 22.3), (8, 22.2), (10.4, 21.7)))
            g.solid(P.circle(12, 21.4, 1.5))
        },
        glyph("Neckband") { g in
            // Earbuds on a band worn around the neck, with an inline mic module.
            g.stroke(P.curve((5, 11), (5, 21), (19, 21), (19, 11)))
            g.body(P.circle(5, 8, 3.2))
            g.body(P.circle(19, 8, 3.2))
            g.hole(P.circle(5, 8, 1))
            g.hole(P.circle(19, 8, 1))
            g.solid(P.rect(10, 17, 4, 3, r: 1.5))
        },
    ]
}

// MARK: - Speakers (7)

/// New variants are appended (never inserted) because persisted icon choices store the index.
/// "Bookshelf", "Stereo Pair" and "Tower" form the automatic rotation (see `IconLibrary`).
enum SpeakerIcons {
    static let all: [IconGlyph] = [
        glyph("Bookshelf") { g in
            g.body(P.rect(5, 2.5, 14, 19, r: 2.5))
            g.detail(P.circle(12, 7, 1.6))
            g.detail(P.circle(12, 14.5, 4.2))
            g.hole(P.circle(12, 14.5, 1.2))
        },
        glyph("Portable") { g in
            g.body(P.rect(7, 2.5, 10, 19, r: 5))
            g.detail(P.line((9.8, 8.5), (14.2, 8.5)))
            g.detail(P.line((9.8, 12), (14.2, 12)))
            g.detail(P.line((9.8, 15.5), (14.2, 15.5)))
        },
        glyph("Smart Speaker") { g in
            g.body(P.rect(4.5, 4, 15, 17, r: 7))
            g.detail(P.line((8.5, 8), (15.5, 8)))
            for y in [12.0, 15.0, 18.0] as [CGFloat] {
                for x in [9.0, 12.0, 15.0] as [CGFloat] {
                    g.hole(P.circle(x, y, 0.8))
                }
            }
        },
        glyph("Boombox") { g in
            g.stroke(P.line((6, 8), (6, 5), (18, 5), (18, 8)))
            g.body(P.rect(2, 8, 20, 12, r: 2.5))
            g.detail(P.circle(7.5, 14, 3.2))
            g.detail(P.circle(16.5, 14, 3.2))
            g.hole(P.circle(7.5, 14, 0.9))
            g.hole(P.circle(16.5, 14, 0.9))
        },
        glyph("Soundbar") { g in
            g.body(P.rect(1.5, 9, 21, 6.5, r: 3.25))
            for x in [5.5, 8.75, 12.0, 15.25, 18.5] as [CGFloat] {
                g.hole(P.circle(x, 12.25, 0.8))
            }
            g.stroke(P.line((6, 16), (6, 17.5)))
            g.stroke(P.line((18, 16), (18, 17.5)))
        },
        glyph("Stereo Pair") { g in
            // Two small classic cabinets side by side, each with a tweeter and a woofer.
            for cx in [6.5, 17.5] as [CGFloat] {
                g.body(P.rect(cx - 4.5, 4, 9, 16, r: 2))
                g.hole(P.circle(cx, 7.8, 1.1))
                g.detail(P.circle(cx, 14.3, 2.6))
            }
        },
        glyph("Tower") { g in
            // A tall, narrow floor-standing cabinet: tweeter on top, two woofers below.
            g.body(P.rect(7, 1.5, 10, 21, r: 2.2))
            g.hole(P.circle(12, 5, 1.2))
            g.detail(P.circle(12, 10.6, 2.6))
            g.detail(P.circle(12, 17.4, 2.6))
        },
    ]
}

// MARK: - Amplifiers (2)

/// New variants are appended (never inserted) because persisted icon choices store the index.
/// Both variants form the automatic rotation (see `IconLibrary`).
enum AmplifierIcons {
    static let all: [IconGlyph] = [
        glyph("Receiver") { g in
            // A wide, low hi-fi chassis: display and buttons on the left, volume knob on the right.
            g.body(P.rect(1.5, 6.5, 21, 11, r: 2.2))
            g.hole(P.rect(4, 9.3, 6.5, 2.4, r: 0.8))
            g.hole(P.circle(5.2, 14.4, 0.9))
            g.hole(P.circle(9.3, 14.4, 0.9))
            g.detail(P.circle(16.5, 12, 3.2))
            g.hole(P.circle(16.5, 10.2, 0.7))
            g.solid(P.rect(3.5, 17.5, 3, 1.6, r: 0.6))
            g.solid(P.rect(17.5, 17.5, 3, 1.6, r: 0.6))
        },
        glyph("Tube Amp") { g in
            // Three glowing tubes standing on a chassis with control knobs on the front.
            g.body(P.rect(2, 12, 20, 8.5, r: 2),
                   P.rect(4.75, 4, 3.5, 9, r: 1.75),
                   P.rect(10.25, 4, 3.5, 9, r: 1.75),
                   P.rect(15.75, 4, 3.5, 9, r: 1.75))
            g.detail(P.line((2, 12.6), (22, 12.6)))
            for x in [6.5, 12.0, 17.5] as [CGFloat] {
                g.hole(P.circle(x, 16.6, 1.1))
            }
        },
    ]
}

// MARK: - Earbuds (4)

enum EarbudIcons {
    static let all: [IconGlyph] = [
        glyph("Stem Buds") { g in
            g.body(P.circle(7.5, 7.5, 3.6), P.rect(7.8, 7.5, 3, 12.5, r: 1.5))
            g.body(P.circle(16.5, 7.5, 3.6), P.rect(13.2, 7.5, 3, 12.5, r: 1.5))
            g.hole(P.circle(6.2, 7.3, 1.0))
            g.hole(P.circle(17.8, 7.3, 1.0))
        },
        glyph("Round Buds") { g in
            g.body(P.circle(7, 13, 4.2), P.circle(9.2, 9, 1.8))
            g.body(P.circle(17, 13, 4.2), P.circle(14.8, 9, 1.8))
            g.hole(P.circle(7, 13.5, 1.1))
            g.hole(P.circle(17, 13.5, 1.1))
        },
        glyph("Charging Case") { g in
            g.body(P.rect(4, 6, 16, 13, r: 4.5))
            g.detail(P.line((4, 10.5), (20, 10.5)))
            g.hole(P.circle(12, 14.5, 0.9))
        },
        glyph("Sport Bud") { g in
            g.stroke(P.curve((6.8, 11.3), (4, 5), (13, 1.5), (17.5, 6.5)))
            g.body(P.circle(10, 14.5, 4.5), P.circle(13.5, 11.2, 2))
            g.hole(P.circle(10, 14.5, 1.2))
        },
    ]
}
