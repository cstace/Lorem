import AppKit
import Foundation
import Testing

@testable import Lorem

@MainActor
@Suite("Copy Again")
struct CopyAgainTests {

    private static func makeStore() -> PreferencesStore {
        PreferencesStore(defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!)
    }

    private static func makeStyle() -> TextStyle {
        TextStyle(
            id: UUID(),
            name: "Copy Again",
            description: "",
            sentences: [
                "One sentence in the library.",
                "Two sentences in the library.",
                "Three sentences in the library.",
                "Four sentences in the library.",
            ],
            isEnabled: true,
            origin: .bundled
        )
    }

    private static func makeModel(
        preferences: PreferencesStore? = nil,
        clipboard: any ClipboardWriting = ClipboardSpy()
    ) -> AppModel {
        AppModel(
            styles: [makeStyle()],
            clipboard: clipboard,
            preferences: preferences ?? makeStore()
        )
    }

    // MARK: - Behaviour

    @Test("Copy Again is unavailable before anything has been copied")
    func unavailableBeforeFirstCopy() throws {
        let model = Self.makeModel()

        #expect(model.canCopyAgain == false)
        #expect(model.copyAgain() == nil)

        let menu = NSMenu()
        MenuBuilder.build(
            into: menu,
            model: model,
            target: MenuActionTarget(),
            actions: MenuBarController.actions()
        )

        let item = try #require(menu.items.first { $0.title == "Copy Again" })
        #expect(item.isEnabled == false)
    }

    @Test("Copy Again restores the exact previous result without regenerating")
    func restoresExactPreviousResult() throws {
        let clipboard = ClipboardSpy()
        let model = Self.makeModel(clipboard: clipboard)
        model.selectedAmount = .paragraphs(2)

        let original = try #require(model.copy())

        // Something else takes the clipboard in the meantime.
        clipboard.write("displaced by another app")

        let restored = try #require(model.copyAgain())

        #expect(restored.value == original.value)
        #expect(clipboard.written.last == original.value)
        #expect(model.lastCopied == original, "Copy Again must not replace the stored result")
    }

    @Test("Copy Again repeated many times never generates new text")
    func repeatedCallsAreStable() throws {
        let clipboard = ClipboardSpy()
        let model = Self.makeModel(clipboard: clipboard)

        let original = try #require(model.copy())
        for _ in 0..<5 {
            #expect(model.copyAgain()?.value == original.value)
        }

        #expect(Set(clipboard.written).count == 1, "every write should be identical text")
    }

    @Test("Copy replaces what Copy Again will restore")
    func copyUpdatesTheStoredResult() throws {
        let model = Self.makeModel()

        let first = try #require(model.copy())
        let second = try #require(model.copy())

        #expect(model.lastCopied == second)
        #expect(try #require(model.copyAgain()).value == second.value)
        #expect(first.value != second.value || first.generatedAt != second.generatedAt)
    }

    @Test("Copy Again becomes available as soon as something is copied")
    func becomesAvailableAfterCopy() throws {
        let model = Self.makeModel()

        #expect(model.canCopyAgain == false)
        _ = try #require(model.copy())
        #expect(model.canCopyAgain)
    }

    // MARK: - Persistence

    @Test("The last copied result survives a relaunch")
    func lastCopiedSurvivesRelaunch() throws {
        let store = Self.makeStore()

        let first = Self.makeModel(preferences: store)
        first.selectedAmount = .paragraphs(3)
        let copied = try #require(first.copy())

        // A fresh model stands in for the next launch.
        let second = Self.makeModel(preferences: store)

        #expect(second.canCopyAgain)
        #expect(second.lastCopied?.value == copied.value)
        #expect(try #require(second.copyAgain()).value == copied.value)
    }

    @Test("A corrupt stored result disables Copy Again rather than failing")
    func corruptStoredResultIsIgnored() {
        let suiteName = "LoremTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.set(Data("not valid json".utf8), forKey: Constants.PreferenceKey.lastCopied)

        let store = PreferencesStore(defaults: defaults)
        #expect(store.lastCopied == nil)

        let model = Self.makeModel(preferences: store)
        #expect(model.canCopyAgain == false)
    }

    // MARK: - Menu wiring

    @Test("Clicking Copy Again through the menu restores the text")
    func clickingCopyAgainRestoresText() throws {
        let model = AppModel(
            styles: [Self.makeStyle()],
            preferences: Self.makeStore()
        )
        model.selectedAmount = .sentences(2)

        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})
        controller.menuNeedsUpdate(controller.menu)

        let pasteboard = NSPasteboard.general
        let original = pasteboard.string(forType: .string)
        defer {
            pasteboard.clearContents()
            if let original { pasteboard.setString(original, forType: .string) }
        }

        let copyIndex = try #require(controller.menu.items.firstIndex { $0.title == "Copy" })
        controller.menu.performActionForItem(at: copyIndex)
        let copied = try #require(model.lastCopied?.value)

        pasteboard.clearContents()
        pasteboard.setString("something else entirely", forType: .string)

        controller.menuNeedsUpdate(controller.menu)
        let againIndex = try #require(controller.menu.items.firstIndex { $0.title == "Copy Again" })
        #expect(controller.menu.items[againIndex].isEnabled)
        controller.menu.performActionForItem(at: againIndex)

        #expect(pasteboard.string(forType: .string) == copied)
    }

    // MARK: - Secondary click

    @Test("A secondary click opens a menu rather than copying straight away")
    func secondaryClickOpensMenu() throws {
        let model = AppModel(styles: [Self.makeStyle()], preferences: Self.makeStore())
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})

        let copied = try #require(model.copy()).value

        try withPasteboardRestored {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString("untouched", forType: .string)

            MenuBuilder.buildSecondary(
                into: controller.secondaryMenu,
                model: model,
                target: MenuActionTarget(),
                actions: MenuBarController.actions()
            )

            // Building the menu must not copy anything by itself.
            #expect(NSPasteboard.general.string(forType: .string) == "untouched")
            #expect(model.lastCopied?.value == copied)
        }
    }

    @Test("The secondary menu holds exactly what the specification asks for")
    func secondaryMenuContents() throws {
        let model = AppModel(styles: [Self.makeStyle()], preferences: Self.makeStore())
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})

        MenuBuilder.buildSecondary(
            into: controller.secondaryMenu,
            model: model,
            target: MenuActionTarget(),
            actions: MenuBarController.actions()
        )

        let titles = controller.secondaryMenu.items
            .filter { !$0.isSeparatorItem }
            .map(\.title)

        #expect(titles == ["Copy Again", "Open Lorem…", "Settings…", "Quit Lorem"])
        #expect(controller.secondaryMenu.items.first?.title == "Copy Again", "the reason for the click leads")
    }

    @Test("Copy Again is disabled in the secondary menu before anything is copied")
    func secondaryMenuCopyAgainDisabledInitially() throws {
        let model = AppModel(styles: [Self.makeStyle()], preferences: Self.makeStore())
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})

        MenuBuilder.buildSecondary(
            into: controller.secondaryMenu,
            model: model,
            target: MenuActionTarget(),
            actions: MenuBarController.actions()
        )

        let copyAgain = try #require(controller.secondaryMenu.items.first { $0.title == "Copy Again" })
        #expect(copyAgain.isEnabled == false)
    }

    @Test("Validation keeps Copy Again disabled until there is something to restore")
    func validationTracksAvailability() throws {
        let model = Self.makeModel()
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {})
        controller.menuNeedsUpdate(controller.menu)

        let item = try #require(controller.menu.items.first { $0.title == "Copy Again" })
        #expect(controller.validateMenuItem(item) == false)

        _ = model.copy()
        #expect(controller.validateMenuItem(item))
    }
}
