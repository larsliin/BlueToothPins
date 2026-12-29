import Foundation

/// Bluetooth link state as presented to the user.
enum ConnectionState: Sendable {
    case connected
    case connecting
    case disconnecting
    case disconnected
    /// Known to the app but not currently paired, or Bluetooth is off.
    case unavailable

    var displayName: String {
        switch self {
        case .connected: "Connected"
        case .connecting: "Connecting…"
        case .disconnecting: "Disconnecting…"
        case .disconnected: "Not Connected"
        case .unavailable: "Unavailable"
        }
    }

    var isBusy: Bool { self == .connecting || self == .disconnecting }
}

/// The merged, UI-facing view of one device: live Bluetooth info plus persisted user configuration.
struct BluetoothDevice: Identifiable, Hashable, Sendable {
    /// Normalized Bluetooth address (lowercase, dash separated), stable across launches.
    let id: String
    var name: String
    /// Category inferred by `DeviceClassifier`.
    var category: DeviceCategory
    var icon: DeviceIcon
    var connectionState: ConnectionState
    var isPaired: Bool
    var isFavorite: Bool
    var favoriteOrder: Int
    var showsInMenuBar: Bool
    /// Whether the device is listed in the menu bar panel.
    var showsInPopover: Bool
    var batteryLevel: Int?
    var manufacturer: String?
    /// Raw class-of-device description, for the info panel.
    var classDescription: String?
    /// Bluetooth profiles advertised by the device (e.g. "A2DP", "HFP").
    var profiles: [String]
    /// Whether CoreAudio currently exposes this device as an audio device.
    var isAudioDevice: Bool
    /// Whether this device is the system's current default sound output.
    var isActiveAudioOutput: Bool

    var isConnected: Bool { connectionState == .connected }
    var address: String { id.uppercased().replacingOccurrences(of: "-", with: ":") }

    /// One-line status, e.g. "Connected · 80% · Sound Output".
    var statusSummary: String {
        var parts = [connectionState.displayName]
        if isConnected, let batteryLevel { parts.append("\(batteryLevel)%") }
        if isActiveAudioOutput { parts.append("Sound Output") }
        return parts.joined(separator: " · ")
    }

    /// Sort order for device lists: connected devices first, then by name.
    static func connectedThenByName(_ a: BluetoothDevice, _ b: BluetoothDevice) -> Bool {
        if a.isConnected != b.isConnected { return a.isConnected }
        return a.name.localizedStandardCompare(b.name) == .orderedAscending
    }
}
