import CoreAudio
import Foundation

/// Reads Bluetooth audio routing state from CoreAudio.
///
/// A device can be *Bluetooth connected* without being the *active sound output*; this
/// service supplies the second piece of information so the UI can show both.
final class AudioDeviceService {
    /// Called on the main thread when the default output or the device list changes.
    var onChange: (() -> Void)?

    struct Snapshot {
        /// Bluetooth addresses (normalized) of devices CoreAudio currently exposes.
        var audioDeviceAddresses: Set<String> = []
        /// Address of the Bluetooth device that is the current default output, if any.
        var activeOutputAddress: String?
    }

    /// Listens for output and device-list changes for the lifetime of the app.
    func startMonitoring() {
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.onChange?() }
        }
        for selector in [kAudioHardwarePropertyDefaultOutputDevice, kAudioHardwarePropertyDevices] {
            var address = Self.address(selector)
            AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, block)
        }
    }

    func snapshot() -> Snapshot {
        var snapshot = Snapshot()
        for deviceID in allDeviceIDs() where isBluetooth(deviceID) {
            if let address = bluetoothAddress(of: deviceID) {
                snapshot.audioDeviceAddresses.insert(address)
            }
        }
        if let output = defaultOutputDeviceID(), isBluetooth(output) {
            snapshot.activeOutputAddress = bluetoothAddress(of: output)
        }
        return snapshot
    }

    /// Makes the given Bluetooth device the system's default sound output.
    func setAsDefaultOutput(bluetoothID: String) -> Bool {
        guard let deviceID = allDeviceIDs().first(where: {
            isBluetooth($0) && hasOutputStreams($0) && bluetoothAddress(of: $0) == bluetoothID
        }) else { return false }

        var address = Self.address(kAudioHardwarePropertyDefaultOutputDevice)
        var value = deviceID
        let status = AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil,
                                                UInt32(MemoryLayout<AudioDeviceID>.size), &value)
        return status == noErr
    }

    // MARK: - CoreAudio helpers

    private static func address(_ selector: AudioObjectPropertySelector,
                                scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private func allDeviceIDs() -> [AudioDeviceID] {
        var address = Self.address(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        let system = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else { return [] }
        return ids
    }

    private func defaultOutputDeviceID() -> AudioDeviceID? {
        var address = Self.address(kAudioHardwarePropertyDefaultOutputDevice)
        var deviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID)
        return status == noErr && deviceID != 0 ? deviceID : nil
    }

    private func isBluetooth(_ deviceID: AudioDeviceID) -> Bool {
        var address = Self.address(kAudioDevicePropertyTransportType)
        var transport: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &transport) == noErr else { return false }
        return transport == kAudioDeviceTransportTypeBluetooth || transport == kAudioDeviceTransportTypeBluetoothLE
    }

    private func hasOutputStreams(_ deviceID: AudioDeviceID) -> Bool {
        var address = Self.address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeOutput)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &size) == noErr && size > 0
    }

    /// Bluetooth audio device UIDs start with the device address, e.g. "AA-BB-CC-DD-EE-FF:output".
    private func bluetoothAddress(of deviceID: AudioDeviceID) -> String? {
        var address = Self.address(kAudioDevicePropertyDeviceUID)
        var uid: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &uid) == noErr,
              let value = uid?.takeRetainedValue() as String?, value.count >= 17 else { return nil }
        let candidate = DeviceDiscoveryService.normalize(address: String(value.prefix(17)))
        let isAddress = candidate.split(separator: "-").count == 6
        return isAddress ? candidate : nil
    }
}
