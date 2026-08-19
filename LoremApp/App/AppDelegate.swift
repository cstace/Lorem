import AppKit
import SwiftUI

/// Owns the status item and the app's windows.
///
/// Lorem launches as an accessory app: no Dock icon and no window. It becomes a
/// regular app only while a window is open, so that window gets the standard
/// menu bar, and drops back to accessory when the last one closes.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    /// The store is passed explicitly, since `AppModel` deliberately defaults to
    /// no persistence.
    let model = AppModel(userStyles: try? UserStyleStore())

    private var menuBarController: MenuBarController?
    private var libraryWindowController: NSWindowController?
    private var settingsWindowController: NSWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        menuBarController = MenuBarController(
            model: model,
            openLibrary: { [weak self] in self?.showLibraryWindow() },
            openSettings: { [weak self] in self?.showSettingsWindow() }
        )

        observeWindowChanges()
    }

    /// The app keeps running with no windows open; the menu bar item is the app.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Windows

    private func showLibraryWindow() {
        if libraryWindowController == nil {
            // Deliberately untitled here: the window's title is set by the
            // style list's navigationTitle, so it follows the selected
            // category the way Font Book's does. Setting it here too made the
            // two race, and which one you saw depended on timing (D022).
            let window = makeWindow(
                title: "",
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                autosaveName: "LibraryWindow",
                content: LibraryView().environment(model)
            )
            window.contentMinSize = NSSize(width: 560, height: 360)

            // Lets the sidebar run the full height of the window with the
            // toolbar floating over it, the way Notes and Font Book look.
            // Without this the split view starts below the title bar and the
            // sidebar reads as a panel dropped into the window.
            window.styleMask.insert(.fullSizeContentView)
            window.toolbarStyle = .unified
            window.titlebarAppearsTransparent = false

            // Only sized and centred the first time. After that the window
            // comes back where and how the user left it.
            if !window.setFrameUsingName(window.frameAutosaveName) {
                window.setContentSize(NSSize(width: 720, height: 480))
                window.center()
            }

            let controller = NSWindowController(window: window)
            // The controller owns the autosave name once it has the window;
            // leaving it unset here clears the window's own, and resizes stop
            // being remembered.
            controller.windowFrameAutosaveName = "LibraryWindow"
            libraryWindowController = controller
        }

        present(libraryWindowController)
    }

    /// The app's single Settings window.
    ///
    /// Hosted here rather than opened as a SwiftUI `Settings` scene: from the
    /// menu bar the app is an accessory with no app menu, so there is no menu
    /// item to invoke and no responder to receive `showSettingsWindow:`. The
    /// scene's own menu item is replaced in `LoremApp`, so this stays the only
    /// settings window that can ever appear.
    func showSettingsWindow() {
        if settingsWindowController == nil {
            let window = makeWindow(
                title: "Lorem Settings",
                styleMask: [.titled, .closable],
                autosaveName: "SettingsWindow",
                content: SettingsView().environment(model)
            )
            if !window.setFrameUsingName(window.frameAutosaveName) {
                window.center()
            }
            let controller = NSWindowController(window: window)
            controller.windowFrameAutosaveName = "SettingsWindow"
            settingsWindowController = controller
        }

        present(settingsWindowController)
    }

    // MARK: - Menu commands
    //
    // These act on the library window's selection. Each opens the window first
    // where that makes sense, since a command that silently changed the library
    // with nothing on screen would be worse than one that shows its work.

    func newStyle() {
        showLibraryWindow()
        model.librarySelection = model.createStyle().id
    }

    func duplicateSelectedStyle() {
        guard let style = model.selectedLibraryStyle else { return }
        showLibraryWindow()
        model.librarySelection = model.duplicate(style).id
    }

    func deleteSelectedStyle() {
        guard let style = model.selectedLibraryStyle, style.isEditable else { return }
        showLibraryWindow()
        model.pendingDeletion = style
    }

    func toggleSelectedStyleEnabled() {
        guard let style = model.selectedLibraryStyle else { return }
        showLibraryWindow()
        model.setEnabled(!style.isEnabled, for: style)
    }

    func importStyles() {
        showLibraryWindow()
        model.importRequested = true
    }

    func exportSelectedStyle() {
        guard model.selectedLibraryStyle != nil else { return }
        // The window owns the save panel, so it has to be on screen for the
        // request to be answered at all.
        showLibraryWindow()
        model.requestExport()
    }

    /// A style can always be switched on; switching off is refused for the last
    /// enabled one, so the menu item is disabled rather than silently ignored.
    var canToggleSelectedStyle: Bool {
        guard let style = model.selectedLibraryStyle else { return false }
        return !style.isEnabled || model.canDisable(style)
    }

    private func makeWindow(
        title: String,
        styleMask: NSWindow.StyleMask,
        autosaveName: NSWindow.FrameAutosaveName,
        content: some View
    ) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: content))
        window.title = title
        window.styleMask = styleMask
        window.setFrameAutosaveName(autosaveName)
        window.isReleasedWhenClosed = false
        // Position is decided by the caller, which restores the saved frame if
        // there is one. Centring here would overwrite it.
        return window
    }

    private func present(_ controller: NSWindowController?) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        controller?.showWindow(nil)
        controller?.window?.makeKeyAndOrderFront(nil)
    }

    // MARK: - Activation policy

    private func observeWindowChanges() {
        NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            // The closing window is still listed at notification time, so the
            // check waits for the next pass of the run loop.
            Task { @MainActor in
                self?.updateActivationPolicy()
            }
        }
    }

    private func updateActivationPolicy() {
        // Menus and panels cannot become main, so this counts only real windows.
        let hasVisibleWindow = NSApp.windows.contains { $0.isVisible && $0.canBecomeMain }
        NSApp.setActivationPolicy(hasVisibleWindow ? .regular : .accessory)
    }
}
