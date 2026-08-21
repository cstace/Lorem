import SwiftUI

/// A style's metadata, in the inspector.
///
/// Laid out as Font Book's is (decision D031): the name and kind at the top,
/// then sections that disclose. Font Book's inspector is entirely read-only,
/// and this one is nearly so — renaming moved to the list in D024, which left
/// the Name field here with nothing to do that the row does not do better.
struct StyleInspector: View {
    @Environment(AppModel.self) private var model
    let style: TextStyle

    @State private var description: String = ""
    @State private var pendingCommit: Task<Void, Never>?

    /// Description open, Details shut. The description is the one thing here
    /// somebody might want to change; the count and kind are for looking up.
    @State private var showsDescription = true
    @State private var showsDetails = false

    var body: some View {
        Form {
            Section {
                header
            }

            Section {
                // The one live control, and the reason to open this panel at
                // all, so it is never behind a disclosure.
                Toggle("Show in menu bar", isOn: enabledBinding)
                    .disabled(style.isEnabled && !model.canDisable(style))
            } footer: {
                if style.isEnabled && !model.canDisable(style) {
                    Text("At least one style must stay enabled.")
                }
            }

            Section {
                DisclosureGroup("Description", isExpanded: $showsDescription) {
                    descriptionContent
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            Section {
                DisclosureGroup("Details", isExpanded: $showsDetails) {
                    LabeledContent("Kind", value: style.origin == .bundled ? "Built-in" : "Custom")
                    LabeledContent("Sentences", value: "\(style.sentences.count)")
                }
            }
        }
        .formStyle(.grouped)
        .onAppear(perform: load)
        .onChange(of: style.id) { load() }
        .onChange(of: description) { scheduleCommit() }
        .onDisappear {
            pendingCommit?.cancel()
            commit()
        }
    }

    /// Name and kind, as Font Book heads its inspector with the family name and
    /// its style count. Not a field: the row in the list renames (D024).
    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(style.name)
                .font(.headline)
                .textSelection(.enabled)
                .accessibilityAddTraits(.isHeader)

            Text(style.origin == .bundled ? "Built-in" : "Custom")
                .font(.subheadline)
                .foregroundStyle(Color(nsColor: .secondaryLabelColor))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var descriptionContent: some View {
        if style.isEditable {
            // The grouped form draws no border of its own on macOS 26 and no
            // longer reveals one on rollover, so without this nothing but the
            // text colour says the field can be typed into (D026).
            TextField("Description", text: $description, prompt: Text("Optional"), axis: .vertical)
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...6)
                .onSubmit(commit)
        } else {
            Text(style.description.isEmpty ? "—" : style.description)
                .foregroundStyle(Color(nsColor: .secondaryLabelColor))
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { style.isEnabled },
            set: { model.setEnabled($0, for: style) }
        )
    }

    private func load() {
        description = style.description
    }

    /// Waits for a pause in typing, so an edit is one save rather than one per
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
        guard style.isEditable, description != style.description else { return }

        var updated = style
        updated.description = description
        model.update(updated)
    }
}
