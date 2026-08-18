import AppKit

/// Builds the Amount submenu: the fixed presets from decision D003, grouped
/// under Sentences and Paragraphs headers.
enum AmountMenu {
    @MainActor
    static func makeItem(
        model: AppModel,
        target: AnyObject,
        action: Selector,
        alternateAction: Selector
    ) -> NSMenuItem {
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
            action: action,
            alternateAction: alternateAction
        )
        // Apple pairs a section header with a rule rather than relying on the
        // header alone — the Apple menu's own Recent Items submenu separates
        // Applications, Documents and Servers exactly this way.
        submenu.addItem(.separator())

        appendSection(
            title: "Paragraphs",
            amounts: GenerationAmount.paragraphOptions,
            to: submenu,
            model: model,
            target: target,
            action: action,
            alternateAction: alternateAction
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
        action: Selector,
        alternateAction: Selector
    ) {
        menu.addItem(.sectionHeader(title: title))

        for amount in amounts {
            let amountItem = NSMenuItem(title: amount.displayName, action: action, keyEquivalent: "")
            amountItem.target = target
            amountItem.representedObject = amount.rawValue
            amountItem.state = amount == model.selectedAmount ? .on : .off
            menu.addItem(amountItem)

            menu.addItem(MenuBuilder.makeAlternate(
                title: "Copy \(amount.displayName)",
                representing: amount.rawValue,
                target: target,
                action: alternateAction
            ))
        }
    }
}
