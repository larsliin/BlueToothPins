import SwiftUI

/// The device management window.
struct MainWindowView: View {
    @Environment(AppState.self) private var appState
    @State private var searchText = ""
    @AppStorage(AppPreferences.Key.showUnavailable) private var showUnavailable = true

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 400)
        } detail: {
            detail
        }
        .searchable(text: $searchText, placement: .sidebar, prompt: "Search")
        .toolbar { toolbar }
        .overlay(alignment: .bottom) {
            if let error = appState.lastError {
                ErrorBanner(message: error) { appState.lastError = nil }
            }
        }
        .animation(.default, value: appState.lastError)
        .frame(minWidth: 720, minHeight: 460)
        .capturesSceneActions()
        .onAppear {
            if appState.selectedDeviceID == nil {
                appState.selectedDeviceID = (appState.favorites.first ?? appState.devices.first)?.id
            }
        }
    }

    // MARK: Sidebar

    @ViewBuilder
    private var sidebar: some View {
        let visible = visibleDevices
        let favorites = visible.filter(\.isFavorite).sorted { $0.favoriteOrder < $1.favoriteOrder }
        let others = visible.filter { !$0.isFavorite }.sorted { BluetoothDevice.connectedThenByName($0, $1) }

        if !appState.isBluetoothPoweredOn {
            bluetoothUnavailable("Bluetooth Is Off", systemImage: "antenna.radiowaves.left.and.right.slash",
                                 description: "Turn on Bluetooth to see and connect your devices.")
        } else if appState.devices.isEmpty {
            bluetoothUnavailable("No Paired Devices", systemImage: "headphones",
                                 description: "Pair a device in System Settings, and it will appear here.")
        } else if visible.isEmpty {
            ContentUnavailableView.search(text: searchText)
        } else {
            @Bindable var appState = appState
            DeviceListView(selection: $appState.selectedDeviceID, favorites: favorites, others: others,
                           canReorder: searchText.isEmpty)
        }
    }

    private func bluetoothUnavailable(_ title: String, systemImage: String, description: String) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            Text(description)
        } actions: {
            Button("Open Bluetooth Settings") { SystemBluetoothSettings.open() }
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let id = appState.selectedDeviceID, let device = appState.device(withID: id) {
            DeviceDetailView(device: device)
        } else {
            ContentUnavailableView("Select a Device", systemImage: "hand.point.left",
                                   description: Text("Choose a device to change its icon and menu bar shortcut."))
        }
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup {
            Button("Refresh", systemImage: "arrow.clockwise") { appState.refresh() }
                .help("Refresh the device list")
                .keyboardShortcut("r")

            Button("Pair New Device…", systemImage: "plus") { SystemBluetoothSettings.open() }
                .help("Pair new devices in System Settings › Bluetooth")

            SettingsLink {
                Label("Settings", systemImage: "gearshape")
            }
            .help("Settings")
        }
    }

    // MARK: Filtering

    private var visibleDevices: [BluetoothDevice] {
        appState.devices.filter { device in
            guard showUnavailable || device.connectionState != .unavailable || device.isFavorite else { return false }
            guard !searchText.isEmpty else { return true }
            return device.name.localizedStandardContains(searchText)
                || device.category.displayName.localizedStandardContains(searchText)
                || (device.manufacturer?.localizedStandardContains(searchText) ?? false)
        }
    }
}
