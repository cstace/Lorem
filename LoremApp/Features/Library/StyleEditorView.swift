import SwiftUI

/// Edits a custom style.
///
/// Sentences are edited as one per line. That keeps the editor a plain text
/// field rather than a document editor with formatting controls, which the
/// specification explicitly warns against.
struct StyleEditorView: View {
    @Environment(AppModel.self) private var model
    let style: TextStyle

    @State private var name: String = ""
    @State private var description: String = ""
    @State private var sentenceText: String = ""

    /// The debounced save, cancelled and rescheduled as the user types.
    @State private var pendingCommit: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .onSubmit(commit)

                    TextField("Description", text: $description, prompt: Text("Optional"))
                        .onSubmit(commit)

                    Toggle("Show in menu bar", isOn: enabledBinding)
                        .disabled(style.isEnabled && !model.canDisable(style))
                        .help(
                            style.isEnabled && !model.canDisable(style)
                                ? "At least one style must stay enabled."
                                : "Controls whether this style appears in the menu bar."
                        )
                }
            }
            .formStyle(.grouped)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("Sentences")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                Text("One sentence per line. Blank lines are ignored.")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                TextEditor(text: $sentenceText)
                    .font(.body)
                    .frame(minHeight: 160)
                    .accessibilityLabel("Sentences, one per line")
                    .accessibilityHint("Each line becomes one sentence this style can generate.")

                Text(sentences.count == 1 ? "1 sentence" : "\(sentences.count) sentences")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("This style has \(sentences.count == 1 ? "1 sentence" : "\(sentences.count) sentences")")
            }
            .padding()
        }
        .onAppear(perform: load)
        .onChange(of: name) { scheduleCommit() }
        .onChange(of: description) { scheduleCommit() }
        .onChange(of: sentenceText) { scheduleCommit() }
        .onDisappear {
            // Leaving the editor must not lose the last few characters.
            pendingCommit?.cancel()
            commit()
        }
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { style.isEnabled },
            set: { model.setEnabled($0, for: style) }
        )
    }

    /// Non-empty lines, trimmed. Nothing the user typed is discarded silently:
    /// the text they see is the source, and this is only how it is stored.
    private var sentences: [String] {
        sentenceText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private func load() {
        name = style.name
        description = style.description
        sentenceText = style.sentences.joined(separator: "\n")
    }

    /// Waits for a pause in typing before saving.
    ///
    /// Committing on every keystroke wrote a file per character, and trimming
    /// the name on each change fought the user the moment they typed a space.
    private func scheduleCommit() {
        pendingCommit?.cancel()
        pendingCommit = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            commit()
        }
    }

    private func commit() {
        var updated = style
        updated.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.description = description
        updated.sentences = sentences

        // A style with an empty name would be unreachable in the sidebar, so the
        // previous name stands until the field holds something again.
        if updated.name.isEmpty {
            updated.name = style.name
        }

        model.update(updated)
    }
}
