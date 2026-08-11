import SwiftUI

/// The library manager: a standard two-column window for managing the styles
/// the menu bar offers. Generation stays in the menu bar (decision D004).
struct LibraryView: View {
    @Environment(AppModel.self) private var model
    @State private var selection: UUID?

    var body: some View {
        NavigationSplitView {
            LibrarySidebar(selection: $selection)
                .navigationSplitViewColumnWidth(min: 200, ideal: 240, max: 320)
        } detail: {
            if let style = model.styles.first(where: { $0.id == selection }) {
                StyleDetailView(style: style)
                    .id(style.id)
            } else {
                ContentUnavailableView(
                    "No Style Selected",
                    systemImage: "text.alignleft",
                    description: Text("Choose a style from the sidebar to view or edit it.")
                )
            }
        }
        .navigationTitle("Lorem")
        .onAppear {
            if selection == nil {
                selection = model.selectedStyleID ?? model.styles.first?.id
            }
        }
    }
}
