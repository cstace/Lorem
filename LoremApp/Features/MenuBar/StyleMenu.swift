import AppKit

/// Builds the Style submenu: one checkable item per enabled style.
enum StyleMenu {
    @MainActor
    static func makeItem(
        model: AppModel,
        target: AnyObject,
        action: Selector,
        alternateAction: Selector
    ) -> NSMenuItem {
        let styles = model.enabledStyles
        let currentName = model.selectedStyle?.name

        // The current value sits in the title so it is readable, and announced,
        // without opening the submenu.
        let item = NSMenuItem(
            title: currentName.map { "Style: \($0)" } ?? "Style",
            action: nil,
            keyEquivalent: ""
        )

        let submenu = NSMenu()
        for style in styles {
            let styleItem = NSMenuItem(title: style.name, action: action, keyEquivalent: "")
            styleItem.target = target
            styleItem.representedObject = style.id
            styleItem.state = style.id == model.selectedStyleID ? .on : .off
            submenu.addItem(styleItem)

            // "Copy Hipster" would read as copying the word; "using" keeps it
            // about the style the text is generated from.
            submenu.addItem(MenuBuilder.makeAlternate(
                title: "Copy using \(style.name)",
                representing: style.id,
                target: target,
                action: alternateAction
            ))
        }

        if styles.isEmpty {
            let empty = NSMenuItem(title: "No styles available", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            submenu.addItem(empty)
        }

        item.submenu = submenu
        return item
    }
}
