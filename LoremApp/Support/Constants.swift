import Foundation

enum Constants {
    /// Identifier for the library manager window scene.
    static let libraryWindowID = "library"

    /// Subdirectory holding bundled style resources inside the app bundle.
    static let bundledStylesDirectory = "Styles"

    enum PreferenceKey {
        static let selectedStyleID = "selectedStyleID"
        static let selectedAmount = "selectedAmount"
        static let lastCopied = "lastCopied"
    }
}
