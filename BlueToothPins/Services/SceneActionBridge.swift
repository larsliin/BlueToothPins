import AppKit
import SwiftUI

/// Captures SwiftUI's `openWindow` / `openSettings` actions at launch so AppKit code (status
/// item menus) can open the BlueToothPins window and Settings before any SwiftUI view has appeared.
///
/// It briefly hosts an empty SwiftUI view in an invisible, click-through panel; the view's
/// `onAppear` stores the actions in `AppState`, after which the panel is removed.
enum SceneActionBridge {
    private static var panel: NSPanel?

    static func install() {
        guard panel == nil, AppState.shared.openMainWindowAction == nil else { return }
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 1, height: 1),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.alphaValue = 0
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(rootView: Color.clear.frame(width: 1, height: 1).capturesSceneActions())
        panel.orderFrontRegardless()
        self.panel = panel

        Task {
            try? await Task.sleep(for: .milliseconds(500))
            self.panel?.orderOut(nil)
            self.panel = nil
        }
    }
}
