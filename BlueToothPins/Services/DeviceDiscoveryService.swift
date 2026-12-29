import Foundation
import IOBluetooth

/// A snapshot of one paired Bluetooth Classic device, read through IOBluetooth.
struct DiscoveredDevice: Sendable {
    let id: String
    let name: String
    let isConnected: Bool
    let classOfDevice: UInt32
    let profiles: [String]
    let manufacturer: String?

    /// Whether the address is a Bluetooth LE random static address (two most significant
    /// bits set). Accessories like LE mice and keyboards are bonded under such addresses
    /// when the user pairs them, whereas iCloud-synced Continuity pairings (e.g. an iPhone)
    /// use the device's public address. IOBluetooth reports no class of device or services
    /// for LE devices, so this is the only public signal that they were really paired.
    var hasRandomStaticAddress: Bool {
        guard let firstByte = UInt8(id.prefix(2), radix: 16) else { return false }
        return firstByte & 0xC0 == 0xC0
    }
}

/// Enumerates paired devices and monitors connect/disconnect events.
///
/// Uses only public IOBluetooth API:
/// - `IOBluetoothDevice.pairedDevices()` for the paired list.
/// - `IOBluetoothDevice.register(forConnectNotifications:selector:)` and
///   `register(forDisconnectNotification:selector:)` for live status.
///
/// Note: CoreBluetooth only sees Bluetooth LE peripherals and cannot manage paired Classic
/// audio devices (A2DP/HFP), so IOBluetooth is the correct public API for this app.
final class DeviceDiscoveryService: NSObject {
    /// Called on the main thread whenever the device set or any connection state changes.
    var onChange: (() -> Void)?

    private var devicesByID: [String: IOBluetoothDevice] = [:]
    private var connectNotification: IOBluetoothUserNotification?
    private var disconnectNotifications: [String: IOBluetoothUserNotification] = [:]
    /// Static per-device info (class, services, vendor) cached to avoid repeated SDP parsing.
    private var staticInfoCache: [String: (profiles: [String], manufacturer: String?)] = [:]

    /// Normalizes an address to lowercase, dash-separated form ("aa-bb-cc-dd-ee-ff").
    static func normalize(address: String) -> String {
        address.lowercased().replacingOccurrences(of: ":", with: "-")
    }

    /// Whether the Bluetooth controller is present and powered on.
    var isPoweredOn: Bool {
        guard let controller = IOBluetoothHostController.default() else { return false }
        return controller.powerState == kBluetoothHCIPowerStateON
    }

    func startMonitoring() {
        guard connectNotification == nil else { return }
        connectNotification = IOBluetoothDevice.register(
            forConnectNotifications: self,
            selector: #selector(deviceDidConnect(_:device:))
        )
    }

    func stopMonitoring() {
        connectNotification?.unregister()
        connectNotification = nil
        disconnectNotifications.values.forEach { $0.unregister() }
        disconnectNotifications.removeAll()
    }

    /// Returns the live IOBluetooth object for connection operations.
    func ioDevice(for id: String) -> IOBluetoothDevice? {
        if let device = devicesByID[id] { return device }
        return IOBluetoothDevice(addressString: id)
    }

    /// Reads the current list of paired devices.
    func pairedDevices() -> [DiscoveredDevice] {
        let paired = (IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice]) ?? []
        var result: [DiscoveredDevice] = []
        var seen = Set<String>()

        for device in paired {
            guard let rawAddress = device.addressString else { continue }
            let id = Self.normalize(address: rawAddress)
            guard seen.insert(id).inserted else { continue }
            devicesByID[id] = device

            let connected = device.isConnected()
            if connected { watchDisconnect(of: device, id: id) }

            let info = staticInfo(for: device, id: id)
            let name = device.name ?? device.nameOrAddress ?? rawAddress
            result.append(DiscoveredDevice(
                id: id,
                name: name,
                isConnected: connected,
                classOfDevice: UInt32(device.classOfDevice),
                profiles: info.profiles,
                manufacturer: info.manufacturer ?? DeviceClassifier.manufacturer(fromName: name)
            ))
        }
        // Forget devices that were unpaired.
        devicesByID = devicesByID.filter { seen.contains($0.key) }
        return result
    }

    // MARK: - Notifications

    // IOBluetooth may deliver these notifications on a CoreBluetooth background queue, so
    // both handlers hop to the main thread before touching state or calling `onChange`
    // (which drives AppKit UI such as status items and windows).

    @objc private func deviceDidConnect(_ notification: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        onMain { [self] in
            if let address = device.addressString {
                let id = Self.normalize(address: address)
                devicesByID[id] = device
                watchDisconnect(of: device, id: id)
            }
            onChange?()
        }
    }

    @objc private func deviceDidDisconnect(_ notification: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        onMain { [self] in
            if let address = device.addressString {
                let id = Self.normalize(address: address)
                disconnectNotifications.removeValue(forKey: id)?.unregister()
            }
            onChange?()
        }
    }

    /// Runs `work` immediately if already on the main thread, otherwise dispatches it there.
    private func onMain(_ work: @escaping () -> Void) {
        if Thread.isMainThread {
            work()
        } else {
            DispatchQueue.main.async(execute: work)
        }
    }

    private func watchDisconnect(of device: IOBluetoothDevice, id: String) {
        guard disconnectNotifications[id] == nil else { return }
        disconnectNotifications[id] = device.register(
            forDisconnectNotification: self,
            selector: #selector(deviceDidDisconnect(_:device:))
        )
    }

    // MARK: - SDP service information

    /// Well-known 16-bit service class UUIDs mapped to short profile names.
    private static let profileUUIDs: [(UInt16, String)] = [
        (0x110B, "A2DP"), (0x111E, "HFP"), (0x1108, "HSP"), (0x110E, "AVRCP"),
        (0x1124, "HID"), (0x1812, "HID"), (0x1200, "Device ID"),
    ]

    private func staticInfo(for device: IOBluetoothDevice, id: String) -> (profiles: [String], manufacturer: String?) {
        if let cached = staticInfoCache[id], !cached.profiles.isEmpty { return cached }

        var profiles: [String] = []
        for (uuid16, name) in Self.profileUUIDs where !profiles.contains(name) {
            if let uuid = IOBluetoothSDPUUID(uuid16: uuid16), device.getServiceRecord(for: uuid) != nil {
                profiles.append(name)
            }
        }

        var manufacturer: String?
        if let pnpUUID = IOBluetoothSDPUUID(uuid16: 0x1200),
           let record = device.getServiceRecord(for: pnpUUID),
           let vendor = record.getAttributeDataElement(0x0201)?.getNumberValue()?.intValue {
            let source = record.getAttributeDataElement(0x0205)?.getNumberValue()?.intValue ?? 1
            manufacturer = DeviceClassifier.manufacturer(vendorID: vendor, source: source)
        }

        let info = (profiles: profiles, manufacturer: manufacturer)
        staticInfoCache[id] = info
        return info
    }
}
