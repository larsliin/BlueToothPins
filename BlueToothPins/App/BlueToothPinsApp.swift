import SwiftUI

@main
struct BlueToothPinsApp: App {
    static let mainWindowID = "main"

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var appState = AppState.shared

    init() {
        AppPreferences.registerDefaults()
    }

    /// The BlueToothPins window opens at launch on first run, when the user asked for it, or when
    /// the primary menu bar icon is hidden (otherwise there'd be no visible way in).
    private var presentsMainWindowAtLaunch: Bool {
        !AppPreferences.hasLaunchedBefore || AppPreferences.openWindowAtLaunch || !AppPreferences.showPrimaryIcon
    }

    var body: some Scene {
        Window("BlueToothPins", id: Self.mainWindowID) {
            MainWindowView()
                .environment(appState)
        }
        .defaultSize(width: 880, height: 580)
        .defaultLaunchBehavior(presentsMainWindowAtLaunch ? .presented : .suppressed)
        .commands {
            // The standard About panel, with the app's description and credits added.
            CommandGroup(replacing: .appInfo) {
                Button("About BlueToothPins") {
                    let centered = NSMutableParagraphStyle()
                    centered.alignment = .center
                    NSApplication.shared.orderFrontStandardAboutPanel(options: [
                        .credits: NSAttributedString(
                            string: "One-click Bluetooth connections from your menu bar.\nOriginal device icons designed for this app.",
                            attributes: [
                                .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                                .foregroundColor: NSColor.secondaryLabelColor,
                                .paragraphStyle: centered
                            ]
                        )
                    ])
                }
            }
        }

        // The primary menu bar icon and its popover are managed in AppKit by `MenuBarService`.

        Settings {
            SettingsView()
                .environment(appState)
        }
    }
}
