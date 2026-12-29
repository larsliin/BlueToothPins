import Foundation

/// High-level device categories. Each category owns a set of icon variants in `IconLibrary`.
///
/// To add a new category: add a case here, give it display metadata below, register its
/// glyphs in `IconLibrary.variants(for:)` and its SF Symbols (or `nil` to draw the glyph) in
/// `DeviceIcon.systemSymbolName`.
enum DeviceCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case headphones
    case headset
    case speaker
    case amplifier
    case earbuds
    case keyboard
    case mouse
    case controller
    case phone
    case webcam
    case generic

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .headphones: "Headphones"
        case .headset: "Headset"
        case .speaker: "Speaker"
        case .amplifier: "Amplifier"
        case .earbuds: "Earbuds"
        case .keyboard: "Keyboard"
        case .mouse: "Mouse"
        case .controller: "Game Controller"
        case .phone: "Phone & Tablet"
        case .webcam: "Webcam"
        case .generic: "Bluetooth Device"
        }
    }

    var pluralName: String {
        switch self {
        case .headphones: "Headphones"
        case .headset: "Headsets"
        case .speaker: "Speakers"
        case .amplifier: "Amplifiers"
        case .earbuds: "Earbuds"
        case .keyboard: "Keyboards"
        case .mouse: "Mice"
        case .controller: "Game Controllers"
        case .phone: "Phones & Tablets"
        case .webcam: "Webcams"
        case .generic: "Generic Devices"
        }
    }

    /// Whether devices in this category typically act as an audio output.
    var isAudioCategory: Bool {
        switch self {
        case .headphones, .headset, .speaker, .amplifier, .earbuds: true
        default: false
        }
    }

    /// Number of icon variants available for this category.
    var variantCount: Int { IconLibrary.variants(for: self).count }

    /// The default icon for a device of this category.
    var defaultIcon: DeviceIcon { DeviceIcon(category: self, variant: 0) }
}
