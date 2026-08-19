import SwiftUI

/// A style's metadata, in the inspector.
///
/// This is where a grouped `Form` belongs. It is the idiom of System Settings
/// and of inspectors, and putting it in the detail pane made the window read as
/// a settings sheet rather than a document (D017).
struct StyleInspector: View {
    @Environment(AppModel.self) private var model
    let style: TextStyle

    @State private var name: String = ""
    @State private var description: String = ""
    @State private var pendingCommit: Task<Void, Never>?

    var body: some View {
        Form {
            Section {
                if style.isEditable {
                    TextField("Name", text: $name)
                        .onSubmit(commit)
                } else {
                    // A fixed value, not a control that happens to be
                    // unavailable — so it reads as a value and stays selectable.
                    LabeledContent("Name", value: style.name)
                }

                description(for: style)

                // Live for built-in styles too: whether a style appears in the
                // menu bar is the user's choice even when its content is not.
                Toggle("Show in menu bar", isOn: enabledBinding)
                    .disabled(style.isEnabled && !model.canDisable(style))
                    .accessibilityHint(
                        style.isEnabled && !model.canDisable(style)
                            ? "At least one style must stay enabled."
                            : ""
                    )
            } footer: {
                if style.isEnabled && !model.canDisable(style) {
                    Text("At least one style must stay enabled.")
                }
            }

            Section {
                LabeledContent("Kind", value: style.origin == .bundled ? "Built-in" : "Custom")
                LabeledContent("Sentences", value: "\(style.sentences.count)")
            }
        }
        .formStyle(.grouped)
        .onAppear(perform: load)
        .onChange(of: style.id) { load() }
        .onChange(of: name) { scheduleCommit() }
        .onChange(of: description) { scheduleCommit() }
        .onDisappear {
            pendingCommit?.cancel()
            commit()
        }
    }

    /// Description sits under its label rather than beside it, in both the
    /// editable and read-only forms.
    ///
    /// A form's right-hand column is for short, scannable values — Kind,
    /// Sentences — where a clean right edge is the point. Prose wrapped into
    /// that column leaves a ragged *left* edge, and reading starts from the
    /// left, so every line begins somewhere different. Apple keeps long text
    /// full width and left-aligned: Get Info's comments, System Settings'
    /// explanatory rows (decision D023).
    ///
    /// Stacked in both forms deliberately. D017 requires the inspector to hold
    /// its geometry as the selection moves between built-in and custom styles,
    /// so laying the two out differently would make the window change shape.
    @ViewBuilder
    private func description(for style: TextStyle) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Description")

            if style.isEditable {
                // Vertical axis so a longer description grows downward instead
                // of scrolling sideways inside a single line.
                TextField("Description", text: $description, prompt: Text("Optional"), axis: .vertical)
                    .labelsHidden()
                    .lineLimit(1...6)
                    .onSubmit(commit)
                    // Matched to the read-only form so the inspector does not
                    // change character as the selection moves between a
                    // built-in style and a custom one (D017, D026).
                    .foregroundStyle(Color(nsColor: .secondaryLabelColor))
            } else {
                Text(style.description.isEmpty ? "—" : style.description)
                    // The concrete colour rather than the `.secondary` role:
                    // inside a grouped Form the role was being re-asserted by
                    // the row's own styling and the text rendered black, level
                    // with its label. This is the same colour the form gives
                    // the values in the right-hand column.
                    .foregroundStyle(Color(nsColor: .secondaryLabelColor))
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { style.isEnabled },
            set: { model.setEnabled($0, for: style) }
        )
    }

    private func load() {
        name = style.name
        description = style.description
    }

    /// Waits for a pause in typing, so a rename is one save rather than one per
    /// character.
    private func scheduleCommit() {
        guard style.isEditable else { return }

        pendingCommit?.cancel()
        pendingCommit = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            commit()
        }
    }

    private func commit() {
        guard style.isEditable else { return }

        var updated = style
        updated.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.description = description

        // A style with an empty name would be unreachable in the sidebar, so
        // the previous name stands until the field holds something again.
        if updated.name.isEmpty {
            updated.name = style.name
        }

        model.update(updated)
    }
}
