import SwiftUI

/// Lorem has no scenes of its own: the menu bar item is the app, and windows are
/// created on demand by `AppDelegate`. `Settings` exists so the app still has a
/// scene to satisfy the `App` protocol; the real settings window is opened from
/// the menu.
@main
struct LoremApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // A scene is required, and Settings is the least intrusive one. Its own
        // menu item is replaced below so this window can never open: the app
        // delegate hosts the single Settings window, because from the menu bar
        // Lorem is an accessory app with no app menu to route through.
        Settings {
            EmptyView()
        }
        // SwiftUI builds the menu bar itself and replaces anything installed
        // during launch, so commands have to be declared here. Without the
        // editing commands the style editor cannot be operated from the
        // keyboard at all.
        .commands {
            TextEditingCommands()

            CommandGroup(replacing: .appSettings) {
                Button("Settings…") {
                    appDelegate.showSettingsWindow()
                }
                .keyboardShortcut(",", modifiers: .command)
            }

            // Duplicate, Export and Delete existed only in the sidebar's
            // context menu, which cannot be reached from the keyboard at all.
            // Docs/ACCEPTANCE_CRITERIA.md requires every control to be
            // keyboard accessible, so they get real menu commands.
            CommandGroup(replacing: .newItem) {
                Button("New Style") {
                    appDelegate.newStyle()
                }
                .keyboardShortcut("n", modifiers: .command)
            }

            CommandGroup(replacing: .importExport) {
                Button("Import…") {
                    appDelegate.importStyles()
                }
                .keyboardShortcut("i", modifiers: [.command, .shift])

                Button("Export…") {
                    appDelegate.exportSelectedStyle()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(appDelegate.model.selectedLibraryStyle == nil)
            }

            CommandMenu("Style") {
                Button("Duplicate") {
                    appDelegate.duplicateSelectedStyle()
                }
                .keyboardShortcut("d", modifiers: .command)
                .disabled(appDelegate.model.selectedLibraryStyle == nil)

                Divider()

                Button(appDelegate.model.selectedLibraryStyle?.isEnabled == false ? "Enable" : "Disable") {
                    appDelegate.toggleSelectedStyleEnabled()
                }
                .disabled(!appDelegate.canToggleSelectedStyle)

                // No Command-Delete: that is "delete to beginning of line" in
                // every macOS text view, and a menu key equivalent is dispatched
                // before the focused field sees it — so editing sentences and
                // reaching for it would destroy the style instead. The item is
                // still keyboard reachable through the menu bar itself.
                Button("Delete", role: .destructive) {
                    appDelegate.deleteSelectedStyle()
                }
                .disabled(appDelegate.model.selectedLibraryStyle?.isEditable != true)
            }
        }
    }
}
