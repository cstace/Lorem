import SwiftUI

/// The library window's middle column: the styles in the chosen category.
///
/// Titled with the category, which is where Apple's source-list apps put it —
/// and where Lorem previously printed its own name, which no first-party app
/// does inside a window (decision D022).
struct StyleListView: View {
    @Environment(AppModel.self) private var model

    let category: LibraryCategory
    @Binding var selection: UUID?
    @Binding var searchText: String

    var body: some View {
        List(selection: $selection) {
            ForEach(styles) { style in
                row(for: style)
            }
        }
        .navigationTitle(category.name)
        .searchable(text: $searchText, prompt: "Search Styles")
        .overlay {
            if styles.isEmpty {
                emptyState
            }
        }
        .toolbar {
            ToolbarItem {
                Button {
                    selection = model.createStyle().id
                } label: {
                    Label("New Style", systemImage: "plus")
                }
                .help("Create a new style")
            }
        }
    }

    /// Alphabetical within the category. The sidebar used to carry the kind in
    /// its section headers; the category column carries it now.
    private var styles: [TextStyle] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        return model.styles
            .filter { category.contains($0) }
            .filter { style in
                guard !query.isEmpty else { return true }
                return style.name.localizedCaseInsensitiveContains(query)
                    || style.description.localizedCaseInsensitiveContains(query)
            }
    }

    @ViewBuilder
    private var emptyState: some View {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ContentUnavailableView {
                Label(category.emptyTitle, systemImage: "paragraphsign")
            } description: {
                Text(category.emptyMessage)
            } actions: {
                if category != .builtIn {
                    Button("New Style") {
                        selection = model.createStyle().id
                    }
                }
            }
        } else {
            ContentUnavailableView.search(text: searchText)
        }
    }

    private func row(for style: TextStyle) -> some View {
        HStack {
            Text(style.name)
            Spacer()
            // The exception is marked, not the rule: only a style kept out of
            // the menu bar needs a caption. Disabling never moves a row, as in
            // Font Book (decision D017).
            if !style.isEnabled {
                Text("Hidden")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .tag(style.id)
        // Combined explicitly: without it the row is read as its separate
        // pieces and the "hidden" suffix can be dropped.
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Self.accessibilityLabel(for: style))
        .contextMenu {
            // The same actions as the Style menu, which is where the keyboard
            // reaches them. This is a shortcut, not the only route.
            Button("Duplicate") {
                selection = model.duplicate(style).id
            }

            Button("Export…") {
                model.librarySelection = style.id
                model.requestExport()
            }

            Button(style.isEnabled ? "Hide from Menu Bar" : "Show in Menu Bar") {
                model.setEnabled(!style.isEnabled, for: style)
            }
            .disabled(style.isEnabled && !model.canDisable(style))

            if style.isEditable {
                Divider()
                Button("Delete", role: .destructive) {
                    model.pendingDeletion = style
                }
            }
        }
    }

    static func accessibilityLabel(for style: TextStyle) -> String {
        var parts = [style.name]
        parts.append(style.origin == .bundled ? "built-in" : "custom")
        if !style.isEnabled { parts.append("hidden from the menu bar") }
        return parts.joined(separator: ", ")
    }
}
