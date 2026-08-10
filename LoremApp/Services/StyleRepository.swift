import Foundation

/// Supplies the styles the rest of the app works with.
///
/// For now that means the read-only bundled styles (decision D006). User styles,
/// enable/disable state and Application Support storage arrive in Phases 5–6.
struct StyleRepository: Sendable {
    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    /// Bundled styles in stable display order, sorted by name so the menu does
    /// not reorder itself between launches.
    func loadBundledStyles() -> [TextStyle] {
        let urls = bundle.urls(
            forResourcesWithExtension: "json",
            subdirectory: Constants.bundledStylesDirectory
        ) ?? []

        let decoder = JSONDecoder()

        // One unreadable resource must not hide the others, so failures are
        // skipped rather than propagated.
        let styles = urls.compactMap { url -> TextStyle? in
            guard
                let data = try? Data(contentsOf: url),
                let file = try? decoder.decode(StyleFile.self, from: data),
                StyleFile.supportedFormatVersions.contains(file.formatVersion),
                !file.sentences.isEmpty
            else {
                return nil
            }
            return file.textStyle(origin: .bundled)
        }

        return styles.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
