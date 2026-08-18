import AppKit
import Foundation

@testable import Lorem

/// Records what would have gone to the clipboard. Note there is no read method
/// to stub: `ClipboardWriting` is write-only by design.
final class ClipboardSpy: ClipboardWriting, @unchecked Sendable {
    private(set) var written: [String] = []

    func write(_ text: String) {
        written.append(text)
    }
}

/// Stands in for the controller as the menu items' target. The menu only stores
/// the target and selector, so nothing needs to be implemented here.
final class MenuActionTarget: NSObject {}

/// Runs `body` with the system pasteboard restored afterwards.
///
/// TEST ONLY. The app never reads `NSPasteboard`, and `ClipboardWriting` offers
/// no way to; this exists solely so tests can prove text truly reached the
/// system clipboard. Restoration is best-effort — a crash mid-test would leave
/// the test's own text on the real clipboard.
@MainActor
func withPasteboardRestored<T>(_ body: () throws -> T) rethrows -> T {
    let pasteboard = NSPasteboard.general
    let original = pasteboard.string(forType: .string)

    defer {
        pasteboard.clearContents()
        if let original {
            pasteboard.setString(original, forType: .string)
        }
    }

    return try body()
}

/// Records confirmation sounds instead of making a noise during tests.
@MainActor
final class SoundSpy: SoundPlaying {
    private(set) var playCount = 0

    func playCopyConfirmation() {
        playCount += 1
    }
}
