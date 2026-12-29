import AppKit

/// Starts background services at launch and handles reopen events.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Xcode previews launch the app host; don't start Bluetooth or menu bar items there.
        guard ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else { return }
        AppState.shared.start()
        SceneActionBridge.install()
        AppPreferences.hasLaunchedBefore = true
    }

    /// Relaunching the app (Finder, Spotlight) opens the BlueToothPins window — essential when
    /// the primary menu bar icon is hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { AppState.shared.showMainWindow() }
        return true
    }

    /// Keep running in the menu bar after the last window closes.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppState.shared.stop()
    }
}
