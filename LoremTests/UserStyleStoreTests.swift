import Foundation
import Testing

@testable import Lorem

@Suite("User style storage")
struct UserStyleStoreTests {

    /// A throwaway directory per test, removed afterwards.
    private static func makeStore() throws -> (store: UserStyleStore, directory: URL) {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("LoremTests-\(UUID().uuidString)", isDirectory: true)
        return (try UserStyleStore(directory: directory), directory)
    }

    private static func style(
        name: String = "Custom",
        sentences: [String] = ["A sentence.", "Another sentence."]
    ) -> TextStyle {
        TextStyle(
            id: UUID(),
            name: name,
            description: "A description.",
            sentences: sentences,
            isEnabled: true,
            origin: .user
        )
    }

    // MARK: - Round trip

    @Test("A saved style loads back with its content intact")
    func saveAndLoad() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let original = Self.style()
        try store.save(original)

        let loaded = try #require(store.load().styles.first)
        #expect(loaded.id == original.id)
        #expect(loaded.name == original.name)
        #expect(loaded.description == original.description)
        #expect(loaded.sentences == original.sentences)
        #expect(loaded.origin == .user, "styles read from disk are always the user's")
    }

    @Test("The storage directory is created when it does not exist")
    func createsMissingDirectory() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("LoremTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        #expect(FileManager.default.fileExists(atPath: directory.path) == false)
        _ = try UserStyleStore(directory: directory)
        #expect(FileManager.default.fileExists(atPath: directory.path))
    }

    @Test("Saving twice replaces rather than duplicates")
    func savingTwiceReplaces() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        var style = Self.style()
        try store.save(style)

        style.name = "Renamed"
        try store.save(style)

        let loaded = store.load().styles
        #expect(loaded.count == 1)
        #expect(loaded.first?.name == "Renamed")
    }

    @Test("Many styles round-trip independently")
    func multipleStyles() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let styles = (1...5).map { Self.style(name: "Style \($0)") }
        for style in styles {
            try store.save(style)
        }

        let loaded = store.load().styles
        #expect(loaded.count == 5)
        #expect(Set(loaded.map(\.id)) == Set(styles.map(\.id)))
    }

    @Test("Styles come back in a stable order")
    func stableOrdering() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        for name in ["Zebra", "apple", "Mango"] {
            try store.save(Self.style(name: name))
        }

        let first = store.load().styles.map(\.name)
        let second = store.load().styles.map(\.name)
        #expect(first == second)
        #expect(first == ["apple", "Mango", "Zebra"])
    }

    // MARK: - Deleting

    @Test("A deleted style is gone from disk")
    func deleteRemovesFile() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let style = Self.style()
        try store.save(style)
        #expect(store.exists(style.id))

        try store.delete(style)

        #expect(store.exists(style.id) == false)
        #expect(store.load().styles.isEmpty)
    }

    @Test("Deleting something that is not there is not an error")
    func deleteMissingFileSucceeds() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        try store.delete(Self.style())
    }

    // MARK: - Damaged files

    @Test("One corrupt file does not stop the others loading")
    func corruptFileIsIsolated() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let good = Self.style(name: "Good")
        try store.save(good)

        let corrupt = directory.appendingPathComponent("\(UUID().uuidString).json")
        try Data("{ not json at all".utf8).write(to: corrupt)

        let result = store.load()
        #expect(result.styles.count == 1)
        #expect(result.styles.first?.name == "Good")
        #expect(result.failedFiles.count == 1)
    }

    @Test("A corrupt file is reported but left on disk to be recovered")
    func corruptFileIsNotDeleted() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let corrupt = directory.appendingPathComponent("\(UUID().uuidString).json")
        try Data("salvageable content".utf8).write(to: corrupt)

        _ = store.load()

        #expect(FileManager.default.fileExists(atPath: corrupt.path), "user content must not be destroyed")
    }

    @Test("A file from an unsupported future version is skipped, not misread")
    func unsupportedVersionSkipped() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let future = """
        {"formatVersion": 99, "id": "\(UUID().uuidString)", "name": "Future", \
        "description": "", "sentences": ["Hello."]}
        """
        try Data(future.utf8).write(to: directory.appendingPathComponent("\(UUID().uuidString).json"))

        let result = store.load()
        #expect(result.styles.isEmpty)
        #expect(result.failedFiles.count == 1)
    }

    @Test("Files that are not styles are ignored")
    func nonJSONFilesIgnored() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        try store.save(Self.style())
        try Data("notes".utf8).write(to: directory.appendingPathComponent("readme.txt"))

        let result = store.load()
        #expect(result.styles.count == 1)
        #expect(result.failedFiles.isEmpty)
    }

    // MARK: - Atomicity

    @Test("A failed write leaves the previous file intact")
    func failedWriteKeepsPreviousFile() throws {
        let (store, directory) = try Self.makeStore()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)
            try? FileManager.default.removeItem(at: directory)
        }

        let style = Self.style(name: "Original")
        try store.save(style)

        // Make the directory read-only so the next write cannot succeed.
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: directory.path)

        var edited = style
        edited.name = "Edited"
        edited.sentences = ["Replaced."]
        #expect(throws: (any Error).self) {
            try store.save(edited)
        }

        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)

        let loaded = try #require(store.load().styles.first)
        #expect(loaded.name == "Original", "the previous file must survive a failed write")
        #expect(loaded.sentences == style.sentences)
    }

    // MARK: - Written format

    // MARK: - Through the app model

    @MainActor
    @Test("Custom styles survive a relaunch, with their enabled state")
    func customStylesSurviveRelaunch() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let preferences = PreferencesStore(
            defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
        )
        let bundled = TextStyle(
            id: UUID(),
            name: "Bundled",
            description: "",
            sentences: ["A bundled sentence."],
            isEnabled: true,
            origin: .bundled
        )

        let first = AppModel(
            styles: [bundled],
            userStyles: store,
            clipboard: ClipboardSpy(),
            preferences: preferences
        )

        var created = first.createStyle(named: "Survivor")
        created.sentences = ["It made it through."]
        first.update(created)
        first.setEnabled(false, for: created)

        // A fresh model stands in for the next launch.
        let second = AppModel(
            styles: [bundled],
            userStyles: store,
            clipboard: ClipboardSpy(),
            preferences: preferences
        )

        let reloaded = try #require(second.styles.first { $0.name == "Survivor" })
        #expect(reloaded.sentences == ["It made it through."])
        #expect(reloaded.isEnabled == false, "the disabled state must persist too")
        #expect(second.enabledStyles.contains { $0.id == reloaded.id } == false)
    }

    @MainActor
    @Test("A deleted style stays deleted after a relaunch")
    func deletionSurvivesRelaunch() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let preferences = PreferencesStore(
            defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
        )

        let first = AppModel(styles: [], userStyles: store, clipboard: ClipboardSpy(), preferences: preferences)
        let created = first.createStyle(named: "Temporary")
        first.delete(created)

        let second = AppModel(styles: [], userStyles: store, clipboard: ClipboardSpy(), preferences: preferences)
        #expect(second.styles.contains { $0.id == created.id } == false)
    }

    @MainActor
    @Test("An unreadable style file is reported to the app rather than hidden")
    func unreadableFileSurfacedToModel() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        try Data("broken".utf8).write(to: directory.appendingPathComponent("\(UUID().uuidString).json"))

        let model = AppModel(
            styles: [],
            userStyles: store,
            clipboard: ClipboardSpy(),
            preferences: PreferencesStore(
                defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
            )
        )

        #expect(model.unreadableStyleFiles.count == 1)
    }

    @Test("Files are written in the documented format")
    func writtenFormatMatchesSpecification() throws {
        let (store, directory) = try Self.makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }

        let style = Self.style()
        try store.save(style)

        let url = directory.appendingPathComponent("\(style.id.uuidString).json")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let object = try #require(json)

        #expect(object["formatVersion"] as? Int == 1)
        #expect(object["id"] as? String == style.id.uuidString)
        #expect(object["name"] as? String == style.name)
        #expect((object["sentences"] as? [String])?.count == style.sentences.count)
    }
}
