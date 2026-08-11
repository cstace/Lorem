import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    /// The exported `.loremstyle` type declared in the app's Info.plist.
    static let loremStyle = UTType(exportedAs: "com.cameronstace.Lorem.style")
}

/// Wraps an exported style so SwiftUI's export panel can write it.
struct StyleDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.loremStyle]

    let data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
