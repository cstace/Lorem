import Foundation

/// Reads and writes `.loremstyle` files, per `Docs/DATA_FORMAT.md`.
///
/// Import is deliberately strict: a file is either valid and added, or rejected
/// with a reason a person can act on. Nothing is half-imported.
struct ImportExportService {

    // MARK: - Import

    /// Validates a file and resolves it against the styles already present.
    ///
    /// - Parameter existing: styles already in the library, used to resolve
    ///   identifier and name collisions without overwriting anything.
    func importStyle(from url: URL, existing: [TextStyle]) throws -> TextStyle {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw ImportError.unreadableFile
        }

        return try importStyle(from: data, existing: existing)
    }

    func importStyle(from data: Data, existing: [TextStyle]) throws -> TextStyle {
        guard data.count <= Constants.maximumImportFileSize else {
            throw ImportError.fileTooLarge
        }

        let file: StyleFile
        do {
            file = try JSONDecoder().decode(StyleFile.self, from: data)
        } catch {
            throw ImportError.malformed
        }

        guard StyleFile.supportedFormatVersions.contains(file.formatVersion) else {
            throw ImportError.unsupportedVersion(file.formatVersion)
        }

        let name = file.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            throw ImportError.emptyName
        }

        let sentences = file.sentences.filter {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        guard !sentences.isEmpty else {
            throw ImportError.noSentences
        }

        // A colliding identifier gets a fresh one, so an import never replaces a
        // style that is already there. The name is kept unless it collides too.
        let id = existing.contains { $0.id == file.id } ? UUID() : file.id

        return TextStyle(
            id: id,
            name: uniqueName(from: name, existing: existing),
            description: file.description,
            sentences: sentences,
            isEnabled: true,
            origin: .user
        )
    }

    private func uniqueName(from name: String, existing: [TextStyle]) -> String {
        guard existing.contains(where: { $0.name == name }) else { return name }

        var suffix = 2
        var candidate = "\(name) \(suffix)"
        while existing.contains(where: { $0.name == candidate }) {
            suffix += 1
            candidate = "\(name) \(suffix)"
        }
        return candidate
    }

    // MARK: - Export

    /// The bytes of a `.loremstyle` file for this style.
    func exportData(for style: TextStyle) throws -> Data {
        let file = StyleFile(
            formatVersion: StyleFile.currentFormatVersion,
            id: style.id,
            name: style.name,
            description: style.description,
            sentences: style.sentences
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(file)
    }

    /// A filename that is safe on disk and recognisable to a person.
    func suggestedFilename(for style: TextStyle) -> String {
        let allowed = CharacterSet.alphanumerics.union(.whitespaces).union(CharacterSet(charactersIn: "-_"))
        let cleaned = style.name.unicodeScalars.filter { allowed.contains($0) }
        let base = String(String.UnicodeScalarView(cleaned)).trimmingCharacters(in: .whitespaces)

        return "\(base.isEmpty ? "Style" : base).\(Constants.styleFileExtension)"
    }
}

// MARK: - Errors

extension ImportExportService {
    enum ImportError: LocalizedError, Equatable {
        case unreadableFile
        case fileTooLarge
        case malformed
        case unsupportedVersion(Int)
        case emptyName
        case noSentences

        var errorDescription: String? {
            switch self {
            case .unreadableFile:
                "The file could not be opened."
            case .fileTooLarge:
                "The file is too large to be a style."
            case .malformed:
                "The file isn’t a valid Lorem style."
            case .unsupportedVersion(let version):
                "This style uses format version \(version), which this version of Lorem doesn’t support."
            case .emptyName:
                "The style has no name."
            case .noSentences:
                "The style contains no sentences."
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .unsupportedVersion:
                "A newer version of Lorem may be able to open it."
            case .unreadableFile, .fileTooLarge, .malformed, .emptyName, .noSentences:
                "Check that the file was exported by Lorem and hasn’t been edited."
            }
        }
    }
}
