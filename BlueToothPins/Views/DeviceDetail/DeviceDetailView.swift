import SwiftUI

/// Detail pane: large icon, connection control, menu bar options, icon picker and device info.
struct DeviceDetailView: View {
    @Environment(AppState.self) private var appState
    let device: BluetoothDevice
    @State private var isShowingIconPicker = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                shortcutSection
                iconSection
                infoSection
            }
            .padding(28)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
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
        HStack(alignment: .center, spacing: 20) {
            DeviceTile(device: device, size: 88)
            VStack(alignment: .leading, spacing: 6) {
                Text(device.name)
                    .font(.title2.weight(.semibold))
                    .textSelection(.enabled)
                Text(device.category.displayName)
                    .foregroundStyle(.secondary)
                ConnectionStatusLabel(device: device)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 8) {
                ConnectButton(device: device)
                    .buttonStyle(.borderedProminent)
                if device.isConnected && device.isAudioDevice && !device.isActiveAudioOutput {
                    Button("Use as Sound Output") { appState.useAsSoundOutput(device.id) }
                        .controlSize(.small)
                }
            }
        }
    }

    // MARK: Favorite & menu bar

    private var shortcutSection: some View {
        DetailSection("Menu Bar Shortcut") {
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
        }
    }

    // MARK: Icon

    private var iconSection: some View {
        DetailSection("Icon") {
            HStack(spacing: 12) {
                DeviceIconView(icon: device.icon, size: 24)
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 44, height: 44)
                    .background(Color.accentColor.opacity(0.14),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityHidden(true)
                Text(device.icon.variantName)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Choose Icon…") { isShowingIconPicker = true }
                    .popover(isPresented: $isShowingIconPicker, arrowEdge: .bottom) {
                        ScrollView {
                            IconPickerView(selection: device.icon, preferredCategory: device.category) { icon in
                                appState.setIcon(device.id, icon)
                                isShowingIconPicker = false
                            }
                            .padding(16)
                        }
                        .frame(width: 440, height: 460)
                    }
            }
        }
    }

    // MARK: Info

    private var infoSection: some View {
        DetailSection("Information") {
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

/// A titled, card-like group of controls.
private struct DetailSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            VStack(alignment: .leading, spacing: 12) {
                content
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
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
                .foregroundStyle(.secondary)
        }
    }
}
