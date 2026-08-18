import AppKit

/// Owns the status item and its menu.
///
/// This is AppKit rather than SwiftUI's `MenuBarExtra` because the menu needs
/// behaviour `MenuBarExtra` does not expose: items revealed by the Option key,
/// and key equivalents that work while those items are hidden.
/// `Docs/IMPLEMENTATION_PLAN.md` sanctions a narrowly scoped `NSStatusItem`
/// coordinator rather than compromising the interaction.
@MainActor
final class MenuBarController: NSObject {
    private let model: AppModel
    private let openLibrary: () -> Void
    private let openSettings: () -> Void

    private let statusItem: NSStatusItem

    /// Internal rather than private so tests can inspect the built menus.
    let menu = NSMenu()

    /// Shown by a secondary click: Copy Previous, Open Lorem, Settings, Quit.
    let secondaryMenu = NSMenu()

    /// The menu currently attached to the status item, or nil when none is.
    /// Internal so tests can check the attach and detach cycle.
    var attachedMenu: NSMenu? { statusItem.menu }

    /// Items revealed only while the Option key is held.
    private var optionRevealedItems: [NSMenuItem] = []
    private var modifierPollTimer: Timer?
    private var confirmationTask: Task<Void, Never>?

    private static let symbolName = "text.alignleft"
    private static let confirmationSymbolName = "checkmark"

    /// The idle symbol and the copy confirmation, drawn onto one canvas size.
    ///
    /// The status item is `variableLength`, so its width follows its image.
    /// Swapping a 16pt-wide symbol for a 13pt-wide tick therefore narrows the
    /// item for the second the confirmation is up, and every icon to its left
    /// slides across and back. Padding both to the larger of the two sizes
    /// keeps the footprint still, so only the glyph changes.
    ///
    /// Neither carries an `accessibilityDescription`, deliberately. The button
    /// has an explicit accessibility label, and a description on the
    /// confirmation image risks VoiceOver announcing the change on its own,
    /// on top of the announcement `confirmCopy(of:)` already posts. Apple does
    /// not document whether it does, so the duplicate is avoided rather than
    /// risked. Verify with VoiceOver before adding one back.
    ///
    /// Internal rather than private so a test can hold the sizes to account.
    static let statusImages: (idle: NSImage, confirmed: NSImage) = {
        let idle = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)
        let confirmed = NSImage(systemSymbolName: confirmationSymbolName, accessibilityDescription: nil)

        let canvas = NSSize(
            width: max(idle?.size.width ?? 0, confirmed?.size.width ?? 0),
            height: max(idle?.size.height ?? 0, confirmed?.size.height ?? 0)
        )

        return (padded(idle, to: canvas), padded(confirmed, to: canvas))
    }()

    /// Centres a symbol on a fixed canvas, leaving it a template image so the
    /// menu bar still tints it for light and dark.
    private static func padded(_ image: NSImage?, to size: NSSize) -> NSImage {
        let canvas = NSImage(size: size)
        guard let image, size.width > 0, size.height > 0 else {
            canvas.isTemplate = true
            return canvas
        }

        canvas.lockFocus()
        image.draw(
            at: NSPoint(x: (size.width - image.size.width) / 2,
                        y: (size.height - image.size.height) / 2),
            from: .zero,
            operation: .sourceOver,
            fraction: 1
        )
        canvas.unlockFocus()
        canvas.isTemplate = true
        return canvas
    }

    init(
        model: AppModel,
        openLibrary: @escaping () -> Void,
        openSettings: @escaping () -> Void
    ) {
        self.model = model
        self.openLibrary = openLibrary
        self.openSettings = openSettings
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()

        configureStatusItem()

        // Enablement is decided when the menu is built, from the model. Left on,
        // AppKit's automatic validation would recompute it by walking the
        // responder chain, which for a status item menu in an accessory app can
        // disable items that are perfectly valid.
        menu.autoenablesItems = false
        menu.delegate = self
        secondaryMenu.autoenablesItems = false
        // Without a delegate, menuDidClose never fires for this menu and the
        // status item keeps it attached — after which every click, primary or
        // not, opens the secondary menu and the main one becomes unreachable.
        secondaryMenu.delegate = self

        // The menu is deliberately not assigned to the status item. A status
        // item that owns a menu shows it for every click and never calls the
        // button's action, which would leave no way to treat a secondary click
        // differently. It is attached only for the duration of a primary click.
        statusItem.button?.action = #selector(statusItemClicked)
        statusItem.button?.target = self
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }

        button.image = Self.statusImages.idle
        button.setAccessibilityLabel("Lorem")

    }

    // MARK: - Status item clicks

    @objc private func statusItemClicked() {
        guard let event = NSApp.currentEvent else {
            showMenu()
            return
        }

        // Control-click is a secondary click on macOS, so it is honoured too.
        let isSecondary = event.type == .rightMouseUp
            || (event.type == .leftMouseUp && event.modifierFlags.contains(.control))

        handleClick(isSecondary: isSecondary)
    }

    /// Split out from the event handling so the routing can be tested.
    func handleClick(isSecondary: Bool) {
        if isSecondary {
            showSecondaryMenu()
        } else {
            showMenu()
        }
    }

    private func showMenu() {
        present(menu)
    }

    private func showSecondaryMenu() {
        MenuBuilder.buildSecondary(
            into: secondaryMenu,
            model: model,
            target: self,
            actions: Self.actions()
        )
        present(secondaryMenu)
    }

    /// Attaches a menu just long enough for the status item to show it, so the
    /// button keeps its highlight. `menuDidClose` detaches it again.
    private func present(_ menu: NSMenu) {
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
    }

    // MARK: - Menu construction

    /// The selectors `MenuBuilder` wires the items to.
    static func actions() -> MenuBuilder.Actions {
        MenuBuilder.Actions(
            selectStyle: #selector(selectStyle(_:)),
            selectAmount: #selector(selectAmount(_:)),
            copy: #selector(copyText),
            copyAgain: #selector(copyAgain),
            openLibrary: #selector(openLibraryWindow),
            openSettings: #selector(openSettingsWindow),
            quit: #selector(quit)
        )
    }

    /// Rebuilt on each open so style and amount checkmarks are always current.
    private func rebuildMenu() {

        optionRevealedItems = MenuBuilder.build(
            into: menu,
            model: model,
            target: self,
            actions: Self.actions()
        )
    }

    // MARK: - Modifier tracking

    /// An open menu runs its own event loop, so modifier changes cannot be
    /// observed with an event monitor. Polling `NSEvent.modifierFlags` from a
    /// timer in the common run loop modes does run during menu tracking.
    private func startPollingModifiers() {
        stopPollingModifiers()

        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                MenuBuilder.setVisible(
                    NSEvent.modifierFlags.contains(.option),
                    for: self.optionRevealedItems
                )
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        modifierPollTimer = timer
    }

    private func stopPollingModifiers() {
        modifierPollTimer?.invalidate()
        modifierPollTimer = nil
    }

    // MARK: - Actions

    @objc private func selectStyle(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID else { return }
        model.selectedStyleID = id
    }

    @objc private func selectAmount(_ sender: NSMenuItem) {
        guard
            let raw = sender.representedObject as? String,
            let amount = GenerationAmount(rawValue: raw)
        else {
            return
        }
        model.selectedAmount = amount
    }

    @objc private func copyText() {
        guard let result = model.copy() else { return }
        confirmCopy(of: result)
    }

    /// Puts the previous result back, without generating anything new.
    ///
    /// Reachable from the menu and from a secondary click on the status item.
    @objc private func copyAgain() {
        guard let result = model.copyAgain() else {
            // Nothing has been copied yet. Silent for sighted users — there is
            // no menu open to show feedback in — but announced for VoiceOver so
            // the secondary click is not a mystery.
            announce("Nothing has been copied yet")
            return
        }
        confirmCopy(of: result, announcement: "Copied the previous text again")
    }

    @objc private func openLibraryWindow() {
        openLibrary()
    }

    @objc private func openSettingsWindow() {
        openSettings()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    // MARK: - Copy confirmation

    /// Briefly swaps the menu bar symbol for a checkmark, and tells VoiceOver.
    /// A symbol swap rather than an animation, so Reduce Motion needs no
    /// special case.
    private func confirmCopy(
        of result: GeneratedText,
        announcement: String? = nil
    ) {
        // The announcement is not part of the preference: switching off the
        // visual confirmation must not take VoiceOver's feedback with it.
        announce(announcement ?? "Copied \(result.amount.displayName) to the clipboard")

        guard model.showsCopyConfirmation else { return }

        confirmationTask?.cancel()
        confirmationTask = Task { [weak self] in
            guard let self, let button = self.statusItem.button else { return }

            button.image = Self.statusImages.confirmed

            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }

            button.image = Self.statusImages.idle
        }
    }

    private func announce(_ message: String) {
        // Posted from the status item, not NSApp: VoiceOver drops announcements
        // from an inactive application object, and an accessory app has no key
        // window.
        //
        // Undocumented, and worth saying so. Apple's only sample posts from
        // NSApp.mainWindow, which is nil here, and it never covers the
        // accessory case. The same goes for .high: Apple defines the priority
        // levels without describing what they do, so whether this interrupts
        // speech in progress is unverified. Both were arrived at empirically
        // and want a pass with VoiceOver actually running.
        NSAccessibility.post(
            element: (statusItem.button as Any?) ?? (NSApp as Any),
            notification: .announcementRequested,
            userInfo: [
                .announcement: message,
                .priority: NSAccessibilityPriorityLevel.high.rawValue,
            ]
        )
    }
}

// MARK: - NSMenuItemValidation

extension MenuBarController: NSMenuItemValidation {
    /// Belt and braces: if automatic validation is ever switched back on, this
    /// answers from the same state the menu was built from rather than letting
    /// the responder chain decide.
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(copyText):
            model.canGenerate
        case #selector(copyAgain):
            model.canCopyAgain
        default:
            true
        }
    }
}

// MARK: - NSMenuDelegate

extension MenuBarController: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        // The secondary menu is built when the click happens, so only the
        // primary one is rebuilt here.
        guard menu === self.menu else { return }
        rebuildMenu()
    }

    func menuWillOpen(_ menu: NSMenu) {
        // Only the primary menu hides items behind the Option key.
        guard menu === self.menu else { return }
        startPollingModifiers()
    }

    func menuDidClose(_ menu: NSMenu) {
        stopPollingModifiers()

        // Detached again so the next secondary click reaches the button action
        // rather than opening the menu.
        statusItem.menu = nil
    }
}
