import Foundation
import Observation
import SwiftUI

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

    /// Names of style files that could not be read at launch, so the library
    /// window can say so rather than losing them silently.
    private(set) var unreadableStyleFiles: [String] = []

    /// The most recent save or delete failure, for the library window to show.
    private(set) var lastPersistenceError: String?

    // Settings, exposed so the Settings window can read and write them.
    //
    // Stored rather than computed forwards to PreferencesStore: @Observable
    // tracks stored properties only, so a computed forward writes the
    // preference but publishes nothing, and the control that changed it never
    // re-renders. The writes happen in didSet instead.

    var playsCopySound: Bool {
        didSet { preferences.playsCopySound = playsCopySound }
    }

    var defaultStyleID: UUID? {
        didSet { preferences.defaultStyleID = defaultStyleID }
    }

    var defaultAmount: GenerationAmount? {
        didSet { preferences.defaultAmount = defaultAmount }
    }

    /// Whether Settings and Quit stay out of the menu until Option is held.
    var hidesSettingsAndQuit: Bool {
        didSet { preferences.hidesSettingsAndQuit = hidesSettingsAndQuit }
    }

    /// Every optional style the app ships, installed or not.
    let availableExtraStyles: [TextStyle]

    /// Which style the library window has selected.
    ///
    /// Held here rather than in the view so the menu commands can act on it —
    /// menu bar commands are built by the app, not by the window.
    var librarySelection: UUID?

    /// Set when a menu command asks for an export. The library window watches
    /// this, runs the save panel, and clears it.
    var exportRequest: UUID?

    /// Set when a menu command asks to import. The window owns the open panel.
    var importRequested = false

    /// A style awaiting confirmation before deletion. Deleting is permanent and
    /// there is no undo, so it is confirmed rather than done silently.
    var pendingDeletion: TextStyle?

    /// How sentences are shown while reading a style. Display only: generated
    /// text is plain text and carries no font.
    var previewTypeface: PreviewTypeface {
        didSet { preferences.previewTypeface = previewTypeface }
    }

    var previewTextSize: PreviewTextSize {
        didSet { preferences.previewTextSize = previewTextSize }
    }


    var previewFont: Font {
        previewTypeface.font(size: previewTextSize.pointSize)
    }

    private let generator: any TextGenerating
    private let clipboard: any ClipboardWriting
    private let preferences: PreferencesStore
    private let userStyles: UserStyleStore?

    /// - Parameter userStyles: where custom styles are stored. Defaults to
    ///   nothing rather than to the real directory: a caller that forgets to
    ///   supply one — a test, most likely — should get no persistence at all,
    ///   not somebody's actual library.
    init(
        styles: [TextStyle] = StyleRepository().loadBundledStyles(),
        extraStyles: [TextStyle] = StyleRepository().loadExtraStyles(),
        userStyles: UserStyleStore? = nil,
        generator: any TextGenerating = TextGenerator(),
        clipboard: any ClipboardWriting = ClipboardService(),
        preferences: PreferencesStore = PreferencesStore()
    ) {
        self.generator = generator
        self.clipboard = clipboard
        self.preferences = preferences
        self.userStyles = userStyles

        let loaded = userStyles?.load()
        self.unreadableStyleFiles = loaded?.failedFiles ?? []

        // Optional styles are present in the app from the start but only join
        // the library once installed.
        self.availableExtraStyles = extraStyles
        let installed = preferences.installedExtraStyleIDs
        let installedExtras = extraStyles.filter { installed.contains($0.id) }

        // Bundled styles first, then the user's own, each alphabetical within
        // its group, so the order is stable between launches.
        // Either source may disable a style: preferences carry the user's
        // choice, and a caller may hand over one that is already off. Assigning
        // from preferences alone would quietly re-enable the latter.
        let disabled = preferences.disabledStyleIDs
        self.styles = (styles + installedExtras + (loaded?.styles ?? [])).map { style in
            var style = style
            style.isEnabled = style.isEnabled && !disabled.contains(style.id)
            return style
        }

        // The previous selection wins after first use; the configured default
        // only fills in before there is one.
        self.playsCopySound = preferences.playsCopySound
        self.defaultStyleID = preferences.defaultStyleID
        self.defaultAmount = preferences.defaultAmount
        self.hidesSettingsAndQuit = preferences.hidesSettingsAndQuit
        self.previewTypeface = preferences.previewTypeface
        self.previewTextSize = preferences.previewTextSize

        self.selectedAmount = preferences.hasChosenAmount
            ? preferences.selectedAmount
            : (preferences.defaultAmount ?? preferences.selectedAmount)

        self.lastCopied = preferences.lastCopied

        // A remembered style that no longer exists falls back to the first
        // available one rather than leaving the app with nothing selected.
        let remembered = preferences.selectedStyleID ?? preferences.defaultStyleID
        let available = self.styles
        self.selectedStyleID = available.contains { $0.id == remembered && $0.isEnabled }
            ? remembered
            : available.first(where: \.isEnabled)?.id
    }

    /// Styles offered in the menu bar. Disabled styles are hidden there but
    /// remain in the library manager.
    var enabledStyles: [TextStyle] {
        styles.filter(\.isEnabled)
    }

    var selectedStyle: TextStyle? {
        styles.first { $0.id == selectedStyleID }
    }

    // MARK: - Optional styles

    /// Optional styles not yet in the library.
    var uninstalledExtraStyles: [TextStyle] {
        availableExtraStyles.filter { extra in
            !styles.contains { $0.id == extra.id }
        }
    }

    func isInstalled(_ extra: TextStyle) -> Bool {
        styles.contains { $0.id == extra.id }
    }

    /// Adds an optional style to the library. It stays a built-in style, so it
    /// is read-only and can be duplicated like any other (decision D006).
    func install(_ extra: TextStyle) {
        // Only styles the app ships. Without this, install is a path that adds
        // a library entry from outside the vetted set — and one carrying
        // .bundled would arrive uneditable and undeletable.
        guard availableExtraStyles.contains(where: { $0.id == extra.id }) else { return }
        guard !isInstalled(extra) else { return }

        var installed = preferences.installedExtraStyleIDs
        installed.insert(extra.id)
        preferences.installedExtraStyleIDs = installed

        var style = extra
        style.isEnabled = !preferences.disabledStyleIDs.contains(extra.id)
        styles.append(style)
        styles.sort { lhs, rhs in
            if lhs.origin != rhs.origin { return lhs.origin == .bundled }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }

    /// Removes an optional style from the library. Nothing is deleted: the
    /// style ships with the app and can be installed again.
    func uninstall(_ extra: TextStyle) {
        guard isInstalled(extra) else { return }

        var installed = preferences.installedExtraStyleIDs
        installed.remove(extra.id)
        preferences.installedExtraStyleIDs = installed

        styles.removeAll { $0.id == extra.id }

        if selectedStyleID == extra.id {
            selectedStyleID = enabledStyles.first?.id
        }
        if librarySelection == extra.id {
            librarySelection = styles.first?.id
        }
    }

    /// Installs every optional style in one go.
    func installAllExtraStyles() {
        for extra in uninstalledExtraStyles {
            install(extra)
        }
    }

    // MARK: - Library management

    /// Adds a new, empty custom style and returns it, so the UI can select it.
    @discardableResult
    func createStyle(named name: String = "Untitled Style") -> TextStyle {
        let style = TextStyle(
            id: UUID(),
            name: uniqueName(from: name),
            description: "",
            sentences: [],
            isEnabled: true,
            origin: .user
        )
        styles.append(style)
        persist(style)
        return style
    }

    /// Adds a style that came from a `.loremstyle` file.
    func add(imported style: TextStyle) {
        styles.append(style)
        persist(style)
    }

    /// Writes a custom style to disk. Failures are surfaced rather than
    /// swallowed, because losing user content silently is not acceptable.
    private func persist(_ style: TextStyle) {
        guard style.isEditable else { return }

        do {
            try userStyles?.save(style)
            lastPersistenceError = nil
        } catch {
            lastPersistenceError = error.localizedDescription
        }
    }

    /// Copies a style into an editable one. This is how bundled styles are
    /// changed: they are read-only themselves (decision D006).
    @discardableResult
    func duplicate(_ style: TextStyle) -> TextStyle {
        var copy = style
        copy.id = UUID()
        copy.name = uniqueName(from: "\(style.name) Copy")
        copy.origin = .user
        copy.isEnabled = true

        let insertIndex = styles.firstIndex { $0.id == style.id }.map { $0 + 1 } ?? styles.endIndex
        styles.insert(copy, at: insertIndex)
        persist(copy)
        return copy
    }

    /// Deletes a custom style. Bundled styles cannot be deleted.
    func delete(_ style: TextStyle) {
        guard style.isEditable else { return }
        styles.removeAll { $0.id == style.id }

        // Forget that it was ever disabled. Without this the identifier lingers
        // in the disabled set, and re-importing the same style later brings it
        // back switched off for no reason the user can see.
        var disabled = preferences.disabledStyleIDs
        if disabled.remove(style.id) != nil {
            preferences.disabledStyleIDs = disabled
        }

        do {
            try userStyles?.delete(style)
            lastPersistenceError = nil
        } catch {
            lastPersistenceError = error.localizedDescription
        }

        if selectedStyleID == style.id {
            selectedStyleID = enabledStyles.first?.id ?? styles.first?.id
        }
    }

    /// Applies edits to a custom style. Ignored for bundled styles, so a
    /// mistake in the UI cannot quietly change read-only content.
    func update(_ style: TextStyle) {
        guard style.isEditable, let index = styles.firstIndex(where: { $0.id == style.id }) else {
            return
        }
        styles[index] = style
        persist(style)
    }

    /// Enables or disables a style.
    ///
    /// Refuses to disable the last enabled style: the menu bar must always have
    /// something to generate from.
    func setEnabled(_ isEnabled: Bool, for style: TextStyle) {
        guard let index = styles.firstIndex(where: { $0.id == style.id }) else { return }
        guard isEnabled || canDisable(style) else { return }

        styles[index].isEnabled = isEnabled

        var disabled = preferences.disabledStyleIDs
        if isEnabled {
            disabled.remove(style.id)
        } else {
            disabled.insert(style.id)
        }
        preferences.disabledStyleIDs = disabled

        // Keep the menu bar pointing at something usable.
        if !isEnabled, selectedStyleID == style.id {
            selectedStyleID = enabledStyles.first?.id
        } else if selectedStyleID == nil {
            selectedStyleID = enabledStyles.first?.id
        }
    }

    /// Whether this style may be disabled, i.e. it is not the last one enabled.
    func canDisable(_ style: TextStyle) -> Bool {
        guard style.isEnabled else { return true }
        return enabledStyles.count > 1
    }

    /// Appends a numeric suffix until the name is unused.
    private func uniqueName(from name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = trimmed.isEmpty ? "Untitled Style" : trimmed

        var candidate = base
        var suffix = 2
        while styles.contains(where: { $0.name == candidate }) {
            candidate = "\(base) \(suffix)"
            suffix += 1
        }
        return candidate
    }

    /// Whether the selected style can actually produce text.
    ///
    /// A newly created style has no sentences yet, and generating from it would
    /// fail. Offering Copy in that state produces a command that does nothing,
    /// with no explanation — so the command is withheld instead.
    var canGenerate: Bool {
        guard let style = selectedStyle else { return false }
        return style.sentences.contains(where: ImportExportService.hasVisibleCharacters)
    }

    /// The style the library window has selected, if any.
    var selectedLibraryStyle: TextStyle? {
        guard let librarySelection else { return nil }
        return styles.first { $0.id == librarySelection }
    }

    /// Asks the library window to export the current selection.
    func requestExport() {
        guard librarySelection != nil else { return }
        exportRequest = librarySelection
    }

    func clearExportRequest() {
        exportRequest = nil
    }

    /// Whether a particular style can produce text, for the Option-held
    /// variants that switch style and copy in one click — they have to test the
    /// style the menu item represents, not the one currently selected.
    func canGenerate(forStyleWith id: UUID) -> Bool {
        guard let style = styles.first(where: { $0.id == id }) else { return false }
        return style.sentences.contains(where: ImportExportService.hasVisibleCharacters)
    }

    /// Whether a style file with this identifier exists in storage, including
    /// one that could not be read.
    ///
    /// An import has to ask this as well as checking `styles`: a file that
    /// failed to decode is not in the library, but its identifier is still
    /// taken and writing over it would destroy content the user was told had
    /// been left in place.
    func isStyleFileOnDisk(_ id: UUID) -> Bool {
        userStyles?.exists(id) ?? false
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
