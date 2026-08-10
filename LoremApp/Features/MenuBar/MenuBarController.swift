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
            regenerate: #selector(regenerate),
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
    private func confirmCopy(of result: GeneratedText) {
        announce("Copied \(result.amount.displayName) to the clipboard")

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
