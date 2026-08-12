import SwiftUI

/// Lorem has no scenes of its own: the menu bar item is the app, and windows are
/// created on demand by `AppDelegate`. `Settings` exists so the app still has a
/// scene to satisfy the `App` protocol; the real settings window is opened from
/// the menu.
@main
struct LoremApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // The app's one Settings window. Without the model injected here,
        // SettingsView traps the moment it is shown.
        Settings {
            SettingsView()
                .environment(appDelegate.model)
        }
        // SwiftUI builds the menu bar itself and replaces anything installed
        // during launch, so the editing commands have to be declared here. The
        // style editor is unusable from the keyboard without them.
        .commands {
            TextEditingCommands()
        }
    }
}
