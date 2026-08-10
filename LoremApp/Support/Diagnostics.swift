import Foundation
import OSLog

/// Temporary instrumentation for tracking down a menu action that does not
/// reach its handler. Records events only — never generated text, never
/// anything a user typed or copied.
///
/// Writes to a file inside the app's own sandbox container as well as the
/// unified log, because the unified log proved unreadable during diagnosis.
///
/// Remove once the menu bar copy path is confirmed working.
enum Diagnostics {
    private static let logger = Logger(subsystem: "com.cameronstace.Lorem", category: "diagnostics")

    private static let fileURL: URL? = {
        try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        .appendingPathComponent("diagnostics.log")
    }()

    static func log(_ message: String) {
        logger.notice("\(message, privacy: .public)")

        guard let fileURL else { return }
        let line = "\(Date().formatted(.iso8601)) \(message)\n"
        guard let data = line.data(using: .utf8) else { return }

        if let handle = try? FileHandle(forWritingTo: fileURL) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: fileURL)
        }
    }
}
