import AppKit

/// Builds the Style submenu: one checkable item per enabled style.
enum StyleMenu {
    @MainActor
    static func makeItem(model: AppModel, target: AnyObject, action: Selector) -> NSMenuItem {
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
