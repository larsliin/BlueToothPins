import Foundation

/// A reference to one glyph in the icon library: a category plus a variant index.
struct DeviceIcon: Codable, Hashable, Sendable {
    var category: DeviceCategory
    var variant: Int

    /// Returns a copy with `variant` clamped to the range available for `category`,
    /// so stale persisted values never crash the renderer.
    var clamped: DeviceIcon {
        let count = max(category.variantCount, 1)
        return DeviceIcon(category: category, variant: min(max(variant, 0), count - 1))
    }

    var variantName: String { IconLibrary.glyph(for: self).name }

    /// The SF Symbol drawn for this icon, so it matches the system's own icons. `nil` means
    /// no SF Symbol fits this variant, and the app's filled vector glyph is drawn instead.
    /// Entries follow `IconLibrary` order.
    var systemSymbolName: String? {
        let icon = clamped
        let symbols: [String?] = switch icon.category {
        case .headphones:
            // Classic, Studio, On-Ear, Gaming, Minimal, Padded Band, Cushioned
            ["headphones", "airpods.max", "beats.headphones", "headphones",
             "headphones", "beats.headphones", "airpods.max"]
        case .headset:
            // Boom Mic, Office, Gaming Headset, Microphone, Studio Headset, Neckband
            ["headset", nil, nil, "mic.fill", nil, nil]
        case .speaker:
            // Bookshelf, Portable, Smart Speaker, Boombox, Soundbar, Stereo Pair, Tower
            // Portable uses a pill-shaped speaker rather than `speaker.fill`, which would be
            // mistaken for the system volume icon in the menu bar.
            ["hifispeaker.fill", "beats.pill.fill", "homepod.fill", "radio.fill",
             "hifispeaker.fill", "hifispeaker.2.fill", "hifispeaker.fill"]
        case .earbuds:
            // Stem Buds, Round Buds, Charging Case, Sport Bud
            ["airpods", "earbuds", "airpods.chargingcase.fill", "beats.powerbeats"]
        case .keyboard:
            // Full Keyboard, Compact, With Numpad, Split Ergonomic, Folio, Command Key
            ["keyboard.fill", nil, nil, nil, nil, "command.square.fill"]
        case .mouse:
            // Classic Mouse, Slim Mouse, Gaming Mouse
            ["computermouse.fill", "magicmouse.fill", "computermouse.fill"]
        case .controller:
            // Gamepad, Retro Pad, Arcade Stick
            ["gamecontroller.fill", "gamecontroller.fill", "arcade.stick.console.fill"]
        case .phone:
            // Modern Phone, Classic Phone, Tablet, Tablet Landscape
            ["iphone", "iphone.homebutton", "ipad", "ipad.landscape"]
        case .webcam:
            // Webcam, Monitor Clip, Round Cam, Video Camera, Camera
            ["web.camera.fill", nil, nil, "video.fill", "camera.fill"]
        case .generic:
            // Badge, Round, Wireless Device, Watch, Tracker, Remote, Car
            ["dot.radiowaves.left.and.right", nil, nil, "applewatch", "airtag.fill",
             "appletvremote.gen4.fill", "car.fill"]
        }
        return symbols.indices.contains(icon.variant) ? symbols[icon.variant] : nil
    }

    /// Identifies how the icon looks: variants sharing an SF Symbol render identically.
    var appearanceID: String {
        systemSymbolName ?? "\(category.rawValue)-\(clamped.variant)"
    }
}

/// Visual treatment of an icon. Device icons are `filled` (SF Symbols, or filled vector
/// glyphs where no symbol fits); only the app's own menu bar icon uses the `outline` glyph.
enum IconStyle: String, Sendable {
    case outline
    case filled
}
