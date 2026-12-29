import SwiftUI

/// Native Settings window with standard tabbed panes.
struct SettingsView: View {
    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") { GeneralSettingsView() }
            Tab("Menu Bar", systemImage: "menubar.rectangle") { MenuBarSettingsView() }
            Tab("Devices", systemImage: "headphones") { DeviceSettingsView() }
            Tab("Appearance", systemImage: "paintbrush") { AppearanceSettingsView() }
            Tab("About", systemImage: "info.circle") { AboutSettingsView() }
        }
        .frame(width: 500)
        .capturesSceneActions()
    }
}

// MARK: - General

private struct GeneralSettingsView: View {
    @AppStorage(AppPreferences.Key.openWindowAtLaunch) private var openWindowAtLaunch = false
    @State private var launchAtLogin = LaunchAtLoginService.isEnabled
    @State private var launchError: String?

    var body: some View {
        Form {
            Section {
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enabled in
                        do {
                            try LaunchAtLoginService.setEnabled(enabled)
                            launchError = nil
                        } catch {
                            launchError = error.localizedDescription
                            launchAtLogin = LaunchAtLoginService.isEnabled
                        }
                    }
                if LaunchAtLoginService.requiresApproval {
                    LabeledContent("Approval needed") {
                        Button("Open Login Items…") { LaunchAtLoginService.openLoginItemsSettings() }
                    }
                }
                if let launchError {
                    Text(launchError).foregroundStyle(.red).font(.caption)
                }
            }
            Section("Startup") {
                Toggle(isOn: $openWindowAtLaunch) {
                    Text("Open the BlueToothPins window at launch")
                    Text("BlueToothPins otherwise starts quietly in the menu bar.")
                }
            }
            Section("Behavior") {
                LabeledContent("Pairing") {
                    Button("Open Bluetooth Settings…") { SystemBluetoothSettings.open() }
                }
                Text("New devices are paired in System Settings. Once paired, they appear here automatically.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Menu Bar

private struct MenuBarSettingsView: View {
    @Environment(AppState.self) private var appState
    @AppStorage(AppPreferences.Key.showPrimaryIcon) private var showPrimaryIcon = true
    @AppStorage(AppPreferences.Key.shortcutsEnabled) private var shortcutsEnabled = true
    @AppStorage(AppPreferences.Key.clickAction) private var clickAction: ShortcutClickAction = .toggleConnection
    @AppStorage(AppPreferences.Key.showNamesInMenuBar) private var showNames = false

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $showPrimaryIcon) {
                    Text("Show BlueToothPins icon")
                    Text("When hidden, open BlueToothPins from Finder or Spotlight to show its window.")
                }
                Toggle("Show device shortcuts", isOn: $shortcutsEnabled)
            }
            Section("Device Shortcuts") {
                Picker("Clicking a shortcut", selection: $clickAction) {
                    ForEach(ShortcutClickAction.allCases) { Text($0.displayName).tag($0) }
                }
                Toggle("Show device names next to icons", isOn: $showNames)
                Text("Right-click or Option-click a shortcut to show its menu.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .disabled(!shortcutsEnabled)

            Section("Favorites") {
                if appState.favorites.isEmpty {
                    Text("Star devices in the BlueToothPins window to add menu bar shortcuts.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(appState.favorites) { device in
                        Toggle(isOn: appState.showsInMenuBarBinding(for: device)) {
                            HStack(spacing: 8) {
                                SystemDeviceIcon(icon: device.icon, size: 13)
                                    .frame(width: 18)
                                Text(device.name)
                            }
                        }
                    }
                }
            }
            .disabled(!shortcutsEnabled)
        }
        .formStyle(.grouped)
    }
}

// MARK: - Devices

private struct DeviceSettingsView: View {
    @AppStorage(AppPreferences.Key.autoCategorize) private var autoCategorize = true
    @AppStorage(AppPreferences.Key.useNameHints) private var useNameHints = true
    @Environment(AppState.self) private var appState
    @AppStorage(AppPreferences.Key.showUnavailable) private var showUnavailable = true
    @AppStorage(AppPreferences.Key.showNeverConnected) private var showNeverConnected = false

    var body: some View {
        Form {
            Section("Categorization") {
                Toggle(isOn: $autoCategorize) {
                    Text("Categorize devices automatically")
                    Text("Uses the Bluetooth device class and advertised services. You can always override a device’s category.")
                }
                Toggle(isOn: $useNameHints) {
                    Text("Use device names as hints")
                    Text("Recognizes names such as “AirPods” or “Keyboard” for more accurate icons.")
                }
                .disabled(!autoCategorize)
            }
            Section("Device List") {
                Toggle("Show unavailable devices", isOn: $showUnavailable)
                Toggle(isOn: $showNeverConnected) {
                    Text("Show devices never connected over Bluetooth")
                    Text("Includes devices paired through iCloud for features like Instant Hotspot and Handoff, which System Settings hides.")
                }
                // The device list is filtered in AppState, so rebuild it right away.
                .onChange(of: showNeverConnected) { appState.refresh() }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Appearance

private struct AppearanceSettingsView: View {
    @AppStorage(AppPreferences.Key.showAudioBadge) private var showAudioBadge = true
    @AppStorage(AppPreferences.Key.animateConnecting) private var animateConnecting = true
    @AppStorage(AppPreferences.Key.showBatteryInPopover) private var showBattery = true

    private let sample = DeviceIcon(category: .headphones, variant: 0)

    var body: some View {
        Form {
            Section("Menu Bar Icons") {
                Toggle("Mark the current sound output with a dot", isOn: $showAudioBadge)
                Toggle("Pulse icon while connecting", isOn: $animateConnecting)
                LabeledContent("Preview") {
                    HStack(spacing: 14) {
                        preview("Connected")
                        preview("Disconnected").opacity(0.4)
                        preview("Unavailable").opacity(0.25)
                    }
                }
            }
            Section("Popover") {
                Toggle("Show battery levels", isOn: $showBattery)
            }
        }
        .formStyle(.grouped)
    }

    private func preview(_ label: String) -> some View {
        VStack(spacing: 3) {
            SystemDeviceIcon(icon: sample, size: 15)
                .frame(height: 18)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

// MARK: - About

private struct AboutSettingsView: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "Version \(short) (\(build))"
    }

    var body: some View {
        VStack(spacing: 14) {
            DeviceIconView(icon: DeviceCategory.generic.defaultIcon, size: 64)
                .foregroundStyle(Color.accentColor)
            Text("BlueToothPins")
                .font(.title2.weight(.semibold))
            Text(version)
                .foregroundStyle(.secondary)
            Text("One-click Bluetooth connections from your menu bar, with an icon library designed for each kind of device.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 360)
            Divider().frame(maxWidth: 300)
            VStack(spacing: 4) {
                Text("Credits").font(.headline)
                Text("Built with SwiftUI, AppKit, IOBluetooth and CoreAudio.\nOriginal device icons designed for this app.")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            VStack(spacing: 4) {
                Text("Support").font(.headline)
                Text("If a device won’t connect, make sure it’s powered on, in range, and paired in System Settings › Bluetooth.")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 360)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity)
    }
}
