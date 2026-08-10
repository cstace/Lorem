import AppKit

/// Builds the Amount submenu: the fixed presets from decision D003, grouped
/// under Sentences and Paragraphs headers.
enum AmountMenu {
    @MainActor
    static func makeItem(model: AppModel, target: AnyObject, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(
            title: "Amount: \(model.selectedAmount.displayName)",
            action: nil,
            keyEquivalent: ""
        )

        let submenu = NSMenu()
        appendSection(
            title: "Sentences",
            amounts: GenerationAmount.sentenceOptions,
            to: submenu,
            model: model,
            target: target,
            action: action
        )
        submenu.addItem(.separator())
        appendSection(
            title: "Paragraphs",
            amounts: GenerationAmount.paragraphOptions,
            to: submenu,
            model: model,
            target: target,
            action: action
        )

        item.submenu = submenu
        return item
    }

    @MainActor
    private static func appendSection(
        title: String,
        amounts: [GenerationAmount],
        to menu: NSMenu,
        model: AppModel,
        target: AnyObject,
        action: Selector
    ) {
        menu.addItem(.sectionHeader(title: title))

        for amount in amounts {
            let amountItem = NSMenuItem(title: amount.displayName, action: action, keyEquivalent: "")
            amountItem.target = target
            amountItem.representedObject = amount.rawValue
            amountItem.state = amount == model.selectedAmount ? .on : .off
            menu.addItem(amountItem)
        }
    }
}
