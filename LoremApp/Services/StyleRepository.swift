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

    /// The styles present from the first launch.
    func loadBundledStyles() -> [TextStyle] {
        load(in: Constants.bundledStylesDirectory)
    }

    /// Styles that ship inside the app but stay dormant until installed from
    /// Settings. They are here rather than downloaded: Lorem makes no network
    /// requests, so "install" means reveal, not fetch.
    func loadExtraStyles() -> [TextStyle] {
        load(in: Constants.extraStylesDirectory)
    }

    /// Bundled styles in stable display order, sorted by name so the menu does
    /// not reorder itself between launches.
    private func load(in subdirectory: String) -> [TextStyle] {
        let urls = bundle.urls(
            forResourcesWithExtension: "json",
            subdirectory: subdirectory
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
