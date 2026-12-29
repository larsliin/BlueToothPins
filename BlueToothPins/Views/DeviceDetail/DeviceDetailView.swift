import SwiftUI

/// Detail pane laid out like a System Settings device page: a header row, then grouped
/// sections for menu bar options, appearance and device information.
struct DeviceDetailView: View {
    @Environment(AppState.self) private var appState
    let device: BluetoothDevice
    @State private var isShowingIconPicker = false

    var body: some View {
        Form {
            header
            menuBarSection
            appearanceSection
            infoSection
        }
        .formStyle(.grouped)
        .navigationTitle(device.name)
        .toolbar {
            ToolbarItem {
                Menu("Actions", systemImage: "ellipsis.circle") {
                    DeviceActionsMenu(device: device)
                }
            }
        }
    }

    // MARK: Header

    private var header: some View {
        Section {
            HStack(spacing: 14) {
                DeviceTile(device: device, size: 56)
                VStack(alignment: .leading, spacing: 3) {
                    Text(device.name)
                        .font(.title3.weight(.semibold))
                        .textSelection(.enabled)
                    ConnectionStatusLabel(device: device)
                }
                Spacer()
                ConnectButton(device: device)
            }
            .padding(.vertical, 4)

            if device.isConnected && device.isAudioDevice && !device.isActiveAudioOutput {
                LabeledContent("Sound output") {
                    Button("Use as Sound Output") { appState.useAsSoundOutput(device.id) }
                }
            }
        }
    }

    // MARK: Menu bar

    private var menuBarSection: some View {
        Section("Menu Bar") {
            Toggle(isOn: Binding(
                get: { device.isFavorite },
                set: { appState.setFavorite(device.id, $0) }
            )) {
                Text("Pinned")
                Text("Pinned devices appear first and can get their own menu bar icon.")
            }
            Toggle(isOn: appState.showsInMenuBarBinding(for: device)) {
                Text("Show in menu bar")
                Text("Click the icon to connect or disconnect. Right-click for more options.")
            }
            .disabled(!device.isFavorite)
            Toggle(isOn: appState.showsInPopoverBinding(for: device)) {
                Text("Show in menu bar panel")
                Text("Lists the device in the panel shown from the Bluetooth menu bar icon.")
            }
        }
    }

    // MARK: Appearance

    private var appearanceSection: some View {
        Section("Appearance") {
            LabeledContent {
                Button("Choose…") { isShowingIconPicker = true }
                    .popover(isPresented: $isShowingIconPicker, arrowEdge: .bottom) {
                        ScrollView {
                            IconPickerView(selection: device.icon, preferredCategory: device.category) { icon in
                                appState.setIcon(device.id, icon)
                                isShowingIconPicker = false
                            }
                            .padding(16)
                        }
                        .frame(width: 400, height: 440)
                    }
            } label: {
                HStack(spacing: 10) {
                    DeviceIconView(icon: device.icon, size: 28)
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 30, height: 30)
                        .background(Color.accentColor.opacity(0.14),
                                    in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Icon")
                        Text(device.icon.variantName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    // MARK: Info

    private var infoSection: some View {
        Section("Information") {
            InfoRow("Type", device.category.displayName)
            InfoRow("Address", device.address)
            InfoRow("Manufacturer", device.manufacturer ?? "Unknown")
            if let classDescription = device.classDescription {
                InfoRow("Device Class", classDescription)
            }
            InfoRow("Profiles", device.profiles.isEmpty ? "—" : device.profiles.joined(separator: ", "))
            InfoRow("Battery", device.batteryLevel.map { "\($0)%" } ?? "Not reported")
            InfoRow("Audio", audioDescription)
            InfoRow("Paired", device.isPaired ? "Yes" : "No")
        }
    }

    private var audioDescription: String {
        if device.isActiveAudioOutput { return "Current sound output" }
        if device.isAudioDevice { return "Available as audio device" }
        return device.category.isAudioCategory && !device.isConnected ? "Not connected" : "—"
    }
}

private struct InfoRow: View {
    let label: String
    let value: String

    init(_ label: String, _ value: String) {
        self.label = label
        self.value = value
    }

    var body: some View {
        LabeledContent(label) {
            Text(value)
                .textSelection(.enabled)
        }
    }
}
