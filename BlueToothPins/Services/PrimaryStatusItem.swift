import AppKit
import SwiftUI

/// The app's own menu bar icon. Clicking it shows the device panel, styled like the
/// system Bluetooth module in Control Center: a borderless glass panel anchored under the
/// icon (no popover arrow), dismissed by clicking elsewhere or pressing Escape.
final class PrimaryStatusItem: NSObject {
    private unowned let appState: AppState
    private let statusItem: NSStatusItem
    private var panel: MenuBarPanel?
    private var monitors: [Any] = []
    private var resignObserver: NSObjectProtocol?

    /// Gap between the menu bar and the panel, matching system modules.
    private static let menuBarGap: CGFloat = 6
    private static let cornerRadius: CGFloat = 16

    private var isShown: Bool { panel?.isVisible == true }

    init(appState: AppState) {
        self.appState = appState
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()

        if let button = statusItem.button {
            // The app's own status item stays outlined: menu bar extras use line glyphs, and the
            // knocked-out rune in the filled version loses clarity at menu bar size.
            button.image = IconRenderer.image(for: DeviceIcon(category: .generic, variant: 1), style: .outline, size: 18)
            button.target = self
            button.action = #selector(toggle(_:))
            button.sendAction(on: [.leftMouseDown, .rightMouseDown])
            button.toolTip = "BlueToothPins"
            button.setAccessibilityLabel("BlueToothPins")
        }
    }

    func remove() {
        close()
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    @objc private func toggle(_ sender: Any?) {
        isShown ? close() : show()
    }

    private func show() {
        guard statusItem.button?.window != nil else { return }
        appState.refresh()
        let panel = panel ?? makePanel()
        self.panel = panel

        NSApp.activate()
        position(panel)
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { $0.duration = 0.12; panel.animator().alphaValue = 1 }
        statusItem.button?.highlight(true)
        installDismissMonitors()
    }

    func close() {
        removeDismissMonitors()
        statusItem.button?.highlight(false)
        guard let panel, panel.isVisible else { return }
        NSAnimationContext.runAnimationGroup({ $0.duration = 0.1; panel.animator().alphaValue = 0 },
                                             completionHandler: { panel.orderOut(nil) })
    }

    // MARK: Panel

    private func makePanel() -> MenuBarPanel {
        let hosting = SizeTrackingHostingView(rootView: AnyView(MenuBarPopoverView().environment(appState)))
        hosting.onSizeChange = { [weak self] in
            guard let self, let panel = self.panel, panel.isVisible else { return }
            self.position(panel)
        }

        let glass = NSGlassEffectView()
        glass.cornerRadius = Self.cornerRadius
        glass.contentView = hosting

        let panel = MenuBarPanel(contentRect: NSRect(origin: .zero, size: hosting.fittingSize),
                                 styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.contentView = glass
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.transient, .ignoresCycle, .moveToActiveSpace]
        panel.isReleasedWhenClosed = false
        panel.onEscape = { [weak self] in self?.close() }
        return panel
    }

    /// Anchors the panel's top-left corner under the status item, keeping it on screen.
    private func position(_ panel: NSPanel) {
        guard let buttonWindow = statusItem.button?.window,
              let hosting = (panel.contentView as? NSGlassEffectView)?.contentView else { return }
        let size = hosting.fittingSize
        let anchor = buttonWindow.frame
        var origin = NSPoint(x: anchor.minX, y: anchor.minY - Self.menuBarGap - size.height)
        if let screen = buttonWindow.screen ?? NSScreen.main {
            let visible = screen.visibleFrame
            origin.x = min(max(origin.x, visible.minX + 8), visible.maxX - size.width - 8)
        }
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
    }

    // MARK: Dismissal

    private func installDismissMonitors() {
        removeDismissMonitors()
        // Clicks in other apps.
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }) {
            monitors.append(global)
        }
        // Clicks in this app's other windows (but not the panel or our own status item).
        if let local = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] event in
            guard let self else { return event }
            if event.window !== self.panel && event.window !== self.statusItem.button?.window {
                self.close()
            }
            return event
        }) {
            monitors.append(local)
        }
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
    }

    private func removeDismissMonitors() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
        if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
        resignObserver = nil
    }
}

/// Borderless panel that can become key (for hover, focus and Escape handling).
final class MenuBarPanel: NSPanel {
    var onEscape: (() -> Void)?

    override var canBecomeKey: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        onEscape?()
    }
}

/// Hosting view that reports SwiftUI size changes so the panel can resize and stay anchored.
final class SizeTrackingHostingView: NSHostingView<AnyView> {
    var onSizeChange: (() -> Void)?

    override func invalidateIntrinsicContentSize() {
        super.invalidateIntrinsicContentSize()
        DispatchQueue.main.async { [weak self] in self?.onSizeChange?() }
    }
}
