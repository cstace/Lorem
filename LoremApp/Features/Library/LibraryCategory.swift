import Foundation

/// The categories in the library window's first column.
///
/// Kind, not state. Font Book sections by collection and lets a disabled font
/// stay where it is rather than moving it to a "disabled" list, and D017
/// records why: a row that changes category the moment its own toggle flips
/// jumps under the user's hand. Hidden styles keep their caption and their
/// place.
enum LibraryCategory: String, CaseIterable, Identifiable, Sendable {
    case all
    case builtIn
    case custom

    var id: String { rawValue }

    var name: String {
        switch self {
        case .all: "All Styles"
        case .builtIn: "Built-in"
        case .custom: "My Styles"
        }
    }

    /// Taken from Font Book's sidebar, which is the same structure: All Fonts
    /// uses a grid, My Fonts a person. The lock marks the styles that ship with
    /// the app, matching the padlock Font Book puts on system fonts.
    var symbolName: String {
        switch self {
        case .all: "square.grid.2x2"
        case .builtIn: "lock"
        case .custom: "person.crop.circle"
        }
    }

    func contains(_ style: TextStyle) -> Bool {
        switch self {
        case .all: true
        case .builtIn: style.origin == .bundled
        case .custom: style.origin == .user
        }
    }

    /// Shown when the category has nothing in it.
    var emptyTitle: String {
        switch self {
        case .all, .custom: "No Styles"
        case .builtIn: "No Built-in Styles"
        }
    }

    var emptyMessage: String {
        switch self {
        case .all: "Create a style to generate placeholder text from."
        case .builtIn: "The styles that ship with Lorem will appear here."
        case .custom: "Styles you create or import appear here. Duplicate a built-in style to start from one."
        }
    }
}
