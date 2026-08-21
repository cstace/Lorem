import SwiftUI

/// A style's sentences, as the window's content.
///
/// A content pane rather than a form: metadata lives in the inspector, so this
/// surface has one job. Font Book solves the same problem the same way — the
/// specimen fills the pane, rendering options sit in the toolbar, and the item's
/// details are behind the inspector.
///
/// The geometry is identical for built-in and custom styles; only editability
/// differs, so the window does not change shape as the selection moves.
struct StyleDetailView: View {
    @Environment(AppModel.self) private var model
    let style: TextStyle

    @State private var sentenceText: String = ""

    /// Custom styles are read like any other until you ask to edit them.
    @State private var isEditing = false

    /// The debounced save, cancelled and rescheduled as the user types.
    @State private var pendingCommit: Task<Void, Never>?

    /// A readable measure. Prose set the full width of a wide window is hard to
    /// track from one line to the next.
    private let measure: CGFloat = 680

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            content
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear(perform: load)
        // No commit here: by the time this fires `style` is already the new
        // selection, so committing would write the previous style's text into
        // it. The pane is rebuilt per style anyway, and `onDisappear` saves the
        // one being left.
        .onChange(of: style.id) {
            isEditing = false
            load()
        }
        .onChange(of: sentenceText) { scheduleCommit() }
        .onDisappear {
            pendingCommit?.cancel()
            commit()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(style.name)
                // Headline, not Title 3. On macOS Title 3 is 15pt Regular
                // against a 13pt body, so it was separated from ordinary text
                // by two points and no weight at all — and the specimen below
                // is set at 11, 13 or 16pt by the preview control (D015), so
                // at the large size it was bigger than the heading above it.
                //
                // Headline is 13pt Bold, and it is the one style the
                // Guidelines assign a role to: it "assigns a font size and
                // weight that help distinguish a heading from surrounding
                // content". Weight survives the reader rescaling the specimen;
                // no fixed size can (decision D027).
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                // Lets the VoiceOver rotor's Headings list filter by level.
                .accessibilityHeading(.h1)

            // Reserved rather than conditional. A new custom style has no
            // description, so dropping the line moved the divider, the
            // specimen and everything below it — the same fault the footer
            // goes to trouble to prevent, in the same file (D017).
            Group {
                Text(style.description.isEmpty ? " " : style.description)
                    // Callout, not Subheadline: on macOS Subheadline is 11pt,
                    // one point above the documented minimum, and it left the
                    // pane's only explanatory line smaller than the
                    // sentence-count footer beneath it.
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .opacity(style.description.isEmpty ? 0 : 1)
            .accessibilityHidden(style.description.isEmpty)
        }
        .frame(maxWidth: measure, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var content: some View {
        if isEditing {
            // Composing keeps the system font: the preview typeface is for
            // reading libraries, not for writing them (D015).
            TextEditor(text: $sentenceText)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: measure, alignment: .leading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .accessibilityLabel("Sentences, one per line")
                .accessibilityHint("Each line becomes one sentence this style can generate.")
        } else {
            specimen
        }

        Divider()
        footer
    }

    /// How a style reads, whoever wrote it.
    ///
    /// Custom styles used to sit in an open `TextEditor` permanently, so they
    /// could never be read the way a built-in one could: no preview typeface,
    /// no spacing between sentences, and the toolbar's font control silently
    /// did nothing for them. D017 promises the two are identical but for
    /// editability, and that promise only holds if editing is a mode rather
    /// than a different pane (decision D025).
    private var specimen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(style.sentences.enumerated()), id: \.offset) { _, sentence in
                    Text(sentence)
                        .font(model.previewFont)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            // One element holding plain children: VoiceOver reads the
            // sentences rather than "Sentence 3 of 14" fourteen times over.
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Sentences in \(style.name)")
            .frame(maxWidth: measure, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
    }

    /// The same row whoever wrote the style: a count, and an Edit button only
    /// where there is something to edit.
    ///
    /// A built-in style used to explain itself here — "Built-in styles can't be
    /// edited. Duplicate this one to make your own version." That is gone
    /// (decision D025). Apple states restrictions like it in its user guides,
    /// not on screen: Font Book's guide says system fonts can't be removed,
    /// Preview's says a locked document can only be changed by duplicating it,
    /// and neither app prints the sentence in the window. macOS also offers the
    /// duplicate remedy on the edit attempt rather than in advance, which is
    /// what `NSDocument.checkAutosavingSafety()` produces its Duplicate, Cancel
    /// and Unlock options for.
    private var footer: some View {
        HStack {
            Text(isEditing ? "One sentence per line." : Self.count(of: style.sentences.count))
            Spacer()

            if !style.isEditable {
                // One mark, where the Edit button would be, rather than a lock
                // on every row of the list — fourteen of them read as noise
                // (decision D029). The word carries the meaning and the symbol
                // makes it recognisable, so it is not a glyph to decode.
                Label("Read-only", systemImage: "lock.fill")
                    .labelStyle(.titleAndIcon)
                    .accessibilityLabel("Read-only. Built-in styles can't be edited.")
            }

            if style.isEditable {
                Button(isEditing ? "Done" : "Edit Sentences") {
                    if isEditing { commit() } else { load() }
                    isEditing.toggle()
                }
                .keyboardShortcut(isEditing ? .defaultAction : .none)
            } else {
                // Holds the space the button would occupy, so the pane does not
                // change height as the selection moves between a built-in style
                // and a custom one (D017). A hidden copy of the real button
                // rather than a fixed height: it stays correct if the title,
                // the font or the control size changes.
                Button("Edit Sentences") {}
                    .hidden()
                    .accessibilityHidden(true)
            }
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private static func count(of sentences: Int) -> String {
        sentences == 1 ? "1 sentence." : "\(sentences) sentences."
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
        sentenceText = style.sentences.joined(separator: "\n")
    }

    /// Waits for a pause in typing before saving, rather than a file per
    /// character.
    private func scheduleCommit() {
        guard style.isEditable, isEditing else { return }

        pendingCommit?.cancel()
        pendingCommit = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            commit()
        }
    }

    /// Only writes when there was an edit to write. Committing unconditionally
    /// rewrote the file every time a style was merely looked at.
    private func commit() {
        guard style.isEditable, isEditing else { return }

        var updated = style
        updated.sentences = sentences
        model.update(updated)
    }
}
