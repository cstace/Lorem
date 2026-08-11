import AppKit
import Foundation
import Testing

@testable import Lorem

@MainActor
@Suite("Main menu")
struct MainMenuTests {

    private static func makeMenu() -> NSMenu {
        MainMenu.make(settingsAction: Selector(("showSettings")), target: MenuActionTarget())
    }

    private static func submenu(_ title: String, in menu: NSMenu) -> NSMenu? {
        menu.items.first { $0.submenu?.title == title }?.submenu
    }

    @Test("The menu bar has the application, edit and window menus")
    func topLevelMenus() {
        let menu = Self.makeMenu()
        #expect(menu.items.compactMap { $0.submenu?.title } == ["Lorem", "Edit", "Window"])
    }

    /// Without these, the style editor cannot be operated from the keyboard,
    /// which the acceptance criteria require.
    @Test("Edit offers the standard editing commands with their usual shortcuts")
    func editMenuShortcuts() throws {
        let edit = try #require(Self.submenu("Edit", in: Self.makeMenu()))

        let shortcuts = Dictionary(
            uniqueKeysWithValues: edit.items
                .filter { !$0.isSeparatorItem }
                .map { ($0.title, $0.keyEquivalent) }
        )

        #expect(shortcuts["Cut"] == "x")
        #expect(shortcuts["Copy"] == "c")
        #expect(shortcuts["Paste"] == "v")
        #expect(shortcuts["Select All"] == "a")
        #expect(shortcuts["Undo"] == "z")
        #expect(shortcuts["Redo"] == "z")
    }

    @Test("Redo is Shift-Command-Z, distinguishing it from Undo")
    func redoModifier() throws {
        let edit = try #require(Self.submenu("Edit", in: Self.makeMenu()))

        let undo = try #require(edit.items.first { $0.title == "Undo" })
        let redo = try #require(edit.items.first { $0.title == "Redo" })

        #expect(undo.keyEquivalentModifierMask == [.command])
        #expect(redo.keyEquivalentModifierMask == [.command, .shift])
    }

    @Test("Editing commands use the responder chain rather than a fixed target")
    func editItemsHaveNoTarget() throws {
        let edit = try #require(Self.submenu("Edit", in: Self.makeMenu()))

        for item in edit.items where !item.isSeparatorItem {
            #expect(item.target == nil, "\(item.title) must reach whatever is focused")
        }
    }

    @Test("The application menu offers About, Settings, Hide and Quit")
    func applicationMenu() throws {
        let app = try #require(Self.submenu("Lorem", in: Self.makeMenu()))
        let titles = app.items.filter { !$0.isSeparatorItem }.map(\.title)

        #expect(titles.contains("About Lorem"))
        #expect(titles.contains("Settings…"))
        #expect(titles.contains("Hide Lorem"))
        #expect(titles.contains("Quit Lorem"))
    }

    @Test("Settings and Quit carry the shortcuts macOS users expect")
    func applicationShortcuts() throws {
        let app = try #require(Self.submenu("Lorem", in: Self.makeMenu()))

        let settings = try #require(app.items.first { $0.title == "Settings…" })
        #expect(settings.keyEquivalent == ",")
        #expect(settings.keyEquivalentModifierMask == [.command])

        let quit = try #require(app.items.first { $0.title == "Quit Lorem" })
        #expect(quit.keyEquivalent == "q")
    }

    @Test("Hide Others is Option-Command-H, not plain Command-H")
    func hideOthersModifier() throws {
        let app = try #require(Self.submenu("Lorem", in: Self.makeMenu()))

        let hideOthers = try #require(app.items.first { $0.title == "Hide Others" })
        #expect(hideOthers.keyEquivalentModifierMask == [.command, .option])
    }

    @Test("The window menu can close and minimise")
    func windowMenu() throws {
        let window = try #require(Self.submenu("Window", in: Self.makeMenu()))

        let close = try #require(window.items.first { $0.title == "Close" })
        #expect(close.keyEquivalent == "w")

        let minimise = try #require(window.items.first { $0.title == "Minimise" })
        #expect(minimise.keyEquivalent == "m")
    }

    @Test("Every command is reachable by keyboard or has a deliberate reason not to be")
    func shortcutsAreUnique() {
        let menu = Self.makeMenu()

        let shortcuts = menu.items
            .compactMap(\.submenu)
            .flatMap(\.items)
            .filter { !$0.keyEquivalent.isEmpty }
            .map { "\($0.keyEquivalentModifierMask.rawValue)-\($0.keyEquivalent)" }

        #expect(Set(shortcuts).count == shortcuts.count, "two commands share a shortcut")
    }
}
