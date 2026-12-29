import Foundation

/// User configuration for a device, persisted independently of whether the device is
/// currently paired or reachable.
struct DeviceConfiguration: Codable, Hashable, Sendable {
    /// Normalized Bluetooth address.
    var id: String
    /// Last name seen, so unavailable devices can still be shown meaningfully.
    var lastKnownName: String
    var isFavorite: Bool = false
    var favoriteOrder: Int = 0
    var showInMenuBar: Bool = true
    /// Icon chosen by the user. `nil` means "follow the device category" (see `autoIcon`).
    var iconCategory: DeviceCategory?
    var iconVariant: Int?
    /// Icon assigned automatically when the user hasn't chosen one, so devices of the same
    /// category look different. Persisted so it stays stable as other devices come and go.
    var autoIcon: DeviceIcon?
    /// Set once the app has seen the device connected over Bluetooth. Optional so
    /// configurations saved before this field existed still decode.
    var hasConnectedOverBluetooth: Bool?
    /// Whether the device is listed in the menu bar panel. Optional so older
    /// configurations still decode; `nil` means shown.
    var showInPopover: Bool?

    init(id: String, lastKnownName: String) {
        self.id = id
        self.lastKnownName = lastKnownName
    }

    /// The icon the user explicitly picked, if any.
    var chosenIcon: DeviceIcon? {
        iconCategory.map { DeviceIcon(category: $0, variant: iconVariant ?? 0) }
    }

    /// The icon to show for a device currently in `category`.
    func resolvedIcon(for category: DeviceCategory) -> DeviceIcon {
        let automatic = autoIcon?.category == category ? autoIcon : nil
        return (chosenIcon ?? automatic ?? category.defaultIcon).clamped
    }
}
