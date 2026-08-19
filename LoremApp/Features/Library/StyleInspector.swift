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
                field(
                    "Name",
                    isEditable: style.isEditable,
                    text: $name,
                    value: style.name,
                    prompt: nil,
                    axis: .horizontal
                )

                field(
                    "Description",
                    isEditable: style.isEditable,
                    text: $description,
                    value: style.description,
                    prompt: "Optional",
                    axis: .vertical
                )

                // Live for built-in styles too: whether a style appears in the
                // menu bar is the user's choice even when its content is not.
                Toggle("Show in menu bar", isOn: enabledBinding)
                    .disabled(style.isEnabled && !model.canDisable(style))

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

    /// A labelled row where the content sits under the label, full width.
    ///
    /// Finder's Get Info lays out editable text this way: Name & Extension and
    /// Comments are full-width fields beneath their headings, while the
    /// read-only rows — Kind, Size, Where, Created — use the label-and-value
    /// column. So the column is for values to be read, and editable text gets
    /// the width (decision D023).
    ///
    /// Both the editable and read-only forms stack, even though only the
    /// read-only one wrapped badly. D017 requires the inspector to hold its
    /// geometry as the selection moves between built-in and custom styles, and
    /// laying the two out differently would make the window change shape.
    @ViewBuilder
    private func field(
        _ title: String,
        isEditable: Bool,
        text: Binding<String>,
        value: String,
        prompt: String?,
        axis: Axis
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)

            if isEditable {
                TextField(
                    title,
                    text: text,
                    prompt: prompt.map(Text.init),
                    axis: axis
                )
                .labelsHidden()
                // The grouped form draws no border of its own on macOS 26 and
                // no longer reveals one on rollover, so without this nothing
                // but the text colour says the field can be typed into (D026).
                .textFieldStyle(.roundedBorder)
                .lineLimit(axis == .vertical ? 1...6 : 1...1)
                .onSubmit(commit)
            } else {
                // Sized against a hidden field, so a read-only row is exactly as
                // tall as the editable one it alternates with. Confirmed on
                // screen: without it the inspector's first section was around
                // 12pt shorter for a built-in style and the section below it
                // slid up — the fault D017 exists to prevent (D023, D026).
                ZStack(alignment: .leading) {
                    TextField("", text: .constant(""))
                        .textFieldStyle(.roundedBorder)
                        .hidden()
                        .accessibilityHidden(true)

                    Text(value.isEmpty ? "—" : value)
                    // The concrete colour rather than the `.secondary` role:
                    // inside a grouped Form the role was being re-asserted by
                    // the row's own styling and the text rendered black, level
                    // with its label.
                        .foregroundStyle(Color(nsColor: .secondaryLabelColor))
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Combined when it is a label and a value, contained when it holds a
        // field: a read-only row should read as one element the way the Kind
        // and Sentences rows below it do, not as a group to navigate into.
        .accessibilityElement(children: isEditable ? .contain : .combine)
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
