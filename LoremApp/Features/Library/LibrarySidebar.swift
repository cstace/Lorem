import SwiftUI

/// Lists every style, grouped by kind.
///
/// Grouped by kind rather than by enabled state: sectioning by state makes a row
/// jump between sections the moment the toggle flips, which is disorienting
/// under the user's own hand. Font Book and Notes both section by kind.
struct LibrarySidebar: View {
    @Environment(AppModel.self) private var model
    @Binding var selection: UUID?
    @Binding var searchText: String

    var body: some View {
        List(selection: $selection) {
            if !builtIn.isEmpty {
                Section("Built-in") {
                    ForEach(builtIn) { style in
                        row(for: style)
                    }
                }
            }

            if !custom.isEmpty {
                Section("My Styles") {
                    ForEach(custom) { style in
                        row(for: style)
                    }
                }
            }
        }
        .searchable(text: $searchText, placement: .sidebar, prompt: "Search Styles")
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

    private var matching: [TextStyle] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return model.styles }

        return model.styles.filter { style in
            style.name.localizedCaseInsensitiveContains(query)
                || style.description.localizedCaseInsensitiveContains(query)
        }
    }

    private var builtIn: [TextStyle] {
        matching.filter { $0.origin == .bundled }
    }

    private var custom: [TextStyle] {
        matching.filter { $0.origin == .user }
    }

    private func row(for style: TextStyle) -> some View {
        HStack {
            Text(style.name)
            Spacer()
            // The exception is marked, not the rule: with the sections carrying
            // kind, only a style kept out of the menu bar needs a caption.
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
        .accessibilityLabel(accessibilityLabel(for: style))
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

    private func accessibilityLabel(for style: TextStyle) -> String {
        var parts = [style.name]
        parts.append(style.origin == .bundled ? "built-in" : "custom")
        if !style.isEnabled { parts.append("hidden from the menu bar") }
        return parts.joined(separator: ", ")
    }
}
