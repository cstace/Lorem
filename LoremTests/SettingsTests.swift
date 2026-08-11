import Foundation
import Testing

@testable import Lorem

@MainActor
@Suite("Settings")
struct SettingsTests {

    private static func makeStore() -> PreferencesStore {
        PreferencesStore(defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!)
    }

    private static func styles(count: Int = 3) -> [TextStyle] {
        (1...count).map { index in
            TextStyle(
                id: UUID(),
                name: "Style \(index)",
                description: "",
                sentences: ["A sentence."],
                isEnabled: true,
                origin: .bundled
            )
        }
    }

    private static func makeModel(
        styles: [TextStyle]? = nil,
        preferences: PreferencesStore? = nil
    ) -> AppModel {
        AppModel(
            styles: styles ?? Self.styles(),
            clipboard: ClipboardSpy(),
            preferences: preferences ?? makeStore()
        )
    }

    // MARK: - Copy confirmation

    @Test("The copy confirmation is on until switched off")
    func copyConfirmationDefaultsOn() {
        let model = Self.makeModel()
        #expect(model.showsCopyConfirmation)

        model.showsCopyConfirmation = false
        #expect(model.showsCopyConfirmation == false)
    }

    @Test("The copy confirmation preference survives a relaunch")
    func copyConfirmationPersists() {
        let store = Self.makeStore()

        Self.makeModel(preferences: store).showsCopyConfirmation = false

        #expect(Self.makeModel(preferences: store).showsCopyConfirmation == false)
    }

    // MARK: - Default amount

    @Test("The default amount is used before anything has been chosen")
    func defaultAmountAppliesOnFirstRun() {
        let store = Self.makeStore()
        store.defaultAmount = .paragraphs(4)

        #expect(Self.makeModel(preferences: store).selectedAmount == .paragraphs(4))
    }

    @Test("A previous choice beats the configured default")
    func previousChoiceWinsOverDefault() {
        let store = Self.makeStore()
        store.defaultAmount = .paragraphs(4)

        let first = Self.makeModel(preferences: store)
        first.selectedAmount = .sentences(2)

        // SPEC.md: the previous selection takes precedence after first use.
        #expect(Self.makeModel(preferences: store).selectedAmount == .sentences(2))
    }

    @Test("Choosing the value that matches the fallback still counts as a choice")
    func explicitChoiceMatchingFallbackIsRemembered() {
        let store = Self.makeStore()

        let first = Self.makeModel(preferences: store)
        first.selectedAmount = .paragraphs(1)

        store.defaultAmount = .sentences(3)

        #expect(Self.makeModel(preferences: store).selectedAmount == .paragraphs(1))
    }

    @Test("With no default and no history, the amount falls back to one paragraph")
    func fallbackAmount() {
        #expect(Self.makeModel().selectedAmount == .paragraphs(1))
    }

    // MARK: - Default style

    @Test("The default style is used before anything has been chosen")
    func defaultStyleAppliesOnFirstRun() throws {
        let styles = Self.styles()
        let store = Self.makeStore()
        store.defaultStyleID = styles[2].id

        let model = Self.makeModel(styles: styles, preferences: store)
        #expect(model.selectedStyleID == styles[2].id)
    }

    @Test("A previously selected style beats the configured default")
    func previousStyleWinsOverDefault() throws {
        let styles = Self.styles()
        let store = Self.makeStore()
        store.defaultStyleID = styles[2].id

        let first = Self.makeModel(styles: styles, preferences: store)
        first.selectedStyleID = styles[1].id

        let second = Self.makeModel(styles: styles, preferences: store)
        #expect(second.selectedStyleID == styles[1].id)
    }

    @Test("A default style that no longer exists falls back to an available one")
    func missingDefaultStyleFallsBack() throws {
        let styles = Self.styles()
        let store = Self.makeStore()
        store.defaultStyleID = UUID()

        let model = Self.makeModel(styles: styles, preferences: store)
        let selected = try #require(model.selectedStyleID)
        #expect(styles.contains { $0.id == selected })
    }

    @Test("A disabled style is never selected at launch")
    func disabledStyleNotSelected() throws {
        var styles = Self.styles()
        let store = Self.makeStore()
        store.defaultStyleID = styles[0].id
        store.disabledStyleIDs = [styles[0].id]
        styles[0].isEnabled = false

        let model = Self.makeModel(styles: styles, preferences: store)

        #expect(model.selectedStyleID != styles[0].id)
        #expect(model.selectedStyle?.isEnabled == true)
    }

    // MARK: - Settings are only the four in the specification

    @Test("No setting writes anything that could identify a person or their content")
    func settingsStoreNoUserContent() throws {
        let suiteName = "LoremTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let store = PreferencesStore(defaults: defaults)

        store.showsCopyConfirmation = false
        store.defaultAmount = .sentences(1)
        store.defaultStyleID = UUID()
        store.disabledStyleIDs = [UUID()]

        let keys = defaults.dictionaryRepresentation().keys.filter {
            $0.hasPrefix("shows") || $0.hasPrefix("default") || $0.hasPrefix("disabled")
                || $0.hasPrefix("selected") || $0 == "lastCopied"
        }

        #expect(Set(keys) == ["showsCopyConfirmation", "defaultAmount", "defaultStyleID", "disabledStyleIDs"])
    }
}
