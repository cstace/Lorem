import Foundation

enum Constants {
    /// Identifier for the library manager window scene.
    static let libraryWindowID = "library"

    /// Subdirectory holding bundled style resources inside the app bundle.
    static let bundledStylesDirectory = "Styles"

    /// Optional styles, shipped dormant and installed from Settings.
    static let extraStylesDirectory = "Styles/Extras"

    /// Subdirectory of Application Support holding user-created styles.
    static let userStylesDirectory = "Styles"

    /// File extension for exchanging styles between installations.
    static let styleFileExtension = "loremstyle"

    /// A conservative ceiling on imported files, per Docs/DATA_FORMAT.md.
    static let maximumImportFileSize = 1_000_000

    enum PreferenceKey {
        static let selectedStyleID = "selectedStyleID"
        static let selectedAmount = "selectedAmount"
        static let lastCopied = "lastCopied"
        static let disabledStyleIDs = "disabledStyleIDs"
        static let showsCopyConfirmation = "showsCopyConfirmation"
        static let defaultStyleID = "defaultStyleID"
        static let defaultAmount = "defaultAmount"
        static let hidesSettingsAndQuit = "hidesSettingsAndQuit"
        static let previewTypeface = "previewTypeface"
        static let previewTextSize = "previewTextSize"
        static let previewTheme = "previewTheme"
        static let installedExtraStyleIDs = "installedExtraStyleIDs"
    }
}
