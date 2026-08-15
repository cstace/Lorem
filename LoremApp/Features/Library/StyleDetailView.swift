import SwiftUI

/// Shows a style.
///
/// One layout for both kinds. A built-in style shows the same fields as a custom
/// one, disabled, rather than a different arrangement — otherwise the window
/// changes shape as the selection moves down the sidebar, which Font Book and
/// System Settings never do.
struct StyleDetailView: View {
    @Environment(AppModel.self) private var model
    let style: TextStyle

    @State private var name: String = ""
    @State private var description: String = ""
    @State private var sentenceText: String = ""

    /// The debounced save, cancelled and rescheduled as the user types.
    @State private var pendingCommit: Task<Void, Never>?

    var body: some View {
        Form {
            Section {
                if style.isEditable {
                    TextField("Name", text: $name)
                        .onSubmit(commit)

                    TextField("Description", text: $description, prompt: Text("Optional"))
                        .onSubmit(commit)
                } else {
                    // A permanently fixed value, not a control that happens to
                    // be unavailable — so it reads as a value and stays
                    // selectable, with the same row geometry either way.
                    LabeledContent("Name", value: style.name)
                    LabeledContent("Description", value: style.description.isEmpty ? "None" : style.description)
                }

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
                if style.isEditable {
                    // Composing keeps the system font: the preview typeface is
                    // for reading libraries, not for writing them (D015).
                    TextEditor(text: $sentenceText)
                        .frame(minHeight: 200)
                        .scrollContentBackground(.hidden)
                        .accessibilityLabel("Sentences, one per line")
                        .accessibilityHint("Each line becomes one sentence this style can generate.")
                } else {
                    // Text rows rather than a disabled editor: a disabled view
                    // cannot become first responder, so its inner scroller is
                    // unreachable from the keyboard.
                    //
                    // One themed block rather than themed rows: .listRowBackground
                    // is a List modifier and a Form ignores it, so the colourway
                    // has to be drawn behind the content itself.
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(style.sentences.enumerated()), id: \.offset) { index, sentence in
                            Text(sentence)
                                .font(model.previewFont)
                                .foregroundStyle(model.previewTheme.foreground ?? .primary)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .accessibilityLabel("Sentence \(index + 1) of \(style.sentences.count). \(sentence)")
                        }
                    }
                    .padding(model.previewTheme.background == nil ? 0 : 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(model.previewTheme.background)
                }
            } header: {
                Text("Sentences")
            } footer: {
                if style.isEditable {
                    Text("One sentence per line. \(sentenceCountLabel).")
                } else {
                    Text("Built-in styles can't be edited. Duplicate this one to make your own version. \(sentenceCountLabel).")
                }
            }
        }
        .formStyle(.grouped)
        // Note: the disabling is per control, not on the Form. Disabling the
        // Form would take the enable toggle with it, and whether a style
        // appears in the menu bar is the user's choice even when its content
        // is not.
        .toolbar {
            ToolbarItem {
                Button("Duplicate") {
                    model.librarySelection = model.duplicate(style).id
                }
                .help("Create an editable copy of this style")
            }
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

    private var sentenceCountLabel: String {
        sentences.count == 1 ? "1 sentence" : "\(sentences.count) sentences"
    }

    /// The enable toggle stays live for built-in styles: whether a style appears
    /// in the menu bar is the user's choice, even when its content is not.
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
        updated.sentences = sentences

        // A style with an empty name would be unreachable in the sidebar, so the
        // previous name stands until the field holds something again.
        if updated.name.isEmpty {
            updated.name = style.name
        }

        model.update(updated)
    }
}
