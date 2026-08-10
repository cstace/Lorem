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

    /// Internal rather than private so tests can inspect the built menu.
    let menu = NSMenu()

    /// Items revealed only while the Option key is held.
    private var optionRevealedItems: [NSMenuItem] = []
    private var modifierPollTimer: Timer?
    private var confirmationTask: Task<Void, Never>?

    private static let symbolName = "text.alignleft"
    private static let confirmationSymbolName = "checkmark"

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
        statusItem.menu = menu
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }

        button.image = NSImage(
            systemSymbolName: Self.symbolName,
            accessibilityDescription: "Lorem"
        )
        button.image?.isTemplate = true
        button.setAccessibilityLabel("Lorem")
    }

    // MARK: - Menu construction

    /// The selectors `MenuBuilder` wires the items to.
    static func actions() -> MenuBuilder.Actions {
        MenuBuilder.Actions(
            selectStyle: #selector(selectStyle(_:)),
            selectAmount: #selector(selectAmount(_:)),
            copy: #selector(copyText),
            copyAgain: #selector(copyAgain),
            regenerate: #selector(regenerate),
            openLibrary: #selector(openLibraryWindow),
            openSettings: #selector(openSettingsWindow),
            quit: #selector(quit)
        )
    }

    deinit {
        Diagnostics.log("MenuBarController deinit — menu item targets are now nil")
    }

    /// Rebuilt on each open so style and amount checkmarks are always current.
    private func rebuildMenu() {
        Diagnostics.log("menu rebuilt (delegate alive)")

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
        Diagnostics.log("copyText invoked")

        guard let result = model.copy() else {
            Diagnostics.log("copy returned nil: styles=\(model.styles.count) selected=\(model.selectedStyle != nil)")
            return
        }

        Diagnostics.log("copy produced \(result.value.count) characters")
        confirmCopy(of: result)
    }

    /// Puts the previous result back, without generating anything new.
    @objc private func copyAgain() {
        guard let result = model.copyAgain() else { return }
        confirmCopy(of: result, announcement: "Copied the previous text again")
    }

    /// Regenerate produces a new variation and copies it. In a system menu the
    /// menu closes on selection, so an unseen preview update would be a no-op.
    @objc private func regenerate() {
        copyText()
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
        announce(announcement ?? "Copied \(result.amount.displayName) to the clipboard")

        confirmationTask?.cancel()
        confirmationTask = Task { [weak self] in
            guard let self, let button = self.statusItem.button else { return }

            button.image = NSImage(
                systemSymbolName: Self.confirmationSymbolName,
                accessibilityDescription: "Copied"
            )
            button.image?.isTemplate = true

            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }

            button.image = NSImage(
                systemSymbolName: Self.symbolName,
                accessibilityDescription: "Lorem"
            )
            button.image?.isTemplate = true
        }
    }

    private func announce(_ message: String) {
        NSAccessibility.post(
            element: NSApp as Any,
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
        case #selector(copyText), #selector(regenerate):
            model.selectedStyle != nil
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
        rebuildMenu()
    }

    func menuWillOpen(_ menu: NSMenu) {
        startPollingModifiers()
    }

    func menuDidClose(_ menu: NSMenu) {
        stopPollingModifiers()
    }
}
