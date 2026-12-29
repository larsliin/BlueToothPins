import Foundation
import ServiceManagement

/// Wraps `SMAppService.mainApp` for the "Launch at login" setting.
enum LaunchAtLoginService {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    /// Whether macOS requires the user to approve the login item in System Settings.
    static var requiresApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    static func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
