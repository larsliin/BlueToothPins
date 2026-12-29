import Foundation

/// What a left-click on an individual device shortcut does.
enum ShortcutClickAction: String, CaseIterable, Identifiable, Sendable {
    case toggleConnection
    case showMenu

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .toggleConnection: "Connect or disconnect"
        case .showMenu: "Show menu"
        }
    }
}

/// UserDefaults keys and default values. Views use these with `@AppStorage`;
/// AppKit code reads them through the typed accessors below.
enum AppPreferences {
    enum Key {
        static let showPrimaryIcon = "showPrimaryIcon"
        static let shortcutsEnabled = "shortcutsEnabled"
        static let clickAction = "shortcutClickAction"
        static let showNamesInMenuBar = "showNamesInMenuBar"
        static let openWindowAtLaunch = "openWindowAtLaunch"
        static let autoCategorize = "autoCategorize"
        static let useNameHints = "useNameHints"
        static let showUnavailable = "showUnavailableDevices"
        static let showNeverConnected = "showNeverConnectedDevices"
        static let showAudioBadge = "showAudioBadge"
        static let animateConnecting = "animateConnecting"
        static let showBatteryInPopover = "showBatteryInPopover"
        static let hasLaunchedBefore = "hasLaunchedBefore"
    }

    private static var defaults: UserDefaults { .standard }

    /// Registers default values so `bool(forKey:)` and `@AppStorage` agree.
    static func registerDefaults() {
        defaults.register(defaults: [
            Key.showPrimaryIcon: true,
            Key.shortcutsEnabled: true,
            Key.clickAction: ShortcutClickAction.toggleConnection.rawValue,
            Key.showNamesInMenuBar: false,
            Key.openWindowAtLaunch: false,
            Key.autoCategorize: true,
            Key.useNameHints: true,
            Key.showUnavailable: true,
            Key.showNeverConnected: false,
            Key.showAudioBadge: true,
            Key.animateConnecting: true,
            Key.showBatteryInPopover: true,
        ])
    }

    static var showPrimaryIcon: Bool { defaults.bool(forKey: Key.showPrimaryIcon) }
    static var shortcutsEnabled: Bool { defaults.bool(forKey: Key.shortcutsEnabled) }
    static var showNamesInMenuBar: Bool { defaults.bool(forKey: Key.showNamesInMenuBar) }
    static var openWindowAtLaunch: Bool { defaults.bool(forKey: Key.openWindowAtLaunch) }
    static var autoCategorize: Bool { defaults.bool(forKey: Key.autoCategorize) }
    static var useNameHints: Bool { defaults.bool(forKey: Key.useNameHints) }
    static var showNeverConnected: Bool { defaults.bool(forKey: Key.showNeverConnected) }
    static var showAudioBadge: Bool { defaults.bool(forKey: Key.showAudioBadge) }
    static var animateConnecting: Bool { defaults.bool(forKey: Key.animateConnecting) }

    static var hasLaunchedBefore: Bool {
        get { defaults.bool(forKey: Key.hasLaunchedBefore) }
        set { defaults.set(newValue, forKey: Key.hasLaunchedBefore) }
    }

    static var clickAction: ShortcutClickAction {
        ShortcutClickAction(rawValue: defaults.string(forKey: Key.clickAction) ?? "") ?? .toggleConnection
    }
}
