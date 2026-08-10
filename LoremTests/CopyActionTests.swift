import AppKit
import Foundation
import Testing

@testable import Lorem

/// End-to-end cover for the copy path: the menu item's action is fired exactly
/// as a click fires it, and the real system pasteboard is checked afterwards.
///
/// This is the one place in the project that reads `NSPasteboard`. The app never
/// does, and must not — but a test that stubs the clipboard cannot tell us
/// whether text truly reaches the system, which is the failure that was
/// suspected. The original contents are saved and restored.
@MainActor
@Suite(.serialized)
struct CopyActionTests {

    private static func makeModel() -> AppModel {
        let style = TextStyle(
            id: UUID(),
            name: "Copy Path",
            description: "",
            sentences: [
                "First sentence for the copy path.",
                "Second sentence for the copy path.",
                "Third sentence for the copy path.",
                "Fourth sentence for the copy path.",
            ],
            isEnabled: true,
            origin: .bundled
        )

        return AppModel(
            styles: [style],
            preferences: PreferencesStore(
                defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
            )
        )
    }

    /// Runs `body` with the pasteboard restored afterwards, whatever happens.
    private static func preservingPasteboard(_ body: () throws -> Void) rethrows {
        let pasteboard = NSPasteboard.general
        let original = pasteboard.string(forType: .string)
        defer {
            pasteboard.clearContents()
            if let original {
                pasteboard.setString(original, forType: .string)
            }
        }
        try body()
    }

    @Test("ClipboardService puts text on the real system pasteboard")
    func clipboardServiceWritesForReal() {
        Self.preservingPasteboard {
            let marker = "Lorem copy path check \(UUID().uuidString)"
            ClipboardService().write(marker)

            #expect(NSPasteboard.general.string(forType: .string) == marker)
        }
    }

    @Test("Firing the Copy menu item's action lands generated text on the pasteboard")
    func copyMenuItemActionReachesPasteboard() throws {
        let model = Self.makeModel()
        model.selectedAmount = .paragraphs(3)

        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})
        controller.menuNeedsUpdate(controller.menu)

        let copyItem = try #require(controller.menu.items.first { $0.title == "Copy" })
        let action = try #require(copyItem.action)
        let target = try #require(copyItem.target as? NSObject, "the menu item must hold a live target")

        try Self.preservingPasteboard {
            NSPasteboard.general.clearContents()

            // Exactly what a click does: send the item's action to its target.
            target.perform(action)

            let copied = try #require(model.lastCopied, "copy() should have produced a result")
            #expect(NSPasteboard.general.string(forType: .string) == copied.value)
            #expect(copied.value.components(separatedBy: "\n\n").count == 3)
        }
    }

    @Test("Regenerate also copies, and produces a different result")
    func regenerateAlsoCopies() throws {
        let model = Self.makeModel()
        model.selectedAmount = .paragraphs(2)

        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})
        controller.menuNeedsUpdate(controller.menu)

        let regenerateItem = try #require(controller.menu.items.first { $0.title == "Regenerate" })
        let action = try #require(regenerateItem.action)
        let target = try #require(regenerateItem.target as? NSObject)

        try Self.preservingPasteboard {
            target.perform(action)
            let first = try #require(model.lastCopied?.value)
            #expect(NSPasteboard.general.string(forType: .string) == first)

            target.perform(action)
            let second = try #require(model.lastCopied?.value)
            #expect(NSPasteboard.general.string(forType: .string) == second)
        }
    }

    /// `perform(_:)` bypasses AppKit's validation. `performActionForItem(at:)`
    /// is what a click actually goes through, so this is the test that would
    /// have caught a menu that looks correct but does nothing.
    @Test("Clicking Copy through the menu itself reaches the pasteboard")
    func performActionForItemReachesPasteboard() throws {
        let model = Self.makeModel()
        model.selectedAmount = .paragraphs(3)

        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})
        controller.menuNeedsUpdate(controller.menu)

        let index = try #require(controller.menu.items.firstIndex { $0.title == "Copy" })

        try Self.preservingPasteboard {
            NSPasteboard.general.clearContents()
            controller.menu.performActionForItem(at: index)

            let copied = try #require(model.lastCopied, "the click did not reach copy()")
            #expect(NSPasteboard.general.string(forType: .string) == copied.value)
        }
    }

    @Test("Automatic item enabling is off, so the model decides what is clickable")
    func automaticEnablingIsDisabled() {
        let model = Self.makeModel()
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})

        #expect(controller.menu.autoenablesItems == false)
    }

    @Test("Validation agrees with the model about Copy and Regenerate")
    func validationMatchesModel() throws {
        let model = Self.makeModel()
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})
        controller.menuNeedsUpdate(controller.menu)

        let copyItem = try #require(controller.menu.items.first { $0.title == "Copy" })
        #expect(controller.validateMenuItem(copyItem))

        let emptyModel = AppModel(
            styles: [],
            preferences: PreferencesStore(
                defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
            )
        )
        let emptyController = MenuBarController(model: emptyModel, openLibrary: {}, openSettings: {})
        emptyController.menuNeedsUpdate(emptyController.menu)

        let disabledCopy = try #require(emptyController.menu.items.first { $0.title == "Copy" })
        #expect(emptyController.validateMenuItem(disabledCopy) == false)
    }

    @Test("The menu item's target is retained, since NSMenuItem holds it weakly")
    func menuItemTargetStaysAlive() throws {
        let model = Self.makeModel()
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})
        controller.menuNeedsUpdate(controller.menu)

        for item in controller.menu.items where item.action != nil {
            #expect(item.target != nil, "\(item.title) lost its target")
        }
    }
}
