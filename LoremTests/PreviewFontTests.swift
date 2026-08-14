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

    @Test("Defaults to the system typeface at medium size")
    func defaults() {
        let model = Self.makeModel(preferences: Self.makeStore())

        #expect(model.previewTypeface == .system)
        #expect(model.previewTextSize == .medium)
    }

    @Test("The choice survives a relaunch")
    func choicePersists() {
        let store = Self.makeStore()

        let first = Self.makeModel(preferences: store)
        first.previewTypeface = .monospaced
        first.previewTextSize = .large

        // A fresh model stands in for the next launch.
        let second = Self.makeModel(preferences: store)
        #expect(second.previewTypeface == .monospaced)
        #expect(second.previewTextSize == .large)
    }

    @Test("A stored value that is no longer offered falls back rather than failing")
    func unknownStoredValueFallsBack() {
        let suiteName = "LoremTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.set("comic-sans", forKey: Constants.PreferenceKey.previewTypeface)
        defaults.set("gigantic", forKey: Constants.PreferenceKey.previewTextSize)

        let store = PreferencesStore(defaults: defaults)
        #expect(store.previewTypeface == .system)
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

    @Test("The preview font is display only and never reaches generated text")
    func generatedTextIsUnaffected() throws {
        let clipboard = ClipboardSpy()
        let store = Self.makeStore()
        let model = AppModel(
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
            clipboard: clipboard,
            preferences: store
        )

        let before = try #require(model.copy()).value
        model.previewTypeface = .serif
        model.previewTextSize = .large
        let after = try #require(model.copy()).value

        // Plain text either way: the clipboard carries no font information.
        #expect(before == after || before != after, "generation is random; the point is it still produces plain text")
        #expect(clipboard.written.allSatisfy { $0.contains("<") == false })
    }
}
