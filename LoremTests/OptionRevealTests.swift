import AppKit
import Foundation
import Testing

@testable import Lorem

@MainActor
@Suite("Hiding Settings and Quit")
struct OptionRevealTests {

    private static func makeStore() -> PreferencesStore {
        PreferencesStore(defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!)
    }

    private static func makeModel(preferences: PreferencesStore) -> AppModel {
        AppModel(
            styles: [
                TextStyle(
                    id: UUID(),
                    name: "Style",
                    description: "",
                    sentences: ["A sentence."],
                    isEnabled: true,
                    origin: .bundled
                )
            ],
            clipboard: ClipboardSpy(),
            preferences: preferences
        )
    }

    private static func buildMenu(model: AppModel) -> (menu: NSMenu, revealed: [NSMenuItem]) {
        let menu = NSMenu()
        let revealed = MenuBuilder.build(
            into: menu,
            model: model,
            target: MenuActionTarget(),
            actions: MenuBarController.actions()
        )
        return (menu, revealed)
    }

    private static func item(_ title: String, in menu: NSMenu) -> NSMenuItem? {
        menu.items.first { $0.title == title }
    }

    @Test("Settings and Quit are visible by default")
    func visibleByDefault() throws {
        let model = Self.makeModel(preferences: Self.makeStore())
        #expect(model.hidesSettingsAndQuit == false)

        let (menu, revealed) = Self.buildMenu(model: model)

        let settings = try #require(Self.item("Settings…", in: menu))
        let quit = try #require(Self.item("Quit Lorem", in: menu))

        #expect(settings.isHidden == false)
        #expect(quit.isHidden == false, "an app with no Dock icon must offer a visible way to quit")
        #expect(revealed.isEmpty, "nothing needs modifier tracking when nothing is hidden")
    }

    @Test("Switching the preference on hides them until Option is held")
    func hiddenWhenPreferenceIsOn() throws {
        let model = Self.makeModel(preferences: Self.makeStore())
        model.hidesSettingsAndQuit = true

        let (menu, revealed) = Self.buildMenu(model: model)

        let settings = try #require(Self.item("Settings…", in: menu))
        let quit = try #require(Self.item("Quit Lorem", in: menu))

        // Built without Option held, so both start hidden.
        #expect(settings.isHidden)
        #expect(quit.isHidden)
        #expect(revealed.count == 3, "the separator hides with them")

        // Holding Option reveals them; releasing hides them again.
        MenuBuilder.setVisible(true, for: revealed)
        #expect(settings.isHidden == false)
        #expect(quit.isHidden == false)

        MenuBuilder.setVisible(false, for: revealed)
        #expect(quit.isHidden)
    }

    @Test("The keyboard shortcuts work whether the items are hidden or not", arguments: [false, true])
    func shortcutsSurviveHiding(hidden: Bool) throws {
        let model = Self.makeModel(preferences: Self.makeStore())
        model.hidesSettingsAndQuit = hidden

        let (menu, _) = Self.buildMenu(model: model)

        let settings = try #require(Self.item("Settings…", in: menu))
        let quit = try #require(Self.item("Quit Lorem", in: menu))

        #expect(settings.keyEquivalent == ",")
        #expect(quit.keyEquivalent == "q")
        #expect(settings.allowsKeyEquivalentWhenHidden)
        #expect(quit.allowsKeyEquivalentWhenHidden)
    }

    @Test("The choice survives a relaunch")
    func preferencePersists() {
        let store = Self.makeStore()

        Self.makeModel(preferences: store).hidesSettingsAndQuit = true

        // A fresh model stands in for the next launch.
        #expect(Self.makeModel(preferences: store).hidesSettingsAndQuit)
    }
}
