import AppKit
import Observation
import SwiftUI // `move(fromOffsets:toOffset:)`, matching `onMove` semantics

/// The app's single source of truth (the view model shared by every window and menu).
///
/// Combines live data from IOBluetooth, CoreAudio and IOKit with the user's persisted
/// configuration into a list of `BluetoothDevice`s, and exposes the user intents
/// (connect, favorite, change icon, …) that views and menu bar items call.
@Observable
final class AppState {
    static let shared = AppState()

    // MARK: Published state

    private(set) var devices: [BluetoothDevice] = []
    private(set) var isBluetoothPoweredOn = true
    /// Device selected in the main window; set by AppKit to open a device's settings.
    var selectedDeviceID: String?

    /// Favorites in user-defined order.
    var favorites: [BluetoothDevice] {
        devices.filter(\.isFavorite).sorted { $0.favoriteOrder < $1.favoriteOrder }
    }

    // MARK: Bridges to SwiftUI scene actions (set by SwiftUI views; used by AppKit menus)

    @ObservationIgnored var openMainWindowAction: (() -> Void)?
    @ObservationIgnored var openSettingsAction: (() -> Void)?

    // MARK: Services

    @ObservationIgnored private let discovery = DeviceDiscoveryService()
    @ObservationIgnored private let connection = ConnectionService()
    @ObservationIgnored private let audio = AudioDeviceService()
    @ObservationIgnored private let persistence = PersistenceService()
    @ObservationIgnored private(set) lazy var menuBar = MenuBarService(appState: self)

    @ObservationIgnored private var configurations: [String: DeviceConfiguration] = [:]
    /// Transient states for in-flight operations, keyed by device id.
    @ObservationIgnored private var pendingStates: [String: ConnectionState] = [:]
    @ObservationIgnored private var pollTask: Task<Void, Never>?
    @ObservationIgnored private var started = false

    private init() {}

    // MARK: Lifecycle

    func start() {
        guard !started else { return }
        started = true
        configurations = persistence.load()

        discovery.onChange = { [weak self] in self?.refresh() }
        audio.onChange = { [weak self] in self?.refresh() }
        discovery.startMonitoring()
        audio.startMonitoring()

        refresh()
        menuBar.start()

        // Periodic refresh catches changes without notifications (power state, battery, names).
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                self?.refresh()
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        discovery.stopMonitoring()
    }

    /// Re-reads devices, connection status, audio routing and battery levels.
    func refresh() {
        isBluetoothPoweredOn = discovery.isPoweredOn
        let paired = discovery.pairedDevices()
        let pairedIDs = Set(paired.map(\.id))
        let audioState = audio.snapshot()
        let batteries = BatteryService.batteryLevels()

        var result: [BluetoothDevice] = []
        var configsChanged = false
        // Devices that count when spreading automatic icons: paired ones and kept favorites.
        let relevantIDs = pairedIDs.union(configurations.values.filter(\.isFavorite).map(\.id))

        for info in paired {
            var config = configurations[info.id] ?? DeviceConfiguration(id: info.id, lastKnownName: info.name)
            if config.lastKnownName != info.name || configurations[info.id] == nil {
                config.lastKnownName = info.name
                configsChanged = true
            }

            let traits = DeviceTraits(name: info.name, classOfDevice: info.classOfDevice, profiles: Set(info.profiles))
            let detected = AppPreferences.autoCategorize
                ? DeviceClassifier.classify(traits, useNameHints: AppPreferences.useNameHints)
                : .generic

            if assignAutomaticIcon(to: &config, category: detected,
                                   among: relevantIDs) {
                configsChanged = true
            }
            if info.isConnected && config.hasConnectedOverBluetooth != true {
                config.hasConnectedOverBluetooth = true
                configsChanged = true
            }
            configurations[info.id] = config

            // `pairedDevices()` also returns devices macOS only knows through iCloud-synced
            // Continuity pairings (e.g. an iPhone used for Instant Hotspot), which System
            // Settings hides. Such devices have no class of device and no SDP services, since
            // those are only learned during a real Bluetooth connection. LE accessories also
            // lack both, but are recognizable by their random static address. Hide the rest
            // unless the app has seen them connect, the user starred them, or asked to see them.
            let hasConnectedOverBluetooth = info.isConnected
                || config.hasConnectedOverBluetooth == true
                || info.classOfDevice != 0
                || !info.profiles.isEmpty
                || info.hasRandomStaticAddress
            guard hasConnectedOverBluetooth || config.isFavorite || AppPreferences.showNeverConnected else {
                continue
            }

            let liveState: ConnectionState = isBluetoothPoweredOn
                ? (info.isConnected ? .connected : .disconnected)
                : .unavailable

            result.append(makeDevice(
                config: config, name: info.name, detected: detected,
                state: pendingStates[info.id] ?? liveState, isPaired: true,
                battery: info.isConnected ? batteries[info.id] : nil, manufacturer: info.manufacturer,
                classDescription: DeviceClassifier.describe(classOfDevice: info.classOfDevice),
                profiles: info.profiles,
                isAudioDevice: audioState.audioDeviceAddresses.contains(info.id),
                isActiveOutput: audioState.activeOutputAddress == info.id
            ))
        }

        // Keep favorites visible (as unavailable) even when they're no longer paired.
        for config in configurations.values where !pairedIDs.contains(config.id) && config.isFavorite {
            let detected = DeviceClassifier.category(fromName: config.lastKnownName) ?? .generic
            result.append(makeDevice(
                config: config, name: config.lastKnownName, detected: detected, state: .unavailable,
                isPaired: false, battery: nil, manufacturer: DeviceClassifier.manufacturer(fromName: config.lastKnownName),
                classDescription: nil, profiles: [], isAudioDevice: false, isActiveOutput: false
            ))
        }

        if configsChanged { persistence.save(configurations) }
        if result != devices { devices = result }
        menuBar.sync()
    }

    private func makeDevice(config: DeviceConfiguration, name: String, detected: DeviceCategory,
                            state: ConnectionState, isPaired: Bool, battery: Int?, manufacturer: String?,
                            classDescription: String?, profiles: [String], isAudioDevice: Bool,
                            isActiveOutput: Bool) -> BluetoothDevice {
        BluetoothDevice(
            id: config.id, name: name, category: detected,
            icon: config.resolvedIcon(for: detected),
            connectionState: state, isPaired: isPaired, isFavorite: config.isFavorite,
            favoriteOrder: config.favoriteOrder, showsInMenuBar: config.showInMenuBar,
            showsInPopover: config.showInPopover ?? true,
            batteryLevel: battery, manufacturer: manufacturer, classDescription: classDescription,
            profiles: profiles, isAudioDevice: isAudioDevice, isActiveAudioOutput: isActiveOutput
        )
    }

    /// Gives a device without a user-chosen icon the least-used variant from its category's
    /// automatic rotation, so e.g. two speakers get different icons. Runs once per device and
    /// category (the result is persisted); returns `true` when the configuration changed.
    private func assignAutomaticIcon(to config: inout DeviceConfiguration, category: DeviceCategory,
                                     among relevantIDs: Set<String>) -> Bool {
        guard config.chosenIcon == nil, config.autoIcon?.category != category else { return false }

        let rotation = IconLibrary.automaticVariants(for: category)
        var usage = Dictionary(uniqueKeysWithValues: rotation.map { ($0, 0) })
        for other in configurations.values where other.id != config.id && relevantIDs.contains(other.id) {
            guard let icon = other.chosenIcon ?? other.autoIcon, icon.category == category else { continue }
            usage[icon.variant]? += 1
        }
        // `min(by:)` keeps the first of equal minima, so ties follow the rotation order.
        let variant = rotation.min { usage[$0, default: 0] < usage[$1, default: 0] } ?? 0
        config.autoIcon = DeviceIcon(category: category, variant: variant)
        return true
    }

    func device(withID id: String) -> BluetoothDevice? {
        devices.first { $0.id == id }
    }

    // MARK: Connection intents

    func toggleConnection(_ id: String) {
        guard let device = device(withID: id), !device.connectionState.isBusy else { return }
        if device.isConnected { disconnect(id) } else { connect(id) }
    }

    func connect(_ id: String) {
        guard isBluetoothPoweredOn else { return report(ConnectionError.bluetoothOff, action: .connect, deviceID: id) }
        guard let ioDevice = discovery.ioDevice(for: id), device(withID: id)?.isPaired == true else {
            return report(ConnectionError.deviceNotFound, action: .connect, deviceID: id)
        }
        perform(id, action: .connect, transient: .connecting) { try await self.connection.connect(ioDevice) }
    }

    func disconnect(_ id: String) {
        guard let ioDevice = discovery.ioDevice(for: id) else {
            return report(ConnectionError.deviceNotFound, action: .disconnect, deviceID: id)
        }
        perform(id, action: .disconnect, transient: .disconnecting) { try await self.connection.disconnect(ioDevice) }
    }

    /// Routes system sound output to this device (it must already be connected).
    func useAsSoundOutput(_ id: String) {
        let succeeded = audio.setAsDefaultOutput(bluetoothID: id)
        refresh()
        if !succeeded {
            presentError(title: FailedAction.soundOutput.title(deviceName: device(withID: id)?.name),
                         message: "This device isn’t available as a sound output right now.")
        }
    }

    private func perform(_ id: String, action: FailedAction, transient: ConnectionState,
                         _ operation: @escaping () async throws -> Void) {
        pendingStates[id] = transient
        refresh()
        Task {
            var failure: Error?
            do {
                try await operation()
            } catch {
                failure = error
            }
            // Clear the busy state before alerting, so the row doesn't keep spinning behind the alert.
            pendingStates[id] = nil
            refresh()
            if let failure { report(failure, action: action, deviceID: id) }
        }
    }

    // MARK: Errors

    /// The user action an error belongs to; used to word the alert title.
    private enum FailedAction {
        case connect, disconnect, soundOutput

        func title(deviceName: String?) -> String {
            let name = deviceName.map { "“\($0)”" } ?? "the device"
            return switch self {
            case .connect: "Couldn’t connect to \(name)"
            case .disconnect: "Couldn’t disconnect \(name)"
            case .soundOutput: "Couldn’t use \(name) for sound output"
            }
        }
    }

    @ObservationIgnored private var isPresentingAlert = false

    private func report(_ error: Error, action: FailedAction, deviceID: String) {
        presentError(title: action.title(deviceName: device(withID: deviceID)?.name),
                     message: error.localizedDescription)
    }

    /// Shows an error as a standard macOS warning alert.
    ///
    /// This is a menu bar app, so it activates itself to bring the alert to the front, and
    /// closes the menu bar panel first so the alert isn't hidden behind it. While one alert is
    /// on screen, further errors are dropped instead of stacking up more alerts.
    private func presentError(title: String, message: String) {
        guard !isPresentingAlert else { return }
        isPresentingAlert = true
        defer { isPresentingAlert = false }

        menuBar.closePopover()
        NSApp.activate()

        let alert = NSAlert()
        alert.alertStyle = .warning
        // NSAlert shows the app icon by default; the app has none yet, so it would show the
        // blank placeholder. Use the system's multicolor caution symbol instead.
        let symbolConfig = NSImage.SymbolConfiguration(pointSize: 48, weight: .regular)
            .applying(.preferringMulticolor())
        alert.icon = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: "Warning")?
            .withSymbolConfiguration(symbolConfig)
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    // MARK: Configuration intents

    /// Applies a change to a device's configuration, then saves and refreshes.
    private func updateConfigurations(_ change: () -> Void) {
        change()
        persistence.save(configurations)
        refresh()
    }

    private func updateConfiguration(_ id: String, _ change: (inout DeviceConfiguration) -> Void) {
        updateConfigurations {
            var config = configurations[id] ?? DeviceConfiguration(id: id, lastKnownName: device(withID: id)?.name ?? id)
            change(&config)
            configurations[id] = config
        }
    }

    func setFavorite(_ id: String, _ isFavorite: Bool) {
        let nextOrder = (configurations.values.filter(\.isFavorite).map(\.favoriteOrder).max() ?? -1) + 1
        updateConfiguration(id) { config in
            config.isFavorite = isFavorite
            if isFavorite {
                config.favoriteOrder = nextOrder
                config.showInMenuBar = true
            }
        }
    }

    func toggleFavorite(_ id: String) {
        guard let device = device(withID: id) else { return }
        setFavorite(id, !device.isFavorite)
    }

    func setShowsInMenuBar(_ id: String, _ shows: Bool) {
        updateConfiguration(id) { $0.showInMenuBar = shows }
    }

    func setShowsInPopover(_ id: String, _ shows: Bool) {
        updateConfiguration(id) { $0.showInPopover = shows }
    }

    func setIcon(_ id: String, _ icon: DeviceIcon) {
        updateConfiguration(id) { config in
            config.iconCategory = icon.category
            config.iconVariant = icon.variant
        }
    }

    /// Reorders favorites (used by the list's drag-to-reorder). The menu bar items follow on
    /// the next `refresh()`, because `MenuBarService.sync()` rebuilds them when the order changes.
    func moveFavorites(from source: IndexSet, to destination: Int) {
        var ids = favorites.map(\.id)
        ids.move(fromOffsets: source, toOffset: destination)
        updateConfigurations {
            for (index, id) in ids.enumerated() {
                configurations[id]?.favoriteOrder = index
            }
        }
    }

    /// Forgets the stored configuration of a device that is no longer paired.
    func forget(_ id: String) {
        updateConfigurations { configurations.removeValue(forKey: id) }
    }

    // MARK: Windows

    func showMainWindow() {
        NSApp.activate()
        openMainWindowAction?()
        // macOS may decline activation requested from a status item click (e.g. a right-click
        // on a device shortcut), leaving the window open behind other apps. Once SwiftUI has
        // created the window, bring it forward explicitly and ask for activation again.
        Task {
            await Task.yield()
            let window = NSApp.windows.first {
                $0.identifier?.rawValue.hasPrefix(BlueToothPinsApp.mainWindowID) == true
            }
            window?.makeKeyAndOrderFront(nil)
            window?.orderFrontRegardless()
            NSApp.activate()
        }
    }

    /// Opens the main window with the given device selected, showing its settings.
    func showDeviceSettings(_ id: String) {
        selectedDeviceID = id
        showMainWindow()
    }

    func showSettings() {
        NSApp.activate()
        openSettingsAction?()
    }
}
