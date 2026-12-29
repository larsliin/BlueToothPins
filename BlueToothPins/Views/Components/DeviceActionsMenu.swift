import SwiftUI

/// Shared contextual actions for a device, used in list rows, the panel and the detail view.
struct DeviceActionsMenu: View {
    @Environment(AppState.self) private var appState
    let device: BluetoothDevice

    var body: some View {
        switch device.connectionState {
        case .connected:
            Button("Disconnect") { appState.disconnect(device.id) }
            if device.isAudioDevice && !device.isActiveAudioOutput {
                Button("Use as Sound Output") { appState.useAsSoundOutput(device.id) }
            }
        case .disconnected:
            Button("Connect") { appState.connect(device.id) }
        case .connecting, .disconnecting, .unavailable:
            EmptyView()
        }

        Divider()

        Button(device.isFavorite ? "Unpin" : "Pin") {
            appState.toggleFavorite(device.id)
        }
        if device.isFavorite {
            Toggle("Show in Menu Bar", isOn: appState.showsInMenuBarBinding(for: device))
        }
        Toggle("Show in Menu Bar Panel", isOn: appState.showsInPopoverBinding(for: device))

        if !device.isPaired {
            Divider()
            Button("Forget Device", role: .destructive) { appState.forget(device.id) }
        }
    }
}

extension AppState {
    /// Binds a toggle to a device's "Show in menu bar" setting.
    func showsInMenuBarBinding(for device: BluetoothDevice) -> Binding<Bool> {
        Binding(get: { device.showsInMenuBar }, set: { self.setShowsInMenuBar(device.id, $0) })
    }

    /// Binds a toggle to a device's "Show in menu bar panel" setting.
    func showsInPopoverBinding(for device: BluetoothDevice) -> Binding<Bool> {
        Binding(get: { device.showsInPopover }, set: { self.setShowsInPopover(device.id, $0) })
    }
}
