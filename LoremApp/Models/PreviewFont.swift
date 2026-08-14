import SwiftUI

/// How sentences are displayed while reading a style in the library manager.
///
/// Display only. Generated text goes to the clipboard as plain text and carries
/// no font, so this changes nothing about what Lorem produces.
enum PreviewTypeface: String, CaseIterable, Sendable {
    case system
    case monospaced
    case serif

    var displayName: String {
        switch self {
        case .system: "System"
        case .monospaced: "Monospaced"
        case .serif: "Serif"
        }
    }

    var design: Font.Design {
        switch self {
        case .system: .default
        case .monospaced: .monospaced
        case .serif: .serif
        }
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

extension Font {
    static func preview(_ typeface: PreviewTypeface, _ size: PreviewTextSize) -> Font {
        .system(size: size.pointSize, design: typeface.design)
    }
}
