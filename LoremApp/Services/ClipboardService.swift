import AppKit

protocol ClipboardWriting: Sendable {
    func write(_ text: String)
}

/// Writes generated text to the system clipboard.
///
/// This type is deliberately write-only. Lorem never inspects clipboard
/// contents, so no read method exists here or anywhere else in the app.
struct ClipboardService: ClipboardWriting {
    func write(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
