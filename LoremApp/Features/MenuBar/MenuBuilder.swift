import AppKit

/// Builds the contents of the menu bar menu.
///
/// Separate from `MenuBarController` so the menu's structure can be built and
/// inspected without a status item, and therefore without the window server.
@MainActor
enum MenuBuilder {
    /// The selectors the built items send to their target.
    struct Actions {
        let selectStyle: Selector
        let selectAmount: Selector
        /// Option-held variants: choose the value and copy in one click.
        let selectStyleAndCopy: Selector
        let selectAmountAndCopy: Selector
        let copy: Selector
        let copyAgain: Selector
        let openLibrary: Selector
        let openSettings: Selector
        let quit: Selector
    }

    /// Replaces the menu's contents.
    ///
    /// - Returns: the items that are revealed only while the Option key is held.
    @discardableResult
    static func build(
        into menu: NSMenu,
        model: AppModel,
        target: AnyObject,
        actions: Actions
    ) -> [NSMenuItem] {
        menu.removeAllItems()

        menu.addItem(StyleMenu.makeItem(
            model: model,
            target: target,
            action: actions.selectStyle,
            alternateAction: actions.selectStyleAndCopy
        ))
        menu.addItem(AmountMenu.makeItem(
            model: model,
            target: target,
            action: actions.selectAmount,
            alternateAction: actions.selectAmountAndCopy
        ))

        menu.addItem(.separator())

        // A style with nothing usable in it cannot produce text, so the command
        // that would generate from it is not offered.
        //
        // There is no Regenerate item: Copy New generates fresh text on every
        // press, so pressing it twice already is a regenerate. Two rows with
        // different verbs and identical behaviour would only mislead (D010).
        let copyItem = NSMenuItem(title: "Copy New", action: actions.copy, keyEquivalent: "")
        copyItem.target = target
        copyItem.isEnabled = model.canGenerate
        menu.addItem(copyItem)

        menu.addItem(makeCopyPreviousItem(model: model, target: target, action: actions.copyAgain))

        menu.addItem(.separator())

        let openItem = NSMenuItem(title: "Open Lorem…", action: actions.openLibrary, keyEquivalent: "")
        openItem.target = target
        menu.addItem(openItem)

        return appendOptionRevealedItems(
            to: menu,
            target: target,
            actions: actions,
            hidesUntilOptionHeld: model.hidesSettingsAndQuit
        )
    }

    /// Settings and Quit, optionally kept out of the way until Option is held.
    ///
    /// Visible by default: an accessory app has no Dock icon, so hiding Quit
    /// leaves someone who does not know the Option trick no way to quit at all.
    /// Their key equivalents work either way, hidden or not.
    private static func appendOptionRevealedItems(
        to menu: NSMenu,
        target: AnyObject,
        actions: Actions,
        hidesUntilOptionHeld: Bool
    ) -> [NSMenuItem] {
        let separator = NSMenuItem.separator()
        menu.addItem(separator)

        let settingsItem = NSMenuItem(title: "Settings…", action: actions.openSettings, keyEquivalent: ",")
        settingsItem.keyEquivalentModifierMask = [.command]
        settingsItem.target = target

        let quitItem = NSMenuItem(title: "Quit Lorem", action: actions.quit, keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = [.command]
        quitItem.target = target

        for item in [settingsItem, quitItem] {
            // "By setting this property to YES, you allow a hidden item's key
            // equivalent to be considered when searching for a menu item that
            // matches a key event." — NSMenuItem.h
            item.allowsKeyEquivalentWhenHidden = true
            menu.addItem(item)
        }

        guard hidesUntilOptionHeld else {
            // Always on show, so nothing needs tracking while the menu is open.
            setVisible(true, for: [separator, settingsItem, quitItem])
            return []
        }

        let revealed = [separator, settingsItem, quitItem]
        setVisible(NSEvent.modifierFlags.contains(.option), for: revealed)
        return revealed
    }

    /// The Option-held twin of a selection row: same position, imperative title.
    ///
    /// `isAlternate` is AppKit's own mechanism — the item must follow the one it
    /// replaces, share its key equivalent, and differ by modifier mask, and the
    /// system then swaps them as the modifier is held. That is why this needs no
    /// polling timer, unlike the Option-revealed Settings and Quit rows (D013),
    /// which appear and disappear rather than replacing a sibling.
    ///
    /// Deliberately carries no `.on` state. A checkmark means "this is the
    /// current setting", and these rows are commands — a tick on "Copy 2
    /// paragraphs" would read as the command being switched on. Nothing is lost:
    /// the parent row still reads "Amount: 2 paragraphs" and does not change
    /// with the modifier (decision D020).
    @MainActor
    static func makeAlternate(
        title: String,
        representing value: Any,
        target: AnyObject,
        action: Selector
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = target
        item.representedObject = value
        item.keyEquivalentModifierMask = [.option]
        item.isAlternate = true
        return item
    }

    /// Copy Previous, built identically wherever it appears.
    ///
    /// The subtitle carries the start of the stored text, so the row is visibly
    /// the earlier result rather than a second way to generate one. Without it
    /// the two commands differ by one word and behave differently, which is
    /// what sent someone looking for the difference in the first place (D018).
    ///
    /// Both menus call this: a command that reads one way in the primary menu
    /// and another in the secondary one is two commands as far as the reader is
    /// concerned, and macOS contextual menus are subsets, never richer twins.
    private static func makeCopyPreviousItem(
        model: AppModel,
        target: AnyObject,
        action: Selector
    ) -> NSMenuItem {
        // Disabled until something has been copied, so the menu never offers to
        // restore a result that does not exist.
        let item = NSMenuItem(title: "Copy Previous", action: action, keyEquivalent: "")
        item.target = target
        item.isEnabled = model.canCopyAgain

        // Left absent rather than blank while there is nothing to restore: a
        // disabled row with an empty second line reads as a rendering fault.
        if let summary = model.lastCopied?.summary, !summary.isEmpty {
            item.subtitle = summary
        }

        return item
    }

    /// Builds the menu shown by a secondary click, per `SPEC.md`.
    ///
    /// Copy Previous leads, since it is what the secondary click is mostly for.
    /// It opens a menu rather than acting directly: a secondary click on macOS
    /// offers choices, and copying immediately would replace whatever is on the
    /// clipboard from a click that could have been an accident.
    static func buildSecondary(
        into menu: NSMenu,
        model: AppModel,
        target: AnyObject,
        actions: Actions
    ) {
        menu.removeAllItems()

        menu.addItem(makeCopyPreviousItem(model: model, target: target, action: actions.copyAgain))

        menu.addItem(.separator())

        let openItem = NSMenuItem(title: "Open Lorem…", action: actions.openLibrary, keyEquivalent: "")
        openItem.target = target
        menu.addItem(openItem)

        let settingsItem = NSMenuItem(title: "Settings…", action: actions.openSettings, keyEquivalent: ",")
        settingsItem.keyEquivalentModifierMask = [.command]
        settingsItem.target = target
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit Lorem", action: actions.quit, keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = [.command]
        quitItem.target = target
        menu.addItem(quitItem)
    }

    static func setVisible(_ isVisible: Bool, for items: [NSMenuItem]) {
        for item in items where item.isHidden == isVisible {
            item.isHidden = !isVisible
        }
    }
}
