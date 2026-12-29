import Foundation
import IOBluetooth

/// Errors surfaced to the user when a connection operation fails.
enum ConnectionError: LocalizedError {
    case deviceNotFound
    case bluetoothOff
    case timedOut
    case failed(IOReturn)

    var errorDescription: String? {
        switch self {
        case .deviceNotFound:
            "The device is no longer paired with this Mac. Pair it again in Bluetooth Settings."
        case .bluetoothOff:
            "Bluetooth is turned off. Turn it on in Control Center or Bluetooth Settings."
        case .timedOut:
            "The device didn’t respond. Make sure it’s turned on, charged and within range."
        case .failed(let code):
            Self.explanation(for: code) + " (Error 0x\(String(UInt32(bitPattern: code), radix: 16)))"
        }
    }

    /// Plain-language explanation of a failed connection. The completion status of
    /// `openConnection` is usually a Bluetooth HCI error code (Core Spec, Vol 1, Part F).
    private static func explanation(for code: IOReturn) -> String {
        switch code {
        case 0x04, 0x08, 0x10, 0x22:
            // Page timeout, connection timeout, accept timeout, LMP response timeout.
            "The device didn’t respond. Make sure it’s turned on, charged and within range."
        case 0x09, 0x0A, 0x0D, 0x0F, 0x14, 0x15:
            // Connection limits reached, or the device refused for lack of resources / is shutting down.
            "The device couldn’t accept the connection. It may be turned off, out of range, or connected to another device. Disconnect it from other devices and try again."
        case 0x05, 0x06, 0x0E, 0x18:
            // Authentication failure, missing link key, rejected for security, pairing not allowed.
            "The device rejected the connection. Try removing it in Bluetooth Settings and pairing it again."
        default:
            "The device isn’t available. Make sure it’s turned on, within range and not connected to another device."
        }
    }
}

/// Opens and closes baseband connections to paired devices without blocking the UI.
///
/// Connecting uses the asynchronous form of `IOBluetoothDevice.openConnection(_:)`, which
/// calls `connectionComplete(_:status:)` on the target. For paired audio devices macOS then
/// automatically brings up the audio profiles (A2DP/HFP) on top of the baseband link.
final class ConnectionService: NSObject {
    private static let connectTimeout: Duration = .seconds(20)
    private static let disconnectTimeout: Duration = .seconds(8)

    private var pendingConnects: [String: CheckedContinuation<IOReturn, Never>] = [:]

    func connect(_ device: IOBluetoothDevice) async throws {
        if device.isConnected() { return }
        guard let address = device.addressString else { throw ConnectionError.deviceNotFound }
        let id = DeviceDiscoveryService.normalize(address: address)

        let status: IOReturn = await withCheckedContinuation { continuation in
            // Resolve any stale attempt for the same device first.
            pendingConnects.removeValue(forKey: id)?.resume(returning: kIOReturnAborted)
            pendingConnects[id] = continuation

            let result = device.openConnection(self)
            if result != kIOReturnSuccess {
                pendingConnects.removeValue(forKey: id)?.resume(returning: result)
                return
            }
            Task { [weak self] in
                try? await Task.sleep(for: Self.connectTimeout)
                self?.pendingConnects.removeValue(forKey: id)?.resume(returning: kIOReturnTimeout)
            }
        }

        // "Connection exists" is reported as an error since macOS 10.7 — treat it as success.
        if device.isConnected() { return }
        switch status {
        case kIOReturnSuccess:
            return
        case kIOReturnTimeout:
            throw ConnectionError.timedOut
        default:
            throw ConnectionError.failed(status)
        }
    }

    /// Closes the baseband connection, then waits briefly for the link to actually drop.
    func disconnect(_ device: IOBluetoothDevice) async throws {
        guard device.isConnected() else { return }
        let result = device.closeConnection()
        guard result == kIOReturnSuccess else { throw ConnectionError.failed(result) }

        let deadline = ContinuousClock.now.advanced(by: Self.disconnectTimeout)
        while device.isConnected(), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(250))
        }
        if device.isConnected() { throw ConnectionError.timedOut }
    }

    /// `IOBluetoothDeviceAsyncCallbacks` — invoked on the main run loop when connecting finishes.
    @objc func connectionComplete(_ device: IOBluetoothDevice!, status: IOReturn) {
        guard let address = device?.addressString else { return }
        let id = DeviceDiscoveryService.normalize(address: address)
        pendingConnects.removeValue(forKey: id)?.resume(returning: status)
    }
}

/// IOKit's `kIOReturnTimeout` / `kIOReturnAborted` are C macros that Swift doesn't import.
let kIOReturnTimeout: IOReturn = IOReturn(bitPattern: 0xE00002D6)
let kIOReturnAborted: IOReturn = IOReturn(bitPattern: 0xE00002EB)
