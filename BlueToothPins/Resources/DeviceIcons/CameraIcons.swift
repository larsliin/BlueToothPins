import CoreGraphics

private typealias P = GridPath

// MARK: - Webcams (5)

/// New variants are appended (never inserted) because persisted icon choices store the index.
enum WebcamIcons {
    static let all: [IconGlyph] = [
        glyph("Webcam") { g in
            // Pill-shaped camera on a short neck and base.
            g.body(P.rect(4, 4.5, 16, 10.5, r: 5.25))
            g.hole(P.circle(12, 9.75, 2.6))
            g.stroke(P.line((12, 15), (12, 18.5)))
            g.body(P.rect(7, 18.5, 10, 3, r: 1.5))
        },
        glyph("Monitor Clip") { g in
            // Camera clipped to the top edge of a display.
            g.body(P.rect(7, 3.5, 10, 6.5, r: 3.25))
            g.hole(P.circle(12, 6.75, 1.6))
            g.stroke(P.line((12, 10), (12, 13)))
            g.body(P.rect(2, 13, 20, 9, r: 1.5))
            g.hole(P.rect(3.6, 14.6, 16.8, 5.8, r: 0.6))
        },
        glyph("Round Cam") { g in
            // Spherical camera on a stand.
            g.body(P.circle(12, 9.5, 7))
            g.hole(P.circle(12, 9.5, 2.8))
            g.stroke(P.line((12, 16.5), (12, 19.5)))
            g.body(P.rect(7.5, 19.5, 9, 2.5, r: 1.25))
        },
        glyph("Video Camera") { g in
            g.body(P.rect(2, 7, 13, 10, r: 2.5))
            g.body(P.path { p in
                p.move(16, 12); p.line(22, 7.5); p.line(22, 16.5); p.closeSubpath()
            })
        },
        glyph("Camera") { g in
            g.body(P.rect(2, 7, 20, 13, r: 2.5), P.rect(8, 4.5, 8, 3.5, r: 1))
            g.hole(P.circle(12, 13.5, 3.6))
            g.hole(P.circle(18.5, 10, 0.9))
        },
    ]
}
