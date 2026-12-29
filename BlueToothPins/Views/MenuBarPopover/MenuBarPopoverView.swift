import SwiftUI

/// Layout metrics matched to the system Bluetooth module in Control Center.
private enum PanelMetrics {
    static let width: CGFloat = 306
    /// Inset of text and icons from the panel edge.
    static let contentInset: CGFloat = 13
    /// Inset of the hover highlight from the panel edge.
    static let highlightInset: CGFloat = 5
    static let highlightRadius: CGFloat = 8
    static let deviceRowHeight: CGFloat = 32
    static let menuRowHeight: CGFloat = 26
    static let iconSize: CGFloat = 26
    static let iconSpacing: CGFloat = 8
    static let sectionSpacing: CGFloat = 5
    /// Above this many device rows the list scrolls instead of growing.
    static let maxVisibleRows = 10
}

/// The panel shown from the primary menu bar icon, styled like the system Bluetooth menu:
/// every paired device is listed, connected devices get an accent-filled circle, and clicking a
/// row connects or disconnects it. Hovering a row reveals a pin to make it a favorite.
struct MenuBarPopoverView: View {
    @Environment(AppState.self) private var appState
    @AppStorage(AppPreferences.Key.showBatteryInPopover) private var showBattery = true

    private var otherDevices: [BluetoothDevice] {
        appState.devices
            .filter { !$0.isFavorite && $0.isPaired && $0.showsInPopover }
            .sorted { BluetoothDevice.connectedThenByName($0, $1) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            PanelDivider()

            Group {
                if !appState.isBluetoothPoweredOn {
                    infoText("Bluetooth is off.")
                } else if !appState.devices.contains(where: \.showsInPopover) {
                    infoText("No devices.")
                } else {
                    deviceList
                }
            }
            .padding(.vertical, PanelMetrics.sectionSpacing)

            PanelDivider()
            VStack(spacing: 0) {
                closingMenuItem("Bluetooth Settings…") { SystemBluetoothSettings.open() }
                closingMenuItem("Open BlueToothPins…") { appState.showMainWindow() }
                closingMenuItem("Settings…") { appState.showSettings() }
            }
            .padding(.vertical, PanelMetrics.sectionSpacing)

            PanelDivider()
            PanelMenuItem("Quit BlueToothPins") {
                NSApp.terminate(nil)
            }
            .padding(.vertical, PanelMetrics.sectionSpacing)
        }
        .frame(width: PanelMetrics.width)
        .capturesSceneActions()
    }

    // MARK: Sections

    private var header: some View {
        HStack {
            Text("Bluetooth")
                .font(.system(size: 13, weight: .bold))
            Spacer()
            if !appState.isBluetoothPoweredOn {
                Text("Off")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, PanelMetrics.contentInset)
        .frame(height: 42)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var deviceList: some View {
        let favorites = appState.favorites.filter(\.showsInPopover)
        let others = otherDevices
        let rows = VStack(alignment: .leading, spacing: 0) {
            if favorites.isEmpty {
                deviceRows(others)
            } else {
                sectionTitle("Pinned")
                deviceRows(favorites)
                if !others.isEmpty {
                    sectionTitle("Devices")
                    deviceRows(others)
                }
            }
        }

        if favorites.count + others.count > PanelMetrics.maxVisibleRows {
            ScrollView { rows }
                .scrollIndicators(.never)
                .frame(height: CGFloat(PanelMetrics.maxVisibleRows) * PanelMetrics.deviceRowHeight)
        } else {
            rows
        }
    }

    private func deviceRows(_ devices: [BluetoothDevice]) -> some View {
        ForEach(devices) { PanelDeviceRow(device: $0, showBattery: showBattery) }
    }

    /// A menu item that closes the panel before running its action (e.g. opening a window).
    private func closingMenuItem(_ title: String, action: @escaping () -> Void) -> some View {
        PanelMenuItem(title) {
            appState.menuBar.closePopover()
            action()
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, PanelMetrics.contentInset)
            .frame(height: 22, alignment: .bottom)
            .padding(.bottom, 2)
            .accessibilityAddTraits(.isHeader)
    }

    private func infoText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(.secondary)
            .padding(.horizontal, PanelMetrics.contentInset)
            .frame(minHeight: PanelMetrics.menuRowHeight)
    }
}

// MARK: - Device row

private struct PanelDeviceRow: View {
    @Environment(AppState.self) private var appState
    let device: BluetoothDevice
    let showBattery: Bool
    @State private var isHovering = false

    private var accessibilityText: String { device.name + ", " + device.statusSummary }
    private var accessibilityHintText: String {
        device.isConnected ? "Disconnects the device" : "Connects the device"
    }
    private var favoriteActionName: String {
        device.isFavorite ? "Unpin" : "Pin"
    }

    private var rowContent: some View {
        HStack(spacing: PanelMetrics.iconSpacing) {
            CircularDeviceIcon(device: device, size: PanelMetrics.iconSize)
            Text(device.name)
                .font(.system(size: 13))
                .lineLimit(1)
            Spacer(minLength: 4)
            trailing
        }
        .padding(.horizontal, PanelMetrics.contentInset - PanelMetrics.highlightInset)
        .frame(height: PanelMetrics.deviceRowHeight)
        .background(HoverHighlight(isHovering: isHovering))
        .contentShape(Rectangle())
        .padding(.horizontal, PanelMetrics.highlightInset)
    }

    var body: some View {
        rowContent
            .onHover { isHovering = $0 }
            .onTapGesture { appState.toggleConnection(device.id) }
            .contextMenu { DeviceActionsMenu(device: device) }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(accessibilityText)
            .accessibilityHint(accessibilityHintText)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(named: favoriteActionName) {
                appState.toggleFavorite(device.id)
            }
    }

    @ViewBuilder
    private var trailing: some View {
        if device.isActiveAudioOutput, !device.connectionState.isBusy {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .accessibilityLabel("Sound output")
        }
        if device.connectionState.isBusy {
            ProgressView().controlSize(.mini)
        } else if showBattery, device.isConnected, let level = device.batteryLevel, !isHovering {
            Text("\(level)%")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        if isHovering || device.isFavorite {
            FavoriteButton(device: device)
        }
    }
}

/// Pin toggle for adding or removing a favorite. Works for connected and disconnected devices.
struct FavoriteButton: View {
    @Environment(AppState.self) private var appState
    let device: BluetoothDevice

    var body: some View {
        Button {
            appState.toggleFavorite(device.id)
        } label: {
            // Pin glyph, as used for pinning in Messages, Notes and Safari.
            Image(systemName: device.isFavorite ? "pin.fill" : "pin")
                .font(.system(size: 11))
                .foregroundStyle(device.isFavorite ? Color.secondary : Color.secondary.opacity(0.8))
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(device.isFavorite ? "Unpin" : "Pin")
        .accessibilityLabel(device.isFavorite ? "Unpin \(device.name)" : "Pin \(device.name)")
    }
}

/// Circular icon in the style of the system Bluetooth menu: an SF Symbol glyph that stays the
/// same in every state, white on an accent circle when connected and dark on a grey circle otherwise.
struct CircularDeviceIcon: View {
    let device: BluetoothDevice
    var size: CGFloat = 26

    var body: some View {
        let connected = device.isConnected
        SystemDeviceIcon(icon: device.icon, size: (size * 0.5).rounded(), weight: .medium)
            .foregroundStyle(connected ? Color.white : Color.primary)
            .frame(width: size, height: size)
            .background(Circle().fill(connected ? Color.accentColor : Color.primary.opacity(0.1)))
            .opacity(device.connectionState == .unavailable ? 0.45 : 1)
            .accessibilityHidden(true)
    }
}

// MARK: - Menu items

/// A plain text menu row with a hover highlight, like "Bluetooth Settings…" in the system menu.
/// Clicking blinks the highlight once before running the action, the way `NSMenu` confirms a choice.
private struct PanelMenuItem: View {
    let title: String
    let action: () -> Void
    @State private var isHovering = false
    /// Forces the highlight on or off during the click blink; `nil` follows the hover state.
    @State private var blinkHighlight: Bool?

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    private var label: some View {
        Text(title)
            .font(.system(size: 13))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, PanelMetrics.contentInset - PanelMetrics.highlightInset)
            .frame(height: PanelMetrics.menuRowHeight)
            .background(HoverHighlight(isHovering: blinkHighlight ?? isHovering))
            .contentShape(Rectangle())
    }

    /// Blinks the highlight off and back on, then runs the action after the short pause.
    private func performWithBlink() {
        guard blinkHighlight == nil else { return }
        Task {
            blinkHighlight = false
            try? await Task.sleep(for: .milliseconds(70))
            blinkHighlight = true
            try? await Task.sleep(for: .milliseconds(90))
            action()
            blinkHighlight = nil
        }
    }

    var body: some View {
        label
            .onTapGesture(perform: performWithBlink)
            .padding(.horizontal, PanelMetrics.highlightInset)
            .onHover { isHovering = $0 }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
    }
}

private struct HoverHighlight: View {
    let isHovering: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: PanelMetrics.highlightRadius, style: .continuous)
            .fill(isHovering ? Color.primary.opacity(0.1) : .clear)
    }
}

private struct PanelDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.12))
            .frame(height: 1)
            .padding(.horizontal, PanelMetrics.contentInset)
    }
}

#Preview("Panel") {
    MenuBarPopoverView()
        .environment(AppState.shared)
        .task { AppState.shared.refresh() }
        .background(.regularMaterial)
}
