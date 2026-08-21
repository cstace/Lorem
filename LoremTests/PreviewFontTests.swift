import Foundation
import Testing

@testable import Lorem

@MainActor
@Suite("Preview font")
struct PreviewFontTests {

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

    @Test("Defaults to sans serif at the system body size")
    func defaults() {
        let model = Self.makeModel(preferences: Self.makeStore())

        #expect(model.previewTypeface == .sans)
        #expect(model.previewTextSize == PreviewTextSize.default)
    }

    @Test("The three faces all come from the system font")
    func facesAreSystemDesigns() {
        #expect(PreviewTypeface.allCases.map(\.displayName) == ["Sans Serif", "Serif", "Monospaced"])
        #expect(PreviewTypeface.sans.design == .default)
        #expect(PreviewTypeface.serif.design == .serif)
        #expect(PreviewTypeface.monospaced.design == .monospaced)
    }

    @Test("The choice survives a relaunch")
    func choicePersists() {
        let store = Self.makeStore()

        let first = Self.makeModel(preferences: store)
        first.previewTypeface = .serif
        first.previewTextSize = 22

        // A fresh model stands in for the next launch.
        let second = Self.makeModel(preferences: store)
        #expect(second.previewTypeface == .serif)
        #expect(second.previewTextSize == 22)
    }

    @Test("A stored size outside the range is brought back inside it")
    func storedSizeIsClamped() {
        let defaults = UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
        let store = PreferencesStore(defaults: defaults)

        // A preferences file edited by hand should not be able to produce a
        // window rendering sentences at 400 points, or at nothing.
        defaults.set(400.0, forKey: Constants.PreferenceKey.previewTextSize)
        #expect(store.previewTextSize == PreviewTextSize.range.upperBound)

        defaults.set(-5.0, forKey: Constants.PreferenceKey.previewTextSize)
        #expect(store.previewTextSize == PreviewTextSize.range.lowerBound)
    }

    @Test("An absent size is the default, not zero")
    func absentSizeIsTheDefault() {
        let defaults = UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!

        // `double(forKey:)` answers 0 for a missing key, which would render
        // nothing at all.
        #expect(PreferencesStore(defaults: defaults).previewTextSize == PreviewTextSize.default)
    }

    @Test("Every typeface and size has a name for the menu", arguments: PreviewTypeface.allCases)
    func typefacesAreNamed(typeface: PreviewTypeface) {
        #expect(typeface.displayName.isEmpty == false)
    }

    @Test("The size range brackets the system body size")
    func rangeBracketsTheBodySize() {
        #expect(PreviewTextSize.range.contains(PreviewTextSize.default))
        #expect(PreviewTextSize.range.lowerBound < PreviewTextSize.default)
        #expect(PreviewTextSize.default < PreviewTextSize.range.upperBound)
    }

    @Test("The preview font never reaches generated text")
    func generatedTextIsUnaffected() throws {
        let sentences = ["A first sentence.", "A second sentence.", "A third sentence."]
        let clipboard = ClipboardSpy()
        let model = AppModel(
            styles: [
                TextStyle(
                    id: UUID(),
                    name: "Style",
                    description: "",
                    sentences: sentences,
                    isEnabled: true,
                    origin: .bundled
                )
            ],
            clipboard: clipboard,
            preferences: Self.makeStore()
        )

        model.previewTypeface = .serif
        model.previewTextSize = 22
        model.selectedAmount = .paragraphs(2)

        let result = try #require(model.copy()).value

        // Every sentence produced comes from the style itself, with nothing
        // added: no font name, no markup, no attributes.
        let produced = result
            .replacingOccurrences(of: "\n\n", with: " ")
            .components(separatedBy: ". ")
            .map { $0.hasSuffix(".") ? $0 : $0 + "." }
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        #expect(produced.allSatisfy { sentences.contains($0) }, "generated text is only the style's sentences")
        #expect(clipboard.written.last == result)
    }

    @Test("A size stored under the old naming scheme reads as the default")
    func staleNamedSizeFallsBack() {
        let defaults = UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!

        // This key held "small", "medium" or "large" until D030. An install
        // from before it still does, and `double(forKey:)` answers 0 for a
        // String — which clamped to the smallest size the slider offers.
        defaults.set("medium", forKey: Constants.PreferenceKey.previewTextSize)

        #expect(PreferencesStore(defaults: defaults).previewTextSize == PreviewTextSize.default)
    }
}