import SwiftUI

/// Draws a filled library icon as a template image, tinted by the current foreground style.
struct DeviceIconView: View {
    let icon: DeviceIcon
    var size: CGFloat = 24
    var badge = false

    var body: some View {
        Image(nsImage: IconRenderer.image(for: icon, style: .filled, size: size, badge: badge))
            .renderingMode(.template)
            .accessibilityLabel(icon.category.displayName)
    }
}

/// Draws a device icon as its SF Symbol, so it matches the system's own icons. Falls back to
/// the app's vector glyph when the variant has no symbol or it isn't available on this OS.
struct SystemDeviceIcon: View {
    let icon: DeviceIcon
    /// Point size of the symbol font.
    var size: CGFloat = 13
    var weight: Font.Weight = .regular

    var body: some View {
        Group {
            if let symbol = icon.systemSymbolName,
               NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil {
                Image(systemName: symbol)
                    .font(.system(size: size, weight: weight))
                    .symbolRenderingMode(.monochrome)
            } else {
                DeviceIconView(icon: icon, size: (size * 1.4).rounded())
            }
        }
        .accessibilityLabel(icon.category.displayName)
    }
}

/// A device icon on a soft rounded tile that reflects connection state.
struct DeviceTile: View {
    let device: BluetoothDevice
    var size: CGFloat = 40

    var body: some View {
        let connected = device.isConnected
        // The rendered image already insets its symbol (to ~62% of the image), so the image
        // spans nearly the whole tile; shrinking it further leaves the glyph lost in the tile.
        DeviceIconView(icon: device.icon, size: (size * 0.9).rounded(), badge: device.isActiveAudioOutput)
            .foregroundStyle(connected ? Color.accentColor : Color.primary)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                    .fill(connected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.06))
            )
            .opacity(device.connectionState == .unavailable ? 0.45 : 1)
            .overlay {
                if device.connectionState.isBusy {
                    RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                        .strokeBorder(Color.accentColor.opacity(0.6), lineWidth: 1.5)
                        .phaseAnimator([0.3, 1.0]) { view, phase in
                            view.opacity(phase)
                        } animation: { _ in .easeInOut(duration: 0.6) }
                }
            }
            .accessibilityHidden(true)
    }
}

/// Small colored dot plus status text.
struct ConnectionStatusLabel: View {
    let device: BluetoothDevice

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
            Text(device.connectionState.displayName)
            if device.isConnected, let level = device.batteryLevel {
                BatteryLabel(level: level)
            }
            if device.isActiveAudioOutput {
                Image(systemName: "speaker.wave.2.fill")
                    .accessibilityLabel("Sound output")
            }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }

    private var dotColor: Color {
        switch device.connectionState {
        case .connected: .green
        case .connecting, .disconnecting: .orange
        case .disconnected: .secondary.opacity(0.5)
        case .unavailable: .clear
        }
    }
}

struct BatteryLabel: View {
    let level: Int

    var body: some View {
        Label("\(level)%", systemImage: symbol)
            .labelStyle(.titleAndIcon)
            .foregroundStyle(level <= 15 ? .red : .secondary)
            .accessibilityLabel("Battery \(level) percent")
    }

    private var symbol: String {
        switch level {
        case ..<13: "battery.0percent"
        case ..<38: "battery.25percent"
        case ..<63: "battery.50percent"
        case ..<88: "battery.75percent"
        default: "battery.100percent"
        }
    }
}

/// A dismissible error banner.
struct ErrorBanner: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.callout)
                .lineLimit(3)
            Spacer(minLength: 0)
            Button("Dismiss", systemImage: "xmark", action: onDismiss)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding()
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

/// Connect/disconnect button that reflects in-flight states.
struct ConnectButton: View {
    @Environment(AppState.self) private var appState
    let device: BluetoothDevice

    var body: some View {
        Button {
            appState.toggleConnection(device.id)
        } label: {
            Group {
                if device.connectionState.isBusy {
                    ProgressView().controlSize(.small)
                } else {
                    Text(device.isConnected ? "Disconnect" : "Connect")
                }
            }
            .frame(minWidth: 80)
        }
        .disabled(device.connectionState.isBusy || device.connectionState == .unavailable)
        .accessibilityLabel(device.isConnected ? "Disconnect \(device.name)" : "Connect \(device.name)")
    }
}

extension View {
    /// Stores this view's scene actions in `AppState` so AppKit menus can open SwiftUI windows.
    func capturesSceneActions() -> some View {
        modifier(SceneActionCapture())
    }
}

private struct SceneActionCapture: ViewModifier {
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    func body(content: Content) -> some View {
        content.onAppear {
            let state = AppState.shared
            if state.openMainWindowAction == nil {
                state.openMainWindowAction = { openWindow(id: BlueToothPinsApp.mainWindowID) }
            }
            if state.openSettingsAction == nil {
                state.openSettingsAction = { openSettings() }
            }
        }
    }
}

/// Opens System Settings › Bluetooth, where new devices are paired.
enum SystemBluetoothSettings {
    static func open() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings") {
            NSWorkspace.shared.open(url)
        }
    }
}
