import SwiftUI

/// Shell for the library manager. Phase 5 replaces this with the real
/// `NavigationSplitView` for creating and editing styles.
struct LibraryView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationSplitView {
            List(model.styles, selection: .constant(model.selectedStyleID)) { style in
                Text(style.name)
                    .badge(style.origin == .bundled ? "Built-in" : nil)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            ContentUnavailableView(
                "Library Manager",
                systemImage: "text.book.closed",
                description: Text("Creating and editing styles arrives in a later phase.")
            )
        }
        .navigationTitle("Lorem")
    }
}
