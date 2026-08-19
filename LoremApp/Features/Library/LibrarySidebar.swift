import SwiftUI

/// The library window's first column: categories, not items.
///
/// Items moved out to `StyleListView` (decision D022). Apple's own source-list
/// apps — Font Book, and the Fruta and recipe samples — put collections here
/// and the things themselves in the next column along.
struct LibrarySidebar: View {
    @Binding var selection: LibraryCategory

    var body: some View {
        List(LibraryCategory.allCases, selection: $selection) { category in
            Label(category.name, systemImage: category.symbolName)
                .tag(category)
        }
    }
}
