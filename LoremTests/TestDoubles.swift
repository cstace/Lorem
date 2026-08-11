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
