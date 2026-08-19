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

    /// The symbol currently shown, so a test can hold it constant across a copy.
    var statusImage: NSImage? { statusItem.button?.image }


    /// Items revealed only while the Option key is held.
    private var optionRevealedItems: [NSMenuItem] = []
    private var modifierPollTimer: Timer?

    private static let symbolName = "text.alignleft"

    private let sound: any SoundPlaying

    init(
        model: AppModel,
        openLibrary: @escaping () -> Void,
        openSettings: @escaping () -> Void,
        sound: any SoundPlaying = SystemSoundService()
    ) {
        self.model = model
        self.openLibrary = openLibrary
        self.openSettings = openSettings
        self.sound = sound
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

        button.image = NSImage(systemSymbolName: Self.symbolName, accessibilityDescription: nil)
        button.image?.isTemplate = true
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
            selectStyleAndCopy: #selector(selectStyleAndCopy(_:)),
            selectAmountAndCopy: #selector(selectAmountAndCopy(_:)),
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

    /// Option-held variants. They set the value exactly as the plain rows do and
    /// then copy, so the remembered selection never disagrees with what was just
    /// put on the clipboard (decision D020).
    @objc private func selectAmountAndCopy(_ sender: NSMenuItem) {
        selectAmount(sender)
        copyText()
    }

    @objc private func selectStyleAndCopy(_ sender: NSMenuItem) {
        selectStyle(sender)
        copyText()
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

    /// Plays a short sound and tells VoiceOver. Nothing on screen changes.
    ///
    /// There was a flash of the status item's selected state here, added to
    /// give people who cannot hear the sound something to see. It is gone by
    /// choice (decision D021): silent success is what macOS does, and the
    /// Human Interface Guidelines reserve confirmation for actions significant
    /// enough that succeeding is worth reporting. A clipboard write is not one.
    ///
    /// The announcement stays outside the preference, so switching the sound
    /// off never takes VoiceOver's feedback with it.
    private func confirmCopy(
        of result: GeneratedText,
        announcement: String? = nil
    ) {
        announce(announcement ?? "Copied \(result.amount.displayName) to the clipboard")

        guard model.playsCopySound else { return }
        sound.playCopyConfirmation()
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
        // The Option-held variants copy, so they answer to the same test Copy
        // New does. Without this they fell through to enabled, and holding
        // Option over an empty style offered a live "Copy 3 paragraphs" that
        // did nothing (D010, D020).
        case #selector(selectAmountAndCopy(_:)):
            model.canGenerate
        case #selector(selectStyleAndCopy(_:)):
            (menuItem.representedObject as? UUID).map(model.canGenerate(forStyleWith:)) ?? false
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
