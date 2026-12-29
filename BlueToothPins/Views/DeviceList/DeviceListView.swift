import SwiftUI

/// Sidebar list: favorites (drag to reorder) followed by other devices.
struct DeviceListView: View {
    @Environment(AppState.self) private var appState
    @Binding var selection: String?
    let favorites: [BluetoothDevice]
    let others: [BluetoothDevice]
    /// Reordering is only offered when the list isn't filtered or searched.
    let canReorder: Bool

    var body: some View {
        List(selection: $selection) {
            if !favorites.isEmpty {
                Section("Favorites") {
                    rows(favorites)
                        .onMove(perform: canReorder ? { appState.moveFavorites(from: $0, to: $1) } : nil)
                }
            }
            section("Connected", others.filter(\.isConnected))
            section("Previously Connected", others.filter { !$0.isConnected })
        }
        .listStyle(.sidebar)
    }

    @ViewBuilder
    private func section(_ title: String, _ devices: [BluetoothDevice]) -> some View {
        if !devices.isEmpty {
            Section(title) { rows(devices) }
        }
    }

    private func rows(_ devices: [BluetoothDevice]) -> some DynamicViewContent {
        ForEach(devices) { device in
            DeviceRowView(device: device).tag(device.id)
        }
    }
}

struct DeviceRowView: View {
    let device: BluetoothDevice

    var body: some View {
        HStack(spacing: 12) {
            DeviceTile(device: device, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(device.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                ConnectionStatusLabel(device: device)
                    .font(.caption)
            }
            Spacer(minLength: 4)
            FavoriteButton(device: device)
        }
        .padding(.vertical, 4)
        .contextMenu { DeviceActionsMenu(device: device) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(device.name), \(device.category.displayName), \(device.statusSummary)")
    }
}
