import AppKit
import SwiftUI

/// How sentences are displayed while reading a style in the library manager.
///
/// The typefaces and colourways follow Safari Reader's curation, which is a
/// considered set that ships with the system — so nothing is bundled, and the
/// choices are ones people have already met elsewhere on the Mac.
///
/// Display only. Generated text goes to the clipboard as plain text and carries
/// no font or colour, so this changes nothing about what Lorem produces.
enum PreviewTypeface: String, CaseIterable, Sendable {
    case system
    case newYork
    case athelas
    case charter
    case georgia
    case iowanOldStyle
    case palatino
    case seravek
    case timesNewRoman

    var displayName: String {
        switch self {
        case .system: "San Francisco"
        case .newYork: "New York"
        case .athelas: "Athelas"
        case .charter: "Charter"
        case .georgia: "Georgia"
        case .iowanOldStyle: "Iowan Old Style"
        case .palatino: "Palatino"
        case .seravek: "Seravek"
        case .timesNewRoman: "Times New Roman"
        }
    }

    /// The installed family this needs, or nil when it comes from the system
    /// font itself and is therefore always present.
    var familyName: String? {
        switch self {
        case .system, .newYork: nil
        case .athelas: "Athelas"
        case .charter: "Charter"
        case .georgia: "Georgia"
        case .iowanOldStyle: "Iowan Old Style"
        case .palatino: "Palatino"
        case .seravek: "Seravek"
        case .timesNewRoman: "Times New Roman"
        }
    }

    /// Not every Mac has every face — several of Safari's are optional installs
    /// — so the menu offers only what this machine can actually render.
    var isAvailable: Bool {
        guard let familyName else { return true }
        return NSFontManager.shared.availableFontFamilies.contains(familyName)
    }

    static var available: [PreviewTypeface] {
        allCases.filter(\.isAvailable)
    }

    func font(size: CGFloat) -> Font {
        switch self {
        case .system:
            .system(size: size)
        case .newYork:
            // Reached through the system font's serif design rather than by
            // name, so it is present whether or not the family is installed.
            .system(size: size, design: .serif)
        default:
            familyName.map { Font.custom($0, size: size) } ?? .system(size: size)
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

/// Safari Reader's four colourways, plus following the system appearance.
enum PreviewTheme: String, CaseIterable, Sendable {
    case automatic
    case white
    case sepia
    case gray
    case night

    var displayName: String {
        switch self {
        case .automatic: "Automatic"
        case .white: "White"
        case .sepia: "Sepia"
        case .gray: "Gray"
        case .night: "Night"
        }
    }

    /// Nil for `automatic`, which leaves the system's own colours alone so the
    /// window stays native in both appearances.
    var background: Color? {
        switch self {
        case .automatic: nil
        case .white: Color(red: 1.00, green: 1.00, blue: 1.00)
        case .sepia: Color(red: 0.98, green: 0.94, blue: 0.86)
        case .gray: Color(red: 0.24, green: 0.24, blue: 0.25)
        case .night: Color(red: 0.11, green: 0.11, blue: 0.12)
        }
    }

    var foreground: Color? {
        switch self {
        case .automatic: nil
        case .white: Color(red: 0.13, green: 0.13, blue: 0.13)
        case .sepia: Color(red: 0.24, green: 0.19, blue: 0.13)
        case .gray: Color(red: 0.87, green: 0.87, blue: 0.88)
        case .night: Color(red: 0.78, green: 0.78, blue: 0.80)
        }
    }
}
