import Foundation
import IOKit

/// Best-effort battery levels for connected Bluetooth devices.
///
/// macOS has no public Bluetooth battery API. Many HID accessories (Apple Magic devices,
/// several third-party keyboards, mice and controllers) publish a `BatteryPercent` property
/// in the I/O Registry, which can be read with public IOKit calls. Devices that don't
/// publish it (including most headphones) simply report no battery level.
enum BatteryService {
    /// Returns battery percentages keyed by normalized Bluetooth address.
    static func batteryLevels() -> [String: Int] {
        var levels: [String: Int] = [:]
        for className in ["AppleDeviceManagementHIDEventService", "IOBluetoothHIDDriver"] {
            readServices(className: className) { entry in
                guard let percent = property(entry, "BatteryPercent") as? Int,
                      let rawAddress = property(entry, "DeviceAddress") as? String else { return }
                levels[DeviceDiscoveryService.normalize(address: rawAddress)] = min(max(percent, 0), 100)
            }
        }
        return levels
    }

    private static func readServices(className: String, _ body: (io_registry_entry_t) -> Void) {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(className), &iterator) == KERN_SUCCESS else {
            return
        }
        defer { IOObjectRelease(iterator) }
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            body(entry)
            IOObjectRelease(entry)
        }
    }

    private static func property(_ entry: io_registry_entry_t, _ key: String) -> Any? {
        IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }
}
