import AppKit

/// Owns one `NSStatusItem` per enabled favorite and keeps them in sync with `AppState`.
///
/// Items are created in reverse favorite order because macOS inserts each new status item
/// to the left of existing ones; this way the first favorite ends up leftmost.
final class MenuBarService: NSObject {
    private unowned let appState: AppState
    private var items: [String: DeviceStatusItem] = [:]
    /// Ordered ids currently shown, used to detect when items must be recreated.
    private var shownIDs: [String] = []
    private var defaultsObserver: NSObjectProtocol?
    private var primary: PrimaryStatusItem?

    init(appState: AppState) {
        self.appState = appState
    }

    func start() {
        defaultsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.appState.refresh()
            }
        }
        sync()
    }

    /// Closes the primary popover (used by popover buttons before opening windows).
    func closePopover() {
        primary?.close()
    }

    /// Adds, removes or updates items to match the current favorites. Items are recreated
    /// whenever the set or order of shown favorites changes.
    func sync() {
        // The primary icon is created first so it stays to the right of device shortcuts.
        let showPrimary = AppPreferences.showPrimaryIcon
        if showPrimary, primary == nil {
            primary = PrimaryStatusItem(appState: appState)
        } else if !showPrimary, let existing = primary {
            existing.remove()
            primary = nil
        }

        let wanted = AppPreferences.shortcutsEnabled
            ? appState.favorites.filter(\.showsInMenuBar).map(\.id)
            : []

        if wanted != shownIDs {
            items.values.forEach { $0.remove() }
            items.removeAll()
            for id in wanted.reversed() {
                items[id] = DeviceStatusItem(deviceID: id, appState: appState)
            }
            shownIDs = wanted
        }
        for device in appState.devices {
            items[device.id]?.update(with: device)
        }
    }
}

/// A single device shortcut in the menu bar.
final class DeviceStatusItem: NSObject {
    private let deviceID: String
    private unowned let appState: AppState
    private let statusItem: NSStatusItem
    private var pulseTask: Task<Void, Never>?
    private var lastRendered: BluetoothDevice?
    private var lastPreferencesKey = ""

    private static let iconSize: CGFloat = 18
    /// SF Symbol point size matching the system's own menu bar extras (Sound, Bluetooth…).
    private static let symbolPointSize: CGFloat = 15

    init(deviceID: String, appState: AppState) {
        self.deviceID = deviceID
        self.appState = appState
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(handleClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseDown])
            button.imagePosition = .imageLeading
        }
    }

    func remove() {
        pulseTask?.cancel()
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    func update(with device: BluetoothDevice) {
        let preferencesKey = "\(AppPreferences.showAudioBadge)|"
            + "\(AppPreferences.showNamesInMenuBar)|\(AppPreferences.animateConnecting)"
        guard device != lastRendered || preferencesKey != lastPreferencesKey else { return }
        lastRendered = device
        lastPreferencesKey = preferencesKey
        guard let button = statusItem.button else { return }

        // Same glyph in every state: full strength when connected, dimmed (the system's
        // disabled appearance) otherwise, like inactive system menu bar items.
        let badge = device.isActiveAudioOutput && AppPreferences.showAudioBadge
        button.image = IconRenderer.image(for: device.icon, style: .filled, size: Self.iconSize, badge: badge,
                                          symbolPointSize: Self.symbolPointSize)
        button.title = AppPreferences.showNamesInMenuBar ? " \(device.name)" : ""
        let isPulsing = device.connectionState.isBusy && AppPreferences.animateConnecting
        // While pulsing, the alpha animation alone provides the dimming (white ↔ grey);
        // combining it with the disabled appearance would fade the icon to near-invisible.
        button.appearsDisabled = !device.isConnected && !isPulsing
        button.toolTip = "\(device.name)\n\(device.statusSummary)"
        button.setAccessibilityLabel("\(device.name), \(device.statusSummary)")
        button.setAccessibilityHelp((device.isConnected ? "Click to disconnect" : "Click to connect")
            + ", right-click for device settings")

        if isPulsing {
            startPulsing()
        } else {
            stopPulsing()
            // Unpaired favorites are dimmed a little further than merely disconnected ones.
            button.alphaValue = device.connectionState == .unavailable ? 0.6 : 1.0
        }
    }

    // MARK: Click handling

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        // Right-click opens the clicked device's settings in the main window. Status bar buttons
        // deliver the right-click on mouse-down; any other right-button event (such as the
        // trailing mouse-up) is ignored so it can never fall through to connect/disconnect.
        if let event, event.type == .rightMouseDown || event.type == .rightMouseUp {
            if event.type == .rightMouseDown {
                appState.showDeviceSettings(deviceID)
            }
            return
        }
        let wantsMenu = event?.modifierFlags.contains(.control) == true
            || event?.modifierFlags.contains(.option) == true
            || AppPreferences.clickAction == .showMenu

        if wantsMenu {
            showMenu()
        } else {
            appState.toggleConnection(deviceID)
        }
    }

    private func showMenu() {
        guard let button = statusItem.button else { return }
        let menu = buildMenu()
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        guard let device = appState.device(withID: deviceID) else { return menu }

        let header = NSMenuItem(title: device.name, action: nil, keyEquivalent: "")
        header.isEnabled = false
        header.image = IconRenderer.image(for: device.icon, style: .filled, size: 16)
        menu.addItem(header)
        let status = NSMenuItem(title: device.statusSummary, action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(.separator())

        switch device.connectionState {
        case .connected:
            menu.addItem(item("Disconnect", #selector(disconnect)))
            if device.isAudioDevice && !device.isActiveAudioOutput {
                menu.addItem(item("Use as Sound Output", #selector(useAsOutput)))
            }
        case .disconnected:
            menu.addItem(item("Connect", #selector(connect)))
        case .connecting, .disconnecting:
            let busy = item(device.connectionState.displayName, nil)
            busy.isEnabled = false
            menu.addItem(busy)
        case .unavailable:
            let unavailable = item(appState.isBluetoothPoweredOn ? "Device not paired" : "Bluetooth is off", nil)
            unavailable.isEnabled = false
            menu.addItem(unavailable)
        }

        menu.addItem(.separator())
        menu.addItem(item("Hide from Menu Bar", #selector(hide)))
        menu.addItem(item("Unpin", #selector(unfavorite)))
        menu.addItem(.separator())
        menu.addItem(item("Open BlueToothPins…", #selector(openMain)))
        menu.addItem(item("Settings…", #selector(openSettings)))
        return menu
    }

    private func item(_ title: String, _ action: Selector?) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func connect() { appState.connect(deviceID) }
    @objc private func disconnect() { appState.disconnect(deviceID) }
    @objc private func useAsOutput() { appState.useAsSoundOutput(deviceID) }
    @objc private func hide() { appState.setShowsInMenuBar(deviceID, false) }
    @objc private func unfavorite() { appState.setFavorite(deviceID, false) }
    @objc private func openMain() { appState.showMainWindow() }
    @objc private func openSettings() { appState.showSettings() }

    // MARK: Connecting animation

    private func startPulsing() {
        guard pulseTask == nil, let button = statusItem.button else { return }
        // Status bar buttons don't reliably honour `animator()` alpha changes (they snap to
        // the target), so the fade is stepped manually at ~60 fps along a cosine curve.
        // Low end roughly matches the system's dimmed (disabled) menu bar grey.
        let dimAlpha = 0.4
        let period = 1.2 // seconds for a full grey → white → grey cycle
        button.alphaValue = dimAlpha // start from grey so there's no jump to white
        pulseTask = Task { [weak button] in
            let start = ContinuousClock.now
            while !Task.isCancelled {
                let elapsed = start.duration(to: .now)
                let seconds = Double(elapsed.components.seconds)
                    + Double(elapsed.components.attoseconds) / 1e18
                // 0 at start (grey), 1 at half period (white), back to 0.
                let phase = (1 - cos(2 * .pi * seconds / period)) / 2
                button?.alphaValue = dimAlpha + (1 - dimAlpha) * phase
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
    }

    private func stopPulsing() {
        pulseTask?.cancel()
        pulseTask = nil
        statusItem.button?.alphaValue = 1.0
    }
}
