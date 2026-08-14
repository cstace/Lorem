import SwiftUI

/// Lists every style, grouped by whether it appears in the menu bar.
struct LibrarySidebar: View {
    @Environment(AppModel.self) private var model
    @Binding var selection: UUID?

    var body: some View {
        List(selection: $selection) {
            Section("Enabled") {
                ForEach(model.styles.filter(\.isEnabled)) { style in
                    row(for: style)
                }
            }

            let disabled = model.styles.filter { !$0.isEnabled }
            if !disabled.isEmpty {
                Section("Disabled") {
                    ForEach(disabled) { style in
                        row(for: style)
                    }
                }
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

    private func row(for style: TextStyle) -> some View {
        HStack {
            Text(style.name)
            Spacer()
            if style.origin == .bundled {
                // Not colour alone: the label carries the meaning.
                Text("Built-in")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .tag(style.id)
        // Combined explicitly: without it the row is read as its separate
        // pieces and the "built-in, disabled" suffix can be dropped.
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel(for: style))
        .contextMenu {
            // The same actions as the Style menu, which is where the keyboard
            // reaches them. This is a shortcut, not the only route.
            Button("Duplicate") {
                model.librarySelection = model.duplicate(style).id
            }

            Button("Export…") {
                model.librarySelection = style.id
                model.requestExport()
            }

            Button(style.isEnabled ? "Disable" : "Enable") {
                model.setEnabled(!style.isEnabled, for: style)
            }
            .disabled(style.isEnabled && !model.canDisable(style))

            if style.isEditable {
                Divider()
                Button("Delete", role: .destructive) {
                    model.delete(style)
                }
            }
        }
    }

    private func accessibilityLabel(for style: TextStyle) -> String {
        var parts = [style.name]
        if style.origin == .bundled { parts.append("built-in") }
        if !style.isEnabled { parts.append("disabled") }
        return parts.joined(separator: ", ")
    }
}
