import Foundation

/// Stores custom styles as one JSON file each in Application Support.
///
/// One file per style so a single unreadable file costs one style rather than
/// the whole library, and so writes touch only what changed.
struct UserStyleStore {
    private let directory: URL
    private let fileManager: FileManager

    /// - Parameter directory: defaults to `Application Support/Styles`, which
    ///   inside the sandbox lives in the app's own container.
    init(directory: URL? = nil, fileManager: FileManager = .default) throws {
        self.fileManager = fileManager

        if let directory {
            self.directory = directory
        } else {
            self.directory = try fileManager
                .url(
                    for: .applicationSupportDirectory,
                    in: .userDomainMask,
                    appropriateFor: nil,
                    create: true
                )
                .appendingPathComponent(Constants.userStylesDirectory, isDirectory: true)
        }

        try createDirectoryIfNeeded()
    }

    private func createDirectoryIfNeeded() throws {
        var isDirectory: ObjCBool = false
        if fileManager.fileExists(atPath: directory.path, isDirectory: &isDirectory), isDirectory.boolValue {
            return
        }
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private func fileURL(for id: UUID) -> URL {
        directory.appendingPathComponent("\(id.uuidString).json", isDirectory: false)
    }

    // MARK: - Reading

    /// Every style that could be read.
    ///
    /// A file that fails to decode is skipped, never deleted: the user's content
    /// stays on disk where it can be recovered by hand, and the remaining styles
    /// still load. The names of skipped files are returned so the app can say
    /// something rather than silently losing a style.
    func load() -> (styles: [TextStyle], failedFiles: [String]) {
        let urls = (try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil
        )) ?? []

        let decoder = JSONDecoder()
        var styles: [TextStyle] = []
        var failed: [String] = []

        for url in urls where url.pathExtension == "json" {
            guard
                let data = try? Data(contentsOf: url),
                let file = try? decoder.decode(StyleFile.self, from: data),
                StyleFile.supportedFormatVersions.contains(file.formatVersion)
            else {
                failed.append(url.lastPathComponent)
                continue
            }
            styles.append(file.textStyle(origin: .user))
        }

        return (
            styles.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending },
            failed
        )
    }

    // MARK: - Writing

    /// Writes a style, replacing any previous version of it.
    ///
    /// The write is atomic, so an interrupted or failed save leaves the previous
    /// file intact rather than a half-written one.
    func save(_ style: TextStyle) throws {
        // Enforced at the boundary as well as by the caller: bundled styles are
        // immutable (decision D006), and a store that would write one is a
        // loaded gun regardless of who currently pulls the trigger.
        guard style.origin == .user else {
            throw StoreError.bundledStyleNotWritable(name: style.name)
        }

        let file = StyleFile(
            formatVersion: StyleFile.currentFormatVersion,
            id: style.id,
            name: style.name,
            description: style.description,
            sentences: style.sentences
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let data = try encoder.encode(file)
        try data.write(to: fileURL(for: style.id), options: .atomic)
    }

    func delete(_ style: TextStyle) throws {
        let url = fileURL(for: style.id)
        guard fileManager.fileExists(atPath: url.path) else { return }
        try fileManager.removeItem(at: url)
    }

    /// Whether a style already has a file on disk.
    func exists(_ id: UUID) -> Bool {
        fileManager.fileExists(atPath: fileURL(for: id).path)
    }

    enum StoreError: LocalizedError, Equatable {
        case bundledStyleNotWritable(name: String)

        var errorDescription: String? {
            switch self {
            case .bundledStyleNotWritable(let name):
                "“\(name)” is a built-in style and can’t be changed."
            }
        }

        var recoverySuggestion: String? {
            "Duplicate it first, then edit the copy."
        }
    }
}
