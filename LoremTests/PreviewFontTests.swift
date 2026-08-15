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

    @Test("Defaults to sans serif at medium size")
    func defaults() {
        let model = Self.makeModel(preferences: Self.makeStore())

        #expect(model.previewTypeface == .sans)
        #expect(model.previewTextSize == .medium)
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
        first.previewTextSize = .large

        // A fresh model stands in for the next launch.
        let second = Self.makeModel(preferences: store)
        #expect(second.previewTypeface == .serif)
        #expect(second.previewTextSize == .large)
    }

    @Test("A stored value that is no longer offered falls back rather than failing")
    func unknownStoredValueFallsBack() {
        let suiteName = "LoremTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.set("comic-sans", forKey: Constants.PreferenceKey.previewTypeface)
        defaults.set("gigantic", forKey: Constants.PreferenceKey.previewTextSize)

        let store = PreferencesStore(defaults: defaults)
        #expect(store.previewTypeface == .sans)
        #expect(store.previewTextSize == .medium)
    }

    @Test("Every typeface and size has a name for the menu", arguments: PreviewTypeface.allCases)
    func typefacesAreNamed(typeface: PreviewTypeface) {
        #expect(typeface.displayName.isEmpty == false)
    }

    @Test("Sizes are ordered small to large")
    func sizesAscend() {
        #expect(PreviewTextSize.small.pointSize < PreviewTextSize.medium.pointSize)
        #expect(PreviewTextSize.medium.pointSize < PreviewTextSize.large.pointSize)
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
        model.previewTextSize = .large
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
}
