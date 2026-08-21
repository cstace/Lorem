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

    /// The style being renamed in place, if any.
    /// The row the pointer is over, for the lock that only shows on hover.
    @State private var hoveredID: UUID?
    @State private var renamingID: UUID?
    @State private var renameText = ""
    @FocusState private var renameFieldFocused: Bool

    var body: some View {
        List(selection: $selection) {
            ForEach(styles) { style in
                row(for: style)
            }
        }
        .navigationTitle(category.name)
        // Return renames the selection, as it does in Finder. The context
        // menu's Rename is the discoverable route; this is the keyboard one,
        // and Docs/ACCEPTANCE_CRITERIA.md requires every action to have one.
        .onKeyPress(.return) {
            guard
                let id = selection,
                let style = model.styles.first(where: { $0.id == id }),
                style.isEditable
            else {
                return .ignored
            }
            beginRename(style)
            return .handled
        }
        .searchable(text: $searchText, prompt: "Search")
        .overlay {
            if styles.isEmpty {
                emptyState
            }
        }
        .toolbar {
            ToolbarItem {
                // A menu rather than a bare button, as Font Book's + is: adding
                // a style from a file is the other half of adding one, and
                // File > Import is not where somebody looks while staring at
                // this window (decision D024).
                Menu {
                    Button("New Style") {
                        selection = model.createStyle().id
                    }

                    Button("Import…") {
                        model.importRequested = true
                    }
                } label: {
                    Label("Add Style", systemImage: "plus")
                }
                .help("Create a new style, or import one from a file")
            }
        }
    }

    /// Alphabetical within the category.
    ///
    /// Sorted here rather than relying on the model's own order, which puts
    /// built-in styles first and appends new ones at the end — so a style
    /// created or imported while All Styles was showing landed at the bottom
    /// rather than under its own initial. The category column carries kind
    /// now, so there is nothing left for a kind-first order to express.
    ///
    /// `localizedStandardCompare` is the Finder comparison: case-insensitive,
    /// and it orders "Style 2" before "Style 10" rather than after it.
    private var styles: [TextStyle] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        return model.styles
            .filter { category.contains($0) }
            .filter { style in
                guard !query.isEmpty else { return true }
                return style.name.localizedCaseInsensitiveContains(query)
                    || style.description.localizedCaseInsensitiveContains(query)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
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

    @ViewBuilder
    private func row(for style: TextStyle) -> some View {
        if renamingID == style.id {
            // Renaming happens in the row rather than only in the inspector,
            // where the field read as a value and gave no sign it could be
            // typed into (decision D024).
            TextField("Name", text: $renameText)
                .textFieldStyle(.roundedBorder)
                .focused($renameFieldFocused)
                .onSubmit { commitRename(of: style) }
                .onExitCommand { renamingID = nil }
                .onAppear { renameFieldFocused = true }
                // Clicking away commits rather than discarding: the typing was
                // deliberate, and losing it to a stray click is not recoverable.
                .onChange(of: renameFieldFocused) { _, focused in
                    if !focused, renamingID == style.id { commitRename(of: style) }
                }
                .tag(style.id)
        } else {
            HStack(spacing: 6) {
                Text(style.name)
                Spacer()

                // The exception is marked, not the rule: only a style kept out
                // of the menu bar needs a caption. Disabling never moves a row,
                // as in Font Book (decision D017).
                if !style.isEnabled {
                    Text("Hidden")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // A lock on the styles that ship with the app, as Font Book
                // badges system fonts (decision D029). It marks read-only
                // state rather than who wrote the style, which is how Apple
                // uses it. The row's accessibility label already says
                // "built-in", so this is decorative to VoiceOver.
                //
                // Shown on hover, as Font Book's is. Faded rather than removed,
                // so the row does not reflow as the pointer crosses it.
                if style.origin == .bundled {
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                        .opacity(hoveredID == style.id ? 1 : 0)
                }
            }
            .contentShape(.rect)
            .onHover { isInside in
                if isInside {
                    hoveredID = style.id
                } else if hoveredID == style.id {
                    hoveredID = nil
                }
            }
            .tag(style.id)
            // Combined explicitly: without it the row is read as its separate
            // pieces and the "hidden" suffix can be dropped.
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Self.accessibilityLabel(for: style))
            .renameAction { beginRename(style) }
            .contextMenu {
                // The same actions as the Style menu, which is where the
                // keyboard reaches them. This is a shortcut, not the only route.
                if style.isEditable {
                    RenameButton()
                }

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
    }

    private func beginRename(_ style: TextStyle) {
        guard style.isEditable else { return }
        selection = style.id
        renameText = style.name
        renamingID = style.id
    }

    /// Applies the typed name, or keeps the old one if it was cleared.
    ///
    /// A style with no name would be an unreachable blank row, so an empty
    /// field is treated as a cancel rather than as a rename to nothing.
    private func commitRename(of style: TextStyle) {
        defer { renamingID = nil }

        let trimmed = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != style.name else { return }

        var updated = style
        updated.name = trimmed
        model.update(updated)
    }

    static func accessibilityLabel(for style: TextStyle) -> String {
        var parts = [style.name]
        parts.append(style.origin == .bundled ? "built-in" : "custom")
        if !style.isEnabled { parts.append("hidden from the menu bar") }
        return parts.joined(separator: ", ")
    }
}
