import AppKit
import Foundation
import Testing

@testable import Lorem

@MainActor
@Suite("Library management")
struct LibraryManagementTests {

    private static func makeStore() -> PreferencesStore {
        PreferencesStore(defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!)
    }

    private static func bundled(_ name: String, sentences: [String] = ["A sentence."]) -> TextStyle {
        TextStyle(
            id: UUID(),
            name: name,
            description: "",
            sentences: sentences,
            isEnabled: true,
            origin: .bundled
        )
    }

    private static func makeModel(styles: [TextStyle]? = nil) -> AppModel {
        AppModel(
            styles: styles ?? [bundled("Classic"), bundled("Plain")],
            clipboard: ClipboardSpy(),
            preferences: makeStore()
        )
    }

    // MARK: - Creating

    @Test("A new style is custom, enabled and empty")
    func createStyle() {
        let model = Self.makeModel()
        let created = model.createStyle()

        #expect(created.origin == .user)
        #expect(created.isEditable)
        #expect(created.isEnabled)
        #expect(created.sentences.isEmpty)
        #expect(model.styles.contains { $0.id == created.id })
    }

    @Test("New styles get distinct names rather than colliding")
    func newStyleNamesAreUnique() {
        let model = Self.makeModel()

        let first = model.createStyle()
        let second = model.createStyle()
        let third = model.createStyle()

        #expect(Set([first.name, second.name, third.name]).count == 3)
    }

    // MARK: - Duplicating

    @Test("Duplicating a bundled style produces an editable copy with its own identity")
    func duplicateBundledStyle() throws {
        let model = Self.makeModel()
        let original = try #require(model.styles.first)

        let copy = model.duplicate(original)

        #expect(copy.id != original.id)
        #expect(copy.origin == .user)
        #expect(copy.isEditable)
        #expect(copy.sentences == original.sentences)
        #expect(copy.name != original.name)

        // The original is untouched and still read-only (decision D006).
        let reloaded = try #require(model.styles.first { $0.id == original.id })
        #expect(reloaded.origin == .bundled)
        #expect(reloaded.name == original.name)
    }

    @Test("A duplicate is inserted next to its original")
    func duplicateIsAdjacent() throws {
        let model = Self.makeModel()
        let original = try #require(model.styles.first)

        let copy = model.duplicate(original)

        let originalIndex = try #require(model.styles.firstIndex { $0.id == original.id })
        let copyIndex = try #require(model.styles.firstIndex { $0.id == copy.id })
        #expect(copyIndex == originalIndex + 1)
    }

    // MARK: - Editing

    @Test("A custom style can be renamed and its sentences changed")
    func editCustomStyle() throws {
        let model = Self.makeModel()
        var style = model.createStyle()

        style.name = "Renamed"
        style.description = "A description."
        style.sentences = ["One.", "Two."]
        model.update(style)

        let stored = try #require(model.styles.first { $0.id == style.id })
        #expect(stored.name == "Renamed")
        #expect(stored.description == "A description.")
        #expect(stored.sentences == ["One.", "Two."])
    }

    @Test("Bundled styles cannot be edited")
    func bundledStylesAreImmutable() throws {
        let model = Self.makeModel()
        var style = try #require(model.styles.first { !$0.isEditable })
        let originalName = style.name

        style.name = "Should not apply"
        style.sentences = ["Replaced."]
        model.update(style)

        let stored = try #require(model.styles.first { $0.id == style.id })
        #expect(stored.name == originalName)
        #expect(stored.sentences != ["Replaced."])
    }

    // MARK: - Deleting

    @Test("A custom style can be deleted")
    func deleteCustomStyle() {
        let model = Self.makeModel()
        let created = model.createStyle()

        model.delete(created)

        #expect(model.styles.contains { $0.id == created.id } == false)
    }

    @Test("Bundled styles cannot be deleted")
    func bundledStylesCannotBeDeleted() throws {
        let model = Self.makeModel()
        let bundled = try #require(model.styles.first { !$0.isEditable })

        model.delete(bundled)

        #expect(model.styles.contains { $0.id == bundled.id })
    }

    @Test("Deleting the selected style moves the selection somewhere valid")
    func deletingSelectedStyleReselects() throws {
        let model = Self.makeModel()
        let created = model.createStyle()
        model.selectedStyleID = created.id

        model.delete(created)

        let selected = try #require(model.selectedStyleID)
        #expect(model.styles.contains { $0.id == selected })
        #expect(model.selectedStyle?.isEnabled == true)
    }

    // MARK: - Enabling and disabling

    @Test("A style can be disabled and stops appearing in the menu bar")
    func disablingHidesFromMenuBar() throws {
        let model = Self.makeModel()
        let style = try #require(model.styles.first)

        model.setEnabled(false, for: style)

        #expect(model.enabledStyles.contains { $0.id == style.id } == false)
        #expect(model.styles.contains { $0.id == style.id }, "it stays in the library")
    }

    @Test("The last enabled style cannot be disabled")
    func lastEnabledStyleCannotBeDisabled() throws {
        let model = Self.makeModel(styles: [Self.bundled("Only")])
        let style = try #require(model.styles.first)

        #expect(model.canDisable(style) == false)
        model.setEnabled(false, for: style)

        #expect(model.enabledStyles.count == 1, "at least one style must remain enabled")
    }

    @Test("Disabling the selected style selects another enabled one")
    func disablingSelectedStyleReselects() throws {
        let model = Self.makeModel()
        let first = try #require(model.styles.first)
        model.selectedStyleID = first.id

        model.setEnabled(false, for: first)

        let selected = try #require(model.selectedStyle)
        #expect(selected.id != first.id)
        #expect(selected.isEnabled)
    }

    @Test("A disabled style can be enabled again")
    func reEnablingWorks() throws {
        let model = Self.makeModel()
        let style = try #require(model.styles.first)

        model.setEnabled(false, for: style)
        model.setEnabled(true, for: style)

        #expect(model.enabledStyles.contains { $0.id == style.id })
    }

    @Test("Deleting a disabled style forgets that it was disabled")
    func deletingClearsTheDisabledEntry() throws {
        let store = Self.makeStore()
        let model = AppModel(
            styles: [Self.bundled("Keeper"), Self.bundled("Doomed")],
            clipboard: ClipboardSpy(),
            preferences: store
        )

        let doomed = try #require(model.styles.first { $0.name == "Doomed" })
        var editable = model.duplicate(doomed)
        model.setEnabled(false, for: editable)
        #expect(store.disabledStyleIDs.contains(editable.id))

        model.delete(editable)

        #expect(
            store.disabledStyleIDs.contains(editable.id) == false,
            "a lingering entry brings the style back disabled if it is ever imported again"
        )

        // Importing the same style back must arrive enabled, as the file says.
        editable.isEnabled = true
        let reimported = AppModel(
            styles: [Self.bundled("Keeper")],
            clipboard: ClipboardSpy(),
            preferences: store
        )
        reimported.add(imported: editable)

        let restored = try #require(reimported.styles.first { $0.id == editable.id })
        #expect(restored.isEnabled, "an imported style should not arrive switched off")
    }

    // MARK: - Menu bar reflects the library

    @Test("The menu bar picker shows only enabled styles, and updates after a change")
    func menuReflectsLibraryChanges() throws {
        let model = Self.makeModel()
        let toDisable = try #require(model.styles.first)

        model.setEnabled(false, for: toDisable)
        let created = model.createStyle(named: "Brand New")

        let menu = NSMenu()
        MenuBuilder.build(
            into: menu,
            model: model,
            target: MenuActionTarget(),
            actions: MenuBarController.actions()
        )

        let styleItem = try #require(menu.items.first { $0.title.hasPrefix("Style") })
        let submenu = try #require(styleItem.submenu)
        let names = submenu.items.map(\.title)

        #expect(names.contains(toDisable.name) == false)
        #expect(names.contains(created.name))
    }
}
