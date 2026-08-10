import SwiftUI

/// Lorem has no scenes of its own: the menu bar item is the app, and windows are
/// created on demand by `AppDelegate`. `Settings` exists so the app still has a
/// scene to satisfy the `App` protocol; the real settings window is opened from
/// the menu.
@main
struct LoremApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
        }
    }
}
