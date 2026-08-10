import AppKit
import Foundation
import Testing

@testable import Lorem

@MainActor
@Suite("Menu bar menu")
struct MenuBarControllerTests {

    // MARK: - Fixtures

    private static func makeStyles() -> [TextStyle] {
        [
            TextStyle(
                id: UUID(uuidString: "0B295321-F804-4DB1-8972-15CF8424A9ED")!,
                name: "Classic Lorem Ipsum",
                description: "",
                sentences: ["One sentence.", "Another sentence.", "A third sentence."],
                isEnabled: true,
                origin: .bundled
            ),
            TextStyle(
                id: UUID(uuidString: "4EC72667-B853-45F7-B397-6CE5851E38A4")!,
                name: "Plain English",
                description: "",
                sentences: ["Plain one.", "Plain two.", "Plain three."],
                isEnabled: true,
                origin: .bundled
            ),
            TextStyle(
                id: UUID(uuidString: "9F1C2A44-0000-4000-8000-000000000001")!,
                name: "Disabled Style",
                description: "",
                sentences: ["Hidden."],
                isEnabled: false,
                origin: .user
            ),
        ]
    }

    /// A defaults suite per test, so nothing leaks into the real preferences.
    private static func makeModel(
        clipboard: any ClipboardWriting = ClipboardSpy()
    ) -> AppModel {
        let suiteName = "LoremTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!

        return AppModel(
            styles: makeStyles(),
            clipboard: clipboard,
            preferences: PreferencesStore(defaults: defaults)
        )
    }

    /// Builds the menu exactly as the status item does on open, but without a
    /// status item — so the tests do not need the window server.
    private static func makeMenu(model: AppModel) -> NSMenu {
        let menu = NSMenu()
        MenuBuilder.build(
            into: menu,
            model: model,
            target: MenuActionTarget(),
            actions: MenuBarController.actions()
        )
        return menu
    }

    private static func item(titled title: String, in menu: NSMenu) -> NSMenuItem? {
        menu.items.first { $0.title == title }
    }

    // MARK: - Structure

    @Test("The menu offers style, amount, copy, regenerate and open")
    func menuContainsExpectedItems() {
        let menu = Self.makeMenu(model: Self.makeModel())
        let titles = menu.items.map(\.title)

        #expect(titles.contains { $0.hasPrefix("Style:") })
        #expect(titles.contains { $0.hasPrefix("Amount:") })
        #expect(titles.contains("Copy"))
        #expect(titles.contains("Regenerate"))
        #expect(titles.contains("Open Lorem…"))
    }

    @Test("The style submenu lists only enabled styles, with the current one checked")
    func styleSubmenuShowsEnabledStylesOnly() throws {
        let model = Self.makeModel()
        let menu = Self.makeMenu(model: model)

        let styleItem = try #require(menu.items.first { $0.title.hasPrefix("Style:") })
        let submenu = try #require(styleItem.submenu)

        #expect(submenu.items.map(\.title) == ["Classic Lorem Ipsum", "Plain English"])
        #expect(submenu.items.filter { $0.state == .on }.count == 1)

        let checked = try #require(submenu.items.first { $0.state == .on })
        #expect(checked.representedObject as? UUID == model.selectedStyleID)
    }

    @Test("The amount submenu contains exactly the supported presets under two headers")
    func amountSubmenuMatchesSpecification() throws {
        let menu = Self.makeMenu(model: Self.makeModel())

        let amountItem = try #require(menu.items.first { $0.title.hasPrefix("Amount:") })
        let submenu = try #require(amountItem.submenu)

        let selectable = submenu.items.filter { $0.representedObject != nil }
        #expect(selectable.map(\.title) == [
            "1 sentence", "2 sentences", "3 sentences", "4 sentences",
            "1 paragraph", "2 paragraphs", "3 paragraphs", "4 paragraphs", "5 paragraphs",
        ])

        // Section headers are real header items, not disabled text rows.
        let headers = submenu.items.filter(\.isSectionHeader)
        #expect(headers.map(\.title) == ["Sentences", "Paragraphs"])

        // No custom amount control of any kind (decision D003).
        #expect(selectable.count == 9)
    }

    @Test("The menu title shows the current selection without opening a submenu")
    func menuTitlesCarryCurrentSelection() throws {
        let model = Self.makeModel()
        model.selectedAmount = .paragraphs(3)
        let menu = Self.makeMenu(model: model)

        let titles = menu.items.map(\.title)
        #expect(titles.contains("Style: Classic Lorem Ipsum"))
        #expect(titles.contains("Amount: 3 paragraphs"))
    }

    // MARK: - Option-revealed items

    @Test("Settings and Quit are hidden until the Option key is held")
    func settingsAndQuitStartHidden() throws {
        let menu = Self.makeMenu(model: Self.makeModel())

        let settings = try #require(Self.item(titled: "Settings…", in: menu))
        let quit = try #require(Self.item(titled: "Quit Lorem", in: menu))

        #expect(settings.isHidden)
        #expect(quit.isHidden)
    }

    @Test("The separator above them is hidden too, so the menu has no trailing rule")
    func separatorHiddenWithTheItems() throws {
        let menu = Self.makeMenu(model: Self.makeModel())

        let settingsIndex = try #require(menu.items.firstIndex { $0.title == "Settings…" })
        let separator = menu.items[settingsIndex - 1]

        #expect(separator.isSeparatorItem)
        #expect(separator.isHidden)
    }

    @Test("Their key equivalents still work while hidden")
    func keyEquivalentsSurviveHiding() throws {
        let menu = Self.makeMenu(model: Self.makeModel())

        let settings = try #require(Self.item(titled: "Settings…", in: menu))
        let quit = try #require(Self.item(titled: "Quit Lorem", in: menu))

        #expect(settings.keyEquivalent == ",")
        #expect(settings.keyEquivalentModifierMask == [.command])
        #expect(settings.allowsKeyEquivalentWhenHidden)

        #expect(quit.keyEquivalent == "q")
        #expect(quit.keyEquivalentModifierMask == [.command])
        #expect(quit.allowsKeyEquivalentWhenHidden)
    }

    @Test("Nothing else in the menu claims a key equivalent")
    func noOtherKeyEquivalents() {
        let menu = Self.makeMenu(model: Self.makeModel())

        let unexpected = menu.items
            .filter { !$0.keyEquivalent.isEmpty }
            .map(\.title)

        #expect(unexpected.sorted() == ["Quit Lorem", "Settings…"])
    }

    // MARK: - Copy

    @Test("Copy writes generated text to the clipboard and records it")
    func copyWritesToClipboard() throws {
        let clipboard = ClipboardSpy()
        let model = Self.makeModel(clipboard: clipboard)
        model.selectedAmount = .paragraphs(2)

        let result = try #require(model.copy())

        #expect(clipboard.written.count == 1)
        #expect(clipboard.written.first == result.value)
        #expect(model.lastCopied == result)
        #expect(result.value.components(separatedBy: "\n\n").count == 2)
    }

    @Test("Copy is disabled when no style is available")
    func copyDisabledWithoutStyles() throws {
        let model = AppModel(
            styles: [],
            clipboard: ClipboardSpy(),
            preferences: PreferencesStore(defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!)
        )
        let menu = Self.makeMenu(model: model)

        let copyItem = try #require(Self.item(titled: "Copy", in: menu))
        #expect(copyItem.isEnabled == false)
        #expect(model.copy() == nil)
    }
}

// MARK: - Test doubles

/// Stands in for the controller as the menu items' target. The menu only stores
/// the target and selector, so nothing needs to be implemented here.
final class MenuActionTarget: NSObject {}

/// Records what would have gone to the clipboard. Note there is no read method
/// to stub: `ClipboardWriting` is write-only by design.
final class ClipboardSpy: ClipboardWriting, @unchecked Sendable {
    private(set) var written: [String] = []

    func write(_ text: String) {
        written.append(text)
    }
}

@MainActor
@Suite("Remembered selection")
struct PreferencesPersistenceTests {

    @Test("Style and amount are restored from preferences")
    func selectionSurvivesRelaunch() throws {
        let suiteName = "LoremTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let preferences = PreferencesStore(defaults: defaults)

        let styles = [
            TextStyle(id: UUID(), name: "First", description: "", sentences: ["A."], isEnabled: true, origin: .bundled),
            TextStyle(id: UUID(), name: "Second", description: "", sentences: ["B."], isEnabled: true, origin: .bundled),
        ]

        let first = AppModel(styles: styles, clipboard: ClipboardSpy(), preferences: preferences)
        first.selectedStyleID = styles[1].id
        first.selectedAmount = .sentences(4)

        // A fresh model stands in for the next launch.
        let second = AppModel(styles: styles, clipboard: ClipboardSpy(), preferences: preferences)

        #expect(second.selectedStyleID == styles[1].id)
        #expect(second.selectedAmount == .sentences(4))
    }

    @Test("A remembered style that no longer exists falls back to the first available")
    func missingStyleFallsBack() {
        let suiteName = "LoremTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let preferences = PreferencesStore(defaults: defaults)
        preferences.selectedStyleID = UUID()

        let styles = [
            TextStyle(id: UUID(), name: "Only", description: "", sentences: ["A."], isEnabled: true, origin: .bundled)
        ]
        let model = AppModel(styles: styles, clipboard: ClipboardSpy(), preferences: preferences)

        #expect(model.selectedStyleID == styles[0].id)
    }

    @Test("The default amount before first use is one paragraph")
    func defaultAmount() {
        let defaults = UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
        #expect(PreferencesStore(defaults: defaults).selectedAmount == .paragraphs(1))
    }
}

@MainActor
@Suite("Bundled styles")
struct StyleRepositoryTests {

    /// These tests are hosted by Lorem.app, so `Bundle.main` is the real app
    /// bundle and this exercises the resources the app actually ships.
    @Test("The app bundle ships the documented styles and they load")
    func bundledStylesLoad() throws {
        let styles = StyleRepository().loadBundledStyles()

        #expect(styles.count >= 2, "no bundled styles loaded from the app bundle")
        #expect(styles.allSatisfy { $0.origin == .bundled })
        #expect(styles.allSatisfy { !$0.sentences.isEmpty })
        #expect(styles.map(\.name).contains("Classic Lorem Ipsum"))
        #expect(styles.map(\.name).contains("Plain English"))
    }

    @Test("A model built from the app bundle has a style selected, so Copy is enabled")
    func appBundleModelCanCopy() throws {
        let model = AppModel(
            preferences: PreferencesStore(
                defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
            )
        )

        #expect(model.styles.isEmpty == false)
        #expect(model.selectedStyle != nil, "nothing selected means Copy is disabled in the menu")

        let menu = NSMenu()
        MenuBuilder.build(
            into: menu,
            model: model,
            target: MenuActionTarget(),
            actions: MenuBarController.actions()
        )

        let copyItem = try #require(menu.items.first { $0.title == "Copy" })
        #expect(copyItem.isEnabled, "Copy is disabled, so clicking it does nothing")
    }

    /// Empty bundles must degrade rather than crash.
    @Test("A bundle with no styles yields no styles")
    func emptyBundleLoadsNothing() {
        let styles = StyleRepository(bundle: Bundle(for: BundleMarker.self)).loadBundledStyles()
        #expect(styles.isEmpty)
    }
}

/// Only used to locate the test bundle.
private final class BundleMarker {}
