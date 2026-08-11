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

        // Installed up front rather than when a window opens, so the standard
        // editing shortcuts are live the moment one appears.
        NSApp.mainMenu = MainMenu.make(
            settingsAction: #selector(showSettingsFromMenu),
            target: self
        )
        NSApp.windowsMenu = NSApp.mainMenu?.items.last?.submenu

        menuBarController = MenuBarController(
            model: model,
            openLibrary: { [weak self] in self?.showLibraryWindow() },
            openSettings: { [weak self] in self?.showSettingsWindow() }
        )

        Diagnostics.log("launched: styles=\(model.styles.count) selected=\(model.selectedStyle != nil)")

        observeWindowChanges()
    }

    /// The app keeps running with no windows open; the menu bar item is the app.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    @objc private func showSettingsFromMenu() {
        showSettingsWindow()
    }

    // MARK: - Windows

    private func showLibraryWindow() {
        if libraryWindowController == nil {
            let window = makeWindow(
                title: "Lorem",
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                autosaveName: "LibraryWindow",
                content: LibraryView().environment(model)
            )
            window.setContentSize(NSSize(width: 720, height: 480))
            window.contentMinSize = NSSize(width: 560, height: 360)
            libraryWindowController = NSWindowController(window: window)
        }

        present(libraryWindowController)
    }

    private func showSettingsWindow() {
        if settingsWindowController == nil {
            let window = makeWindow(
                title: "Lorem Settings",
                styleMask: [.titled, .closable],
                autosaveName: "SettingsWindow",
                content: SettingsView()
            )
            settingsWindowController = NSWindowController(window: window)
        }

        present(settingsWindowController)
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
        window.center()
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
