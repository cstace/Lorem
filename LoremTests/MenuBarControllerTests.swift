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

    @Test("The menu offers style, amount, copy, copy again and open")
    func menuContainsExpectedItems() {
        let menu = Self.makeMenu(model: Self.makeModel())
        let titles = menu.items.map(\.title)

        #expect(titles.contains { $0.hasPrefix("Style:") })
        #expect(titles.contains { $0.hasPrefix("Amount:") })
        #expect(titles.contains("Copy New"))
        #expect(titles.contains("Copy Previous"))
        #expect(titles.contains("Regenerate") == false, "Copy already regenerates (D010)")
        #expect(titles.contains("Open Lorem…"))
    }

    @Test("The style submenu lists only enabled styles, with the current one checked")
    func styleSubmenuShowsEnabledStylesOnly() throws {
        let model = Self.makeModel()
        let menu = Self.makeMenu(model: model)

        let styleItem = try #require(menu.items.first { $0.title.hasPrefix("Style:") })
        let submenu = try #require(styleItem.submenu)

        // Alternates are interleaved with their twins (D020); the plain rows
        // are what this test is about.
        let plain = submenu.items.filter { !$0.isAlternate }
        #expect(plain.map(\.title) == ["Classic Lorem Ipsum", "Plain English"])
        #expect(submenu.items.filter { $0.state == .on }.count == 1)

        let checked = try #require(submenu.items.first { $0.state == .on })
        #expect(checked.representedObject as? UUID == model.selectedStyleID)
    }

    @Test("The amount submenu contains exactly the supported presets under two headers")
    func amountSubmenuMatchesSpecification() throws {
        let menu = Self.makeMenu(model: Self.makeModel())

        let amountItem = try #require(menu.items.first { $0.title.hasPrefix("Amount:") })
        let submenu = try #require(amountItem.submenu)

        let selectable = submenu.items.filter { $0.representedObject != nil && !$0.isAlternate }
        #expect(selectable.map(\.title) == [
            "1 sentence", "2 sentences", "3 sentences", "4 sentences",
            "1 paragraph", "2 paragraphs", "3 paragraphs", "4 paragraphs", "5 paragraphs",
        ])

        // Section headers are real header items, not disabled text rows.
        let headers = submenu.items.filter(\.isSectionHeader)
        #expect(headers.map(\.title) == ["Sentences", "Paragraphs"])

        // No custom amount control of any kind (decision D003).
        #expect(selectable.count == 9)

        // A rule divides the two groups, as the Apple menu's Recent Items
        // submenu divides Applications from Documents.
        let separator = submenu.items.firstIndex(where: \.isSeparatorItem)
        let paragraphsHeader = submenu.items.firstIndex(where: { $0.isSectionHeader && $0.title == "Paragraphs" })
        let lastSentence = submenu.items.firstIndex(where: { $0.title == "4 sentences" })

        let separatorIndex = try #require(separator)
        let headerIndex = try #require(paragraphsHeader)
        let sentenceIndex = try #require(lastSentence)
        #expect(sentenceIndex < separatorIndex && separatorIndex < headerIndex)
    }

    @Test("Copying plays the confirmation sound")
    func copyPlaysASound() throws {
        let sound = SoundSpy()
        let model = Self.makeModel()
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {}, sound: sound)

        controller.menuNeedsUpdate(controller.menu)
        let index = try #require(controller.menu.items.firstIndex(where: { $0.title == "Copy New" }))
        controller.menu.performActionForItem(at: index)

        #expect(sound.playCount == 1)
    }

    @Test("Switching the preference off silences the sound but not VoiceOver")
    func soundFollowsThePreference() throws {
        let sound = SoundSpy()
        let model = Self.makeModel()
        model.playsCopySound = false
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {}, sound: sound)

        controller.menuNeedsUpdate(controller.menu)
        let index = try #require(controller.menu.items.firstIndex(where: { $0.title == "Copy New" }))
        controller.menu.performActionForItem(at: index)

        // The copy still happened; only the audible confirmation is withheld.
        #expect(sound.playCount == 0)
        #expect(model.lastCopied != nil)
    }

    @Test("The menu bar symbol never changes")
    func symbolIsConstant() throws {
        let model = Self.makeModel()
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {}, sound: SoundSpy())

        let before = try #require(controller.statusImage)
        _ = model.copy()
        let after = try #require(controller.statusImage)

        // A checkmark used to replace the symbol here, which moved every icon
        // to its left while it was up (decision D019).
        #expect(before === after)
    }

    @Test("Copying changes nothing on screen")
    func copyIsSilentOnScreen() throws {
        let model = Self.makeModel()
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {}, sound: SoundSpy())
        controller.menuNeedsUpdate(controller.menu)

        let before = try #require(controller.statusImage)
        let index = try #require(controller.menu.items.firstIndex(where: { $0.title == "Copy New" }))
        controller.menu.performActionForItem(at: index)

        // No symbol swap, and no flash of the selected state (D019, D021).
        // Silent success is what macOS does for a copy.
        #expect(try #require(controller.statusImage) === before)
        #expect(model.lastCopied != nil)
    }

    @Test("The Option twins are withheld when there is nothing to generate from")
    func alternatesFollowCanGenerate() throws {
        let empty = TextStyle(
            id: UUID(), name: "Empty", description: "",
            sentences: [], isEnabled: true, origin: .user
        )
        let defaults = UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
        let model = AppModel(styles: [empty], preferences: PreferencesStore(defaults: defaults))
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {}, sound: SoundSpy())
        controller.menuNeedsUpdate(controller.menu)

        let submenu = try #require(controller.menu.items.first { $0.title.hasPrefix("Amount:") }?.submenu)
        let alternate = try #require(submenu.items.first { $0.title == "Copy 3 paragraphs" })

        // A live row that silently does nothing is what D010 removed Regenerate
        // to avoid; the Option twins have to answer to the same test.
        #expect(model.canGenerate == false)
        #expect(controller.validateMenuItem(alternate) == false)
    }

    // MARK: - Option-held copy variants (decision D020)

    @Test("Every amount row has an Option twin that copies")
    func amountRowsHaveCopyAlternates() throws {
        let menu = Self.makeMenu(model: Self.makeModel())
        let submenu = try #require(menu.items.first { $0.title.hasPrefix("Amount:") }?.submenu)

        let alternates = submenu.items.filter(\.isAlternate)
        #expect(alternates.map(\.title) == [
            "Copy 1 sentence", "Copy 2 sentences", "Copy 3 sentences", "Copy 4 sentences",
            "Copy 1 paragraph", "Copy 2 paragraphs", "Copy 3 paragraphs",
            "Copy 4 paragraphs", "Copy 5 paragraphs",
        ])

        for alternate in alternates {
            // AppKit only swaps the pair when the mask differs from its twin's.
            #expect(alternate.keyEquivalentModifierMask == [.option])
            #expect(alternate.keyEquivalent.isEmpty)

            // A tick means "current setting"; these are commands (D020).
            #expect(alternate.state == .off)
        }
    }

    @Test("Each alternate immediately follows the row it replaces")
    func alternatesFollowTheirTwins() throws {
        let menu = Self.makeMenu(model: Self.makeModel())
        let submenu = try #require(menu.items.first { $0.title.hasPrefix("Amount:") }?.submenu)

        for (index, item) in submenu.items.enumerated() where item.isAlternate {
            // AppKit ignores an alternate that does not sit directly after its
            // twin, and it would then show as a second, permanent row.
            let twin = try #require(index > 0 ? submenu.items[index - 1] : nil)
            #expect(twin.isAlternate == false)
            #expect(item.title == "Copy \(twin.title)")
        }
    }

    @Test("Styles get Option twins too, worded so they read as commands")
    func styleRowsHaveCopyAlternates() throws {
        let menu = Self.makeMenu(model: Self.makeModel())
        let submenu = try #require(menu.items.first { $0.title.hasPrefix("Style:") }?.submenu)

        let alternates = submenu.items.filter(\.isAlternate)
        #expect(alternates.isEmpty == false)
        for alternate in alternates {
            #expect(alternate.title.hasPrefix("Copy using "))
            #expect(alternate.keyEquivalentModifierMask == [.option])
        }
    }

    @Test("The Option twin changes the amount and copies in one click")
    func alternateSetsAndCopies() throws {
        let sound = SoundSpy()
        let model = Self.makeModel()
        model.selectedAmount = .sentences(1)
        let controller = MenuBarController(model: model, openLibrary: {}, openSettings: {}, sound: sound)
        controller.menuNeedsUpdate(controller.menu)

        let submenu = try #require(controller.menu.items.first { $0.title.hasPrefix("Amount:") }?.submenu)
        let index = try #require(submenu.items.firstIndex { $0.title == "Copy 3 paragraphs" })
        submenu.performActionForItem(at: index)

        // Both halves: the remembered amount moves, and the clipboard gets it.
        #expect(model.selectedAmount == .paragraphs(3))
        #expect(model.lastCopied?.amount == .paragraphs(3))
        #expect(sound.playCount == 1)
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

    @Test("Settings and Quit are visible by default")
    func settingsAndQuitVisibleByDefault() throws {
        let menu = Self.makeMenu(model: Self.makeModel())

        let settings = try #require(Self.item(titled: "Settings…", in: menu))
        let quit = try #require(Self.item(titled: "Quit Lorem", in: menu))

        // An app with no Dock icon must offer a visible way out. Hiding them is
        // opt-in, and covered by OptionRevealTests.
        #expect(settings.isHidden == false)
        #expect(quit.isHidden == false)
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

        let copyItem = try #require(Self.item(titled: "Copy New", in: menu))
        #expect(copyItem.isEnabled == false)
        #expect(model.copy() == nil)
    }
}

// MARK: - Test doubles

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

        let copyItem = try #require(menu.items.first { $0.title == "Copy New" })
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
