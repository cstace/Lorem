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

    /// Whether the item is drawing its selected background, for tests.
    var isStatusItemHighlighted: Bool { statusItem.button?.isHighlighted ?? false }

    private var confirmationTask: Task<Void, Never>?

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

    /// Flashes the item's own selected state, plays a short sound, and tells
    /// VoiceOver.
    ///
    /// The flash is the faint darkening the item already shows while its menu
    /// is open, drawn by `NSStatusBarButton` itself — so it is the system's
    /// treatment rather than anything drawn here, and it cannot change the
    /// item's width the way swapping in a checkmark did (decisions D019, D020).
    ///
    /// It is not gated on the sound preference. The sound is inaudible to some
    /// people and the screen flash accessibility setting does not fire for it,
    /// so this is the only confirmation those users get. A single brief change
    /// of state is not motion, so Reduce Motion needs no special case.
    private func confirmCopy(
        of result: GeneratedText,
        announcement: String? = nil
    ) {
        // The announcement is not part of the preference: switching off the
        // sound must not take VoiceOver's feedback with it.
        announce(announcement ?? "Copied \(result.amount.displayName) to the clipboard")

        if model.playsCopySound {
            sound.playCopyConfirmation()
        }

        flashStatusItem()
    }

    /// How long the menu is given to finish dismissing before the flash goes
    /// up, and how long it then stays.
    ///
    /// The wait is not cosmetic. Choosing a menu item fires the action while
    /// the menu is still tearing down, and AppKit clears the button's
    /// highlight as part of that teardown — so a flash raised synchronously is
    /// set and then wiped a moment later, showing nothing at all.
    ///
    /// Judged "a little slow but fine" in use, and left as is rather than
    /// tuned by guesswork. The delay has a floor set by however long dismissal
    /// actually takes: shortening it past that brings back the stomping, and
    /// the confirmation disappears entirely rather than merely feeling quick.
    private static let flashDelay = Duration.milliseconds(120)
    private static let flashDuration = Duration.milliseconds(220)

    /// Raises the item's selected state. Separate from the scheduling so it can
    /// be tested without waiting on a clock.
    func showCopyFlash() {
        statusItem.button?.highlight(true)
    }

    func hideCopyFlash() {
        statusItem.button?.highlight(false)
    }

    private func flashStatusItem() {
        confirmationTask?.cancel()

        confirmationTask = Task { [weak self] in
            try? await Task.sleep(for: Self.flashDelay)
            guard !Task.isCancelled, let self else { return }
            showCopyFlash()

            try? await Task.sleep(for: Self.flashDuration)

            // Cancelled means another copy landed and owns the flash now;
            // clearing here would cut its flash short.
            guard !Task.isCancelled else { return }
            hideCopyFlash()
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
