import Foundation

/// Registry of all icon variants, keyed by category.
///
/// Glyphs are authored as vectors in code (see `AudioIcons.swift`, `InputIcons.swift` and
/// `PhoneIcons.swift`), which keeps them resolution independent and crisp as template images.
/// They are drawn only for variants without a matching SF Symbol.
enum IconLibrary {
    static func variants(for category: DeviceCategory) -> [IconGlyph] {
        switch category {
        case .headphones: HeadphoneIcons.all
        case .headset: HeadsetIcons.all
        case .speaker: SpeakerIcons.all
        case .amplifier: AmplifierIcons.all
        case .earbuds: EarbudIcons.all
        case .keyboard: KeyboardIcons.all
        case .mouse: MouseIcons.all
        case .controller: ControllerIcons.all
        case .phone: PhoneIcons.all
        case .webcam: WebcamIcons.all
        case .generic: GenericIcons.all
        }
    }

    static func glyph(for icon: DeviceIcon) -> IconGlyph {
        let icon = icon.clamped
        return variants(for: icon.category)[icon.variant]
    }

    /// Variants handed out automatically, in order, so several devices of the same category
    /// (e.g. two speakers) get different icons. All are classic, easily recognizable shapes.
    /// When there are more devices than variants, the least-used variant is reused.
    static func automaticVariants(for category: DeviceCategory) -> [Int] {
        let preferred: [Int] = switch category {
        case .headphones: [0, 5, 6]   // Classic, Padded Band, Cushioned
        case .speaker: [0, 5, 6]      // Bookshelf, Stereo Pair, Tower
        case .amplifier: [0, 1]       // Receiver, Tube Amp
        default: [0]
        }
        return preferred.filter { $0 < category.variantCount }
    }

    /// Variant indices in display order: the automatic rotation first, then the rest.
    static func displayOrder(for category: DeviceCategory) -> [Int] {
        let automatic = automaticVariants(for: category)
        return automatic + (0..<category.variantCount).filter { !automatic.contains($0) }
    }
}
