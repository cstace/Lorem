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

enum PreviewTextSize: String, CaseIterable, Sendable {
    case small
    case medium
    case large

    var displayName: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        }
    }

    /// Fixed point sizes, chosen to bracket the system body size rather than
    /// to be typographically precise: the useful question here is legibility.
    var pointSize: CGFloat {
        switch self {
        case .small: 11
        case .medium: 13
        case .large: 16
        }
    }
}
