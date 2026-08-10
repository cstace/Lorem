import Foundation
import Observation

/// The app's shared state: which styles exist, what is selected, and what was
/// generated or copied last.
///
/// Deliberately small. Generation, clipboard access and persistence live in
/// their own types; this model only coordinates them.
@MainActor
@Observable
final class AppModel {
    private(set) var styles: [TextStyle]

    /// The most recently copied result, behind Copy Again. Exactly one result is
    /// kept: Lorem is not a clipboard manager (decision D005).
    private(set) var lastCopied: GeneratedText? {
        didSet { preferences.lastCopied = lastCopied }
    }

    var selectedStyleID: UUID? {
        didSet { preferences.selectedStyleID = selectedStyleID }
    }

    var selectedAmount: GenerationAmount {
        didSet { preferences.selectedAmount = selectedAmount }
    }

    private let generator: any TextGenerating
    private let clipboard: any ClipboardWriting
    private let preferences: PreferencesStore

    init(
        styles: [TextStyle] = StyleRepository().loadBundledStyles(),
        generator: any TextGenerating = TextGenerator(),
        clipboard: any ClipboardWriting = ClipboardService(),
        preferences: PreferencesStore = PreferencesStore()
    ) {
        self.generator = generator
        self.clipboard = clipboard
        self.preferences = preferences
        self.styles = styles
        self.selectedAmount = preferences.selectedAmount
        self.lastCopied = preferences.lastCopied

        // A remembered style that no longer exists falls back to the first
        // available one rather than leaving the app with nothing selected.
        let remembered = preferences.selectedStyleID
        self.selectedStyleID = styles.contains { $0.id == remembered } ? remembered : styles.first?.id
    }

    /// Styles offered in the menu bar. Disabled styles are hidden there but
    /// remain in the library manager.
    var enabledStyles: [TextStyle] {
        styles.filter(\.isEnabled)
    }

    var selectedStyle: TextStyle? {
        styles.first { $0.id == selectedStyleID }
    }

    /// Whether there is a previous result to put back on the clipboard.
    var canCopyAgain: Bool {
        lastCopied != nil
    }

    /// Puts the previous result back on the clipboard, unchanged.
    ///
    /// Deliberately does not generate: the point is to recover text that was
    /// copied earlier and then displaced by something else.
    @discardableResult
    func copyAgain() -> GeneratedText? {
        guard let lastCopied else { return nil }
        clipboard.write(lastCopied.value)
        return lastCopied
    }

    /// Generates fresh text and puts it on the clipboard.
    ///
    /// Returns the result so callers can confirm success; a failure is returned
    /// as `nil` and never silently discards a previous result.
    @discardableResult
    func copy() -> GeneratedText? {
        guard let style = selectedStyle else { return nil }

        do {
            let result = try generator.generate(style: style, amount: selectedAmount)
            clipboard.write(result.value)
            lastCopied = result
            return result
        } catch {
            return nil
        }
    }
}
