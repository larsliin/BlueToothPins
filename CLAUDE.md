# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

BlueToothPins is a macOS menu bar app (`LSUIElement = YES`) for one-click connecting/disconnecting of paired Bluetooth devices. Users "pin" devices, and each pinned device gets its own menu bar icon. Single target, single scheme (`BlueToothPins`), no test target and no third-party dependencies.

## Build & Run

- Inside Xcode, prefer the xcode-tools MCP: `BuildProject`, `XcodeRefreshCodeIssuesInFile` for fast per-file diagnostics, `RunProject` to launch.
- Command line:
  ```sh
  xcodebuild -project BlueToothPins.xcodeproj -scheme BlueToothPins -configuration Debug build
  ```
- A project subagent, `xcode` (`.claude/agents/xcode.md`), handles builds, diagnostics, previews and Apple-doc lookups. Hand it build and fix-up work.
- Installer (DMG) and app icon: use the `make-installer` skill (`.claude/skills/make-installer/SKILL.md`), which drives `scripts/installer/make-installer.sh`. DMGs are written to `releases/` (tracked in git, so they can be pushed).
- There are no tests or linters configured. If tests are added, use Swift Testing (`@Test`, `#expect`).

## Hard Constraints

- **App Store / sandbox**: the app is sandboxed (`ENABLE_APP_SANDBOX = YES`, no outgoing network). Use public APIs only — no `system_profiler`, shelling out, or private selectors/SPI. Bluetooth Classic control must go through public IOBluetooth (CoreBluetooth can't manage paired A2DP/HFP devices).
- **Concurrency**: `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` with approachable concurrency, Swift 5 mode. Everything is main-actor by default; callbacks from AppKit/IOBluetooth that arrive off the type system's view use `MainActor.assumeIsolated`.
- Deployment target is macOS 27.3 — current SwiftUI/AppKit APIs (including Liquid Glass) are available without availability checks.
- **Git workflow**: never commit or push unless the user explicitly asks for it *and* grants permission to push. Finishing a task is not a request to commit. When asked, commit and push directly on `main`; no feature branches or PRs.

## Architecture

Sources live in `BlueToothPins/` (folders: App, Models, Services, Utilities, Views, Resources).

**`AppState` (App/AppState.swift) is the single source of truth.** An `@Observable` singleton (`AppState.shared`) injected into SwiftUI via `.environment`. It owns all services and exposes user intents (`connect`, `setFavorite`, `setIcon`, `moveFavorites`, `forget`, …). Views and AppKit menus call these intents; they never talk to services directly.

**Data flow — `refresh()`**: every change (IOBluetooth connect/disconnect notifications, CoreAudio changes, `UserDefaults` changes, and a 10 s polling task) funnels into `AppState.refresh()`, which:
1. merges live data from `DeviceDiscoveryService` (IOBluetooth), `AudioDeviceService` (CoreAudio routing), and `BatteryService` (IOKit) with persisted `DeviceConfiguration`s;
2. classifies devices (`DeviceClassifier`) and assigns automatic icons, spreading variants so same-category devices look different (persisted once assigned);
3. filters out iCloud/Continuity-only "pairings" (no class of device, no SDP profiles, not a random static LE address, never seen connected) unless pinned or the user opted to show them;
4. keeps pinned-but-unpaired devices visible as `.unavailable`;
5. publishes `devices` and calls `menuBar.sync()`.

Connection operations set a transient `pendingStates` entry (connecting/disconnecting) that overrides the live state until the async operation completes. Errors are shown as a modal `NSAlert` (the menu bar panel is closed first).

**Naming: "Favorites" in code = "Pinned" in UI.** The UI was renamed; code identifiers (`isFavorite`, `favoriteOrder`, `favorites`) were kept, and changing them would break persisted JSON keys.

**Persistence**:
- Per-device config → JSON at `Application Support/BlueToothPins/Devices.json` (`PersistenceService`), keyed by normalized Bluetooth address, never auto-pruned. New fields on `DeviceConfiguration` must be optional or defaulted so old files still decode.
- App preferences → `UserDefaults`, keys and defaults centralized in `AppPreferences` (SwiftUI uses `@AppStorage` with `AppPreferences.Key`; AppKit uses the typed accessors). `registerDefaults()` runs in `BlueToothPinsApp.init`.

**AppKit / SwiftUI split**:
- SwiftUI scenes: the main `Window` (id `"main"`) and `Settings`. Whether the window opens at launch depends on first run / preferences / whether the primary icon is hidden.
- Menu bar is pure AppKit: `MenuBarService` owns one `NSStatusItem` per pinned device (created in reverse order because macOS inserts new items to the left; rebuilt when order changes), plus `PrimaryStatusItem`, which shows a custom borderless glass panel hosting `MenuBarPopoverView` (Control Center–style, not an `NSPopover`).
- `SceneActionBridge` briefly hosts an invisible SwiftUI view at launch to capture `openWindow`/`openSettings` into `AppState`, so AppKit menus can open SwiftUI scenes before any window has appeared.
- `AppDelegate` skips starting services when `XCODE_RUNNING_FOR_PREVIEWS == 1`, and keeps the app alive after the last window closes.

**Icons**: `DeviceIcon` = category + variant index (always use `.clamped` before indexing). `IconLibrary` registers variants per category; glyphs are vector paths authored in code under `Resources/DeviceIcons/`. `DeviceIcon.systemSymbolName` maps variants to SF Symbols where one fits (array order must match `IconLibrary` order); otherwise the custom glyph is drawn. `IconRenderer` produces cached template `NSImage`s for the menu bar. Icons must be original or SF Symbols — no third-party device artwork.
