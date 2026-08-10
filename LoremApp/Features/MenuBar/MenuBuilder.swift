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
        let copy: Selector
        let copyAgain: Selector
        let regenerate: Selector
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

        menu.addItem(StyleMenu.makeItem(model: model, target: target, action: actions.selectStyle))
        menu.addItem(AmountMenu.makeItem(model: model, target: target, action: actions.selectAmount))

        menu.addItem(.separator())

        let hasStyle = model.selectedStyle != nil

        let copyItem = NSMenuItem(title: "Copy", action: actions.copy, keyEquivalent: "")
        copyItem.target = target
        copyItem.isEnabled = hasStyle
        menu.addItem(copyItem)

        let regenerateItem = NSMenuItem(title: "Regenerate", action: actions.regenerate, keyEquivalent: "")
        regenerateItem.target = target
        regenerateItem.isEnabled = hasStyle
        regenerateItem.toolTip = "Generate a new variation and copy it."
        menu.addItem(regenerateItem)

        // Disabled until something has been copied, so the menu never offers to
        // restore a result that does not exist.
        let copyAgainItem = NSMenuItem(title: "Copy Again", action: actions.copyAgain, keyEquivalent: "")
        copyAgainItem.target = target
        copyAgainItem.isEnabled = model.canCopyAgain
        copyAgainItem.toolTip = "Put the previously copied text back on the clipboard."
        menu.addItem(copyAgainItem)

        menu.addItem(.separator())

        let openItem = NSMenuItem(title: "Open Lorem…", action: actions.openLibrary, keyEquivalent: "")
        openItem.target = target
        menu.addItem(openItem)

        return appendOptionRevealedItems(to: menu, target: target, actions: actions)
    }

    /// Settings and Quit stay out of the way until the Option key is held, but
    /// their key equivalents work whenever the menu is open.
    private static func appendOptionRevealedItems(
        to menu: NSMenu,
        target: AnyObject,
        actions: Actions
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

        let revealed = [separator, settingsItem, quitItem]
        setVisible(NSEvent.modifierFlags.contains(.option), for: revealed)
        return revealed
    }

    static func setVisible(_ isVisible: Bool, for items: [NSMenuItem]) {
        for item in items where item.isHidden == isVisible {
            item.isHidden = !isVisible
        }
    }
}
