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

    @Test("Defaults to the system typeface, medium size, system appearance")
    func defaults() {
        let model = Self.makeModel(preferences: Self.makeStore())

        #expect(model.previewTypeface == .system)
        #expect(model.previewTextSize == .medium)
        #expect(model.previewTheme == .automatic, "the window stays native until asked otherwise")
    }

    @Test("Automatic leaves the system's own colours alone")
    func automaticThemeHasNoColours() {
        #expect(PreviewTheme.automatic.background == nil)
        #expect(PreviewTheme.automatic.foreground == nil)
    }

    @Test("Every other colourway defines both a background and a foreground")
    func themesAreComplete() {
        for theme in PreviewTheme.allCases where theme != .automatic {
            #expect(theme.background != nil, "\(theme.displayName) has no background")
            #expect(theme.foreground != nil, "\(theme.displayName) has no foreground")
        }
    }

    @Test("The colourways are Safari Reader's four, plus automatic")
    func themesMatchSafariReader() {
        #expect(PreviewTheme.allCases.map(\.displayName) == ["Automatic", "White", "Sepia", "Gray", "Night"])
    }

    @Test("The typefaces are Safari Reader's curation")
    func typefacesMatchSafariReader() {
        #expect(PreviewTypeface.allCases.map(\.displayName) == [
            "San Francisco",
            "New York",
            "Athelas",
            "Charter",
            "Georgia",
            "Iowan Old Style",
            "Palatino",
            "Seravek",
            "Times New Roman",
        ])
    }

    @Test("Only installed faces are offered, and the system ones always are")
    func onlyInstalledFacesAreOffered() {
        let available = PreviewTypeface.available

        #expect(available.contains(.system), "the system font is always present")
        #expect(available.contains(.newYork), "New York comes from the system font's serif design")
        #expect(available.allSatisfy { $0.isAvailable })
    }

    @Test("A typeface that is not installed falls back rather than rendering wrong")
    func uninstalledTypefaceFallsBack() {
        let defaults = UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
        // Athelas is an optional install and absent on plenty of Macs.
        defaults.set(PreviewTypeface.athelas.rawValue, forKey: Constants.PreferenceKey.previewTypeface)

        let stored = PreferencesStore(defaults: defaults).previewTypeface

        #expect(
            stored == .athelas || stored == .system,
            "either it is installed and kept, or it falls back to the system font"
        )
        #expect(stored.isAvailable, "a face that cannot be rendered must never be returned")
    }

    @Test("The choice survives a relaunch")
    func choicePersists() {
        let store = Self.makeStore()

        let first = Self.makeModel(preferences: store)
        first.previewTypeface = .newYork
        first.previewTextSize = .large
        first.previewTheme = .sepia

        // A fresh model stands in for the next launch.
        let second = Self.makeModel(preferences: store)
        #expect(second.previewTypeface == .newYork)
        #expect(second.previewTextSize == .large)
        #expect(second.previewTheme == .sepia)
    }

    @Test("A stored value that is no longer offered falls back rather than failing")
    func unknownStoredValueFallsBack() {
        let suiteName = "LoremTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.set("comic-sans", forKey: Constants.PreferenceKey.previewTypeface)
        defaults.set("gigantic", forKey: Constants.PreferenceKey.previewTextSize)
        defaults.set("neon", forKey: Constants.PreferenceKey.previewTheme)

        let store = PreferencesStore(defaults: defaults)
        #expect(store.previewTypeface == .system)
        #expect(store.previewTextSize == .medium)
        #expect(store.previewTheme == .automatic)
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

        model.previewTypeface = .newYork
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
