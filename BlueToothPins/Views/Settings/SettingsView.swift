import SwiftUI

/// Native Settings window: a few toolbar tabs with standard monochrome symbols, like Finder
/// and Safari, each holding a grouped form. About lives in the standard About panel instead.
struct SettingsView: View {
    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") { GeneralSettingsView() }
            Tab("Menu Bar", systemImage: "menubar.rectangle") { MenuBarSettingsView() }
            Tab("Advanced", systemImage: "gearshape.2") { AdvancedSettingsView() }
        }
        .frame(width: 500)
        .capturesSceneActions()
    }
}

/// Secondary footnote text shown under a settings section.
private struct SectionFooter: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}

// MARK: - General

private struct GeneralSettingsView: View {
    @AppStorage(AppPreferences.Key.openWindowAtLaunch) private var openWindowAtLaunch = false
    @AppStorage(AppPreferences.Key.showUnavailable) private var showUnavailable = true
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
                Toggle(isOn: $openWindowAtLaunch) {
                    Text("Open window at launch")
                    Text("Otherwise BlueToothPins starts quietly in the menu bar.")
                }
            } footer: {
                if let launchError {
                    Text(launchError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section("Devices") {
                Toggle("Show unavailable devices", isOn: $showUnavailable)
            }

            Section {
                LabeledContent("Pair a new device") {
                    Button("Open Bluetooth Settings…") { SystemBluetoothSettings.open() }
                }
            } footer: {
                SectionFooter("New devices are paired in System Settings. Once paired, they appear here automatically.")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Menu Bar

private struct MenuBarSettingsView: View {
    @Environment(AppState.self) private var appState
    @AppStorage(AppPreferences.Key.showPrimaryIcon) private var showPrimaryIcon = true
    @AppStorage(AppPreferences.Key.showBatteryInPopover) private var showBattery = true
    @AppStorage(AppPreferences.Key.shortcutsEnabled) private var shortcutsEnabled = true
    @AppStorage(AppPreferences.Key.clickAction) private var clickAction: ShortcutClickAction = .toggleConnection
    @AppStorage(AppPreferences.Key.showNamesInMenuBar) private var showNames = false
    @AppStorage(AppPreferences.Key.showAudioBadge) private var showAudioBadge = true
    @AppStorage(AppPreferences.Key.animateConnecting) private var animateConnecting = true

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $showPrimaryIcon) {
                    Text("Show BlueToothPins in menu bar")
                    Text("When hidden, open BlueToothPins from Finder or Spotlight.")
                }
                Toggle("Show battery levels", isOn: $showBattery)
                    .disabled(!showPrimaryIcon)
            }

            Section {
                Toggle("Show device shortcuts", isOn: $shortcutsEnabled)
                Group {
                    Picker("When clicked", selection: $clickAction) {
                        ForEach(ShortcutClickAction.allCases) { Text($0.displayName).tag($0) }
                    }
                    Toggle("Show device names", isOn: $showNames)
                    Toggle("Mark current sound output", isOn: $showAudioBadge)
                    Toggle("Pulse while connecting", isOn: $animateConnecting)
                }
                .disabled(!shortcutsEnabled)
            } header: {
                Text("Device Shortcuts")
            } footer: {
                SectionFooter("Right-click or Option-click a shortcut to show its menu.")
            }

            Section("Pinned Devices") {
                if appState.favorites.isEmpty {
                    Text("Pin devices in the BlueToothPins window to add menu bar shortcuts.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(appState.favorites) { device in
                        Toggle(isOn: appState.showsInMenuBarBinding(for: device)) {
                            HStack(spacing: 10) {
                                DeviceTile(device: device, size: 26)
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

// MARK: - Advanced

private struct AdvancedSettingsView: View {
    @Environment(AppState.self) private var appState
    @AppStorage(AppPreferences.Key.autoCategorize) private var autoCategorize = true
    @AppStorage(AppPreferences.Key.useNameHints) private var useNameHints = true
    @AppStorage(AppPreferences.Key.showNeverConnected) private var showNeverConnected = false

    var body: some View {
        Form {
            Section {
                Toggle("Categorize devices automatically", isOn: $autoCategorize)
                Toggle(isOn: $useNameHints) {
                    Text("Use device names as hints")
                    Text("Recognizes names such as “AirPods” or “Keyboard” for more accurate icons.")
                }
                .disabled(!autoCategorize)
            } header: {
                Text("Categorization")
            } footer: {
                SectionFooter("Uses the Bluetooth device class and advertised services. You can always change a device’s icon.")
            }

            Section("Device List") {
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
