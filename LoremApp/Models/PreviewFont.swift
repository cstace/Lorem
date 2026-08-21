import SwiftUI

/// How sentences are displayed while reading a style in the library manager.
///
/// Three faces, all reached through the system font's own designs — SF Pro,
/// New York and SF Mono. Nothing is bundled, nothing is an optional install, so
/// every option renders on every Mac.
///
/// Display only. Generated text goes to the clipboard as plain text and carries
/// no font, so this changes nothing about what Lorem produces.
enum PreviewTypeface: String, CaseIterable, Sendable {
    case sans
    case serif
    case monospaced

    var displayName: String {
        switch self {
        case .sans: "Sans Serif"
        case .serif: "Serif"
        case .monospaced: "Monospaced"
        }
    }

    var design: Font.Design {
        switch self {
        case .sans: .default
        case .serif: .serif
        case .monospaced: .monospaced
        }
    }

    func font(size: CGFloat) -> Font {
        .system(size: size, design: design)
    }
}

/// The size sentences are displayed at while reading a style.
///
/// A continuous value rather than three presets, driven by a slider in the
/// toolbar — the arrangement Font Book uses, where the typeface is chosen from
/// a control and the size is dragged (decision D030).
///
/// Display only, like the typeface. Generated text reaches the clipboard as
/// plain text and carries neither.
enum PreviewTextSize {
    /// Bracketing the system body size generously in both directions: small
    /// enough to fit a long style on screen, large enough to read a specimen
    /// across the room. Not a typographic scale — the useful question here is
    /// legibility, and the reader is holding the control.
    static let range: ClosedRange<CGFloat> = 9...36

    /// The system body size, which is where the old Medium preset sat.
    static let `default`: CGFloat = 13

    /// Keeps a stored or typed value inside the range, so a preference file
    /// edited by hand cannot produce an unreadable window.
    static func clamped(_ size: CGFloat) -> CGFloat {
        (min(max(size, range.lowerBound), range.upperBound)).rounded()
    }
}
