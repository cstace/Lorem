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
    func importStyle(
        from url: URL,
        existing: [TextStyle],
        isIdentifierTaken: (UUID) -> Bool = { _ in false }
    ) throws -> TextStyle {
        // Checked before reading, so an enormous file is rejected rather than
        // pulled into memory first.
        if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
           size > Constants.maximumImportFileSize {
            throw ImportError.fileTooLarge
        }

        let data: Data
        do {
            data = try Data(contentsOf: url, options: .mappedIfSafe)
        } catch {
            throw ImportError.unreadableFile
        }

        return try importStyle(from: data, existing: existing, isIdentifierTaken: isIdentifierTaken)
    }

    func importStyle(
        from data: Data,
        existing: [TextStyle],
        isIdentifierTaken: (UUID) -> Bool = { _ in false }
    ) throws -> TextStyle {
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

        guard !file.sentences.isEmpty else {
            throw ImportError.noSentences
        }

        // Docs/DATA_FORMAT.md makes "every sentence contains visible
        // characters" a condition of validity, and AGENTS.md forbids discarding
        // user content silently. So a blank sentence rejects the file rather
        // than being dropped without telling anyone.
        guard file.sentences.allSatisfy(Self.hasVisibleCharacters) else {
            throw ImportError.blankSentence
        }
        let sentences = file.sentences

        // A colliding identifier gets a fresh one, so an import never replaces a
        // style that is already there. The name is kept unless it collides too.
        //
        // `existing` is not enough on its own: a style whose file failed to
        // decode at launch is reported as unreadable and kept off that list, so
        // an import carrying its identifier used to sail through this check and
        // overwrite the file — while the window was saying the unreadable file
        // had been left in place. `isIdentifierTaken` asks the disk as well.
        let collides = existing.contains { $0.id == file.id } || isIdentifierTaken(file.id)
        let id = collides ? UUID() : file.id

        return TextStyle(
            id: id,
            name: uniqueName(from: name, existing: existing),
            description: file.description,
            sentences: sentences,
            isEnabled: true,
            origin: .user
        )
    }

    /// Whether a sentence contains anything a reader would actually see.
    ///
    /// Trimming whitespace alone is not enough: a line of zero-width spaces or
    /// format characters is invisible but not whitespace.
    static func hasVisibleCharacters(_ sentence: String) -> Bool {
        let invisible = CharacterSet.whitespacesAndNewlines
            .union(.controlCharacters)
            .union(CharacterSet(charactersIn: "\u{200B}\u{200C}\u{200D}\u{2060}\u{FEFF}"))

        return sentence.unicodeScalars.contains { !invisible.contains($0) }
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
        case blankSentence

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
            case .blankSentence:
                "The style contains a sentence with nothing visible in it."
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .unsupportedVersion:
                "A newer version of Lorem may be able to open it."
            case .unreadableFile, .fileTooLarge, .malformed, .emptyName, .noSentences, .blankSentence:
                "Check that the file was exported by Lorem and hasn’t been edited."
            }
        }
    }
}
