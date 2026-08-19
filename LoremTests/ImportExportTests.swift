import Foundation
import Testing

@testable import Lorem

@Suite("Import and export")
struct ImportExportTests {

    private let service = ImportExportService()

    private static func styleFileJSON(
        formatVersion: Int = 1,
        id: String = UUID().uuidString,
        name: String = "Imported Style",
        description: String = "A description.",
        sentences: [String] = ["First sentence.", "Second sentence."]
    ) -> Data {
        let sentenceList = sentences
            .map { "\"\($0)\"" }
            .joined(separator: ", ")

        let json = """
        {"formatVersion": \(formatVersion), "id": "\(id)", "name": "\(name)", \
        "description": "\(description)", "sentences": [\(sentenceList)]}
        """
        return Data(json.utf8)
    }

    private static func existing(name: String = "Existing", id: UUID = UUID()) -> TextStyle {
        TextStyle(
            id: id,
            name: name,
            description: "",
            sentences: ["A sentence."],
            isEnabled: true,
            origin: .user
        )
    }

    // MARK: - Valid imports

    @Test("A valid version 1 file imports")
    func validFileImports() throws {
        let style = try service.importStyle(from: Self.styleFileJSON(), existing: [])

        #expect(style.name == "Imported Style")
        #expect(style.sentences == ["First sentence.", "Second sentence."])
        #expect(style.origin == .user, "imported styles are editable, never bundled")
        #expect(style.isEnabled)
    }

    @Test("A blank sentence rejects the file rather than being dropped silently")
    func blankSentenceRejected() {
        let data = Self.styleFileJSON(sentences: ["Real sentence.", "   ", "Another real one."])

        // Docs/DATA_FORMAT.md makes visible characters a condition of validity,
        // and AGENTS.md forbids discarding user content without saying so.
        #expect(throws: ImportExportService.ImportError.blankSentence) {
            try service.importStyle(from: data, existing: [])
        }
    }

    @Test("A sentence of invisible characters counts as blank")
    func zeroWidthSentenceRejected() {
        // Real zero-width scalars, not escaped text: a sentence that is present
        // in the file but invisible to a reader.
        let data = Self.styleFileJSON(sentences: ["Real sentence.", "\u{200B}\u{FEFF}"])

        #expect(throws: ImportExportService.ImportError.blankSentence) {
            try service.importStyle(from: data, existing: [])
        }
    }

    @Test("Ordinary sentences are kept exactly as written")
    func sentencesPreservedVerbatim() throws {
        let data = Self.styleFileJSON(sentences: ["Real sentence.", "Another real one."])
        let style = try service.importStyle(from: data, existing: [])

        #expect(style.sentences == ["Real sentence.", "Another real one."])
    }

    // MARK: - Rejections

    @Test("An unsupported format version is rejected")
    func unsupportedVersionRejected() {
        #expect(throws: ImportExportService.ImportError.unsupportedVersion(2)) {
            try service.importStyle(from: Self.styleFileJSON(formatVersion: 2), existing: [])
        }
    }

    @Test("A file with an empty name is rejected")
    func emptyNameRejected() {
        #expect(throws: ImportExportService.ImportError.emptyName) {
            try service.importStyle(from: Self.styleFileJSON(name: "   "), existing: [])
        }
    }

    @Test("A file with no sentences is rejected")
    func noSentencesRejected() {
        #expect(throws: ImportExportService.ImportError.noSentences) {
            try service.importStyle(from: Self.styleFileJSON(sentences: []), existing: [])
        }
    }

    @Test("A file whose sentences are all blank is rejected")
    func blankSentencesOnlyRejected() {
        #expect(throws: ImportExportService.ImportError.blankSentence) {
            try service.importStyle(from: Self.styleFileJSON(sentences: ["  ", " "]), existing: [])
        }
    }

    @Test("An invalid identifier is rejected as malformed")
    func invalidUUIDRejected() {
        #expect(throws: ImportExportService.ImportError.malformed) {
            try service.importStyle(from: Self.styleFileJSON(id: "not-a-uuid"), existing: [])
        }
    }

    @Test("Content that is not JSON at all is rejected")
    func malformedJSONRejected() {
        #expect(throws: ImportExportService.ImportError.malformed) {
            try service.importStyle(from: Data("not json".utf8), existing: [])
        }
    }

    @Test("A file over the size limit is rejected before being parsed")
    func oversizedFileRejected() {
        let huge = Data(repeating: UInt8(ascii: "{"), count: Constants.maximumImportFileSize + 1)

        #expect(throws: ImportExportService.ImportError.fileTooLarge) {
            try service.importStyle(from: huge, existing: [])
        }
    }

    @Test("A missing file is reported rather than crashing")
    func missingFileRejected() {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("does-not-exist-\(UUID().uuidString).loremstyle")

        #expect(throws: ImportExportService.ImportError.unreadableFile) {
            try service.importStyle(from: url, existing: [])
        }
    }

    // MARK: - Collisions

    @Test("An identifier collision gets a new identifier, leaving the original alone")
    func identifierCollisionResolved() throws {
        let existingID = UUID()
        let present = [Self.existing(name: "Something Else", id: existingID)]

        let imported = try service.importStyle(
            from: Self.styleFileJSON(id: existingID.uuidString),
            existing: present
        )

        #expect(imported.id != existingID, "the existing style must not be overwritten")
        #expect(imported.name == "Imported Style", "the name is kept when only the id collides")
    }

    @Test("A name collision gets a numeric suffix")
    func nameCollisionResolved() throws {
        let present = [Self.existing(name: "Imported Style")]

        let imported = try service.importStyle(from: Self.styleFileJSON(), existing: present)

        #expect(imported.name == "Imported Style 2")
    }

    @Test("Repeated name collisions keep counting up")
    func repeatedNameCollisions() throws {
        var present = [Self.existing(name: "Imported Style")]

        for expected in ["Imported Style 2", "Imported Style 3", "Imported Style 4"] {
            let imported = try service.importStyle(from: Self.styleFileJSON(), existing: present)
            #expect(imported.name == expected)
            present.append(imported)
        }
    }

    // MARK: - Export

    @Test("Export produces a file that imports back unchanged")
    func exportRoundTrips() throws {
        let original = TextStyle(
            id: UUID(),
            name: "Round Trip",
            description: "Survives a journey.",
            sentences: ["One sentence.", "Two sentences.", "Three sentences."],
            isEnabled: true,
            origin: .user
        )

        let data = try service.exportData(for: original)
        let reimported = try service.importStyle(from: data, existing: [])

        #expect(reimported.id == original.id)
        #expect(reimported.name == original.name)
        #expect(reimported.description == original.description)
        #expect(reimported.sentences == original.sentences)
    }

    @Test("An exported bundled style becomes an editable copy when imported")
    func exportedBundledStyleImportsAsEditable() throws {
        let bundled = TextStyle(
            id: UUID(),
            name: "Classic",
            description: "",
            sentences: ["A sentence."],
            isEnabled: true,
            origin: .bundled
        )

        let data = try service.exportData(for: bundled)
        let imported = try service.importStyle(from: data, existing: [])

        #expect(imported.origin == .user)
        #expect(imported.isEditable)
    }

    @Test("Exported files use the documented schema")
    func exportedSchemaIsDocumented() throws {
        let style = Self.existing(name: "Schema Check")
        let data = try service.exportData(for: style)

        let object = try #require(
            try JSONSerialization.jsonObject(with: data) as? [String: Any]
        )

        #expect(object["formatVersion"] as? Int == 1)
        #expect(object["id"] as? String == style.id.uuidString)
        #expect(object["name"] as? String == "Schema Check")
        #expect(object["sentences"] as? [String] == style.sentences)
        #expect(object.keys.sorted() == ["description", "formatVersion", "id", "name", "sentences"])
    }

    @Test("Suggested filenames are safe and carry the right extension")
    func suggestedFilenames() {
        let awkward = TextStyle(
            id: UUID(),
            name: "My/Style: \"Draft\"",
            description: "",
            sentences: ["A sentence."],
            isEnabled: true,
            origin: .user
        )

        let filename = service.suggestedFilename(for: awkward)

        #expect(filename.hasSuffix(".loremstyle"))
        #expect(filename.contains("/") == false)
        #expect(filename.contains(":") == false)
        #expect(filename.contains("\"") == false)
    }

    @Test("A style with an unusable name still exports under a fallback")
    func unusableNameFallsBack() {
        let style = TextStyle(
            id: UUID(),
            name: "///",
            description: "",
            sentences: ["A sentence."],
            isEnabled: true,
            origin: .user
        )

        #expect(service.suggestedFilename(for: style) == "Style.loremstyle")
    }

    @Test("An import cannot overwrite a style file that failed to load")
    func importDoesNotOverwriteAnUnreadableFile() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = try UserStyleStore(directory: directory)

        // A file on disk that cannot be decoded. It is reported as unreadable
        // and deliberately kept out of the library, so a collision check that
        // only consults the library cannot see it.
        let strandedID = UUID()
        let strandedURL = directory.appendingPathComponent("\(strandedID.uuidString).json")
        let corrupt = Data("{ not a style".utf8)
        try corrupt.write(to: strandedURL)

        let loaded = store.load()
        #expect(loaded.styles.isEmpty)
        #expect(loaded.failedFiles.isEmpty == false)

        // An import arriving with that same identifier.
        let incoming = """
        {
          "formatVersion": 1,
          "id": "\(strandedID.uuidString)",
          "name": "Incoming",
          "description": "",
          "sentences": ["A sentence."]
        }
        """

        let imported = try ImportExportService().importStyle(
            from: Data(incoming.utf8),
            existing: loaded.styles,
            isIdentifierTaken: store.exists
        )

        #expect(imported.id != strandedID, "the import kept an identifier that is already taken on disk")

        try store.save(imported)

        // The unreadable file is still there, byte for byte. The window tells
        // the user it was left in place; that has to stay true.
        #expect(try Data(contentsOf: strandedURL) == corrupt)
    }
}