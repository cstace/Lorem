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
        // The colourway themes the whole reading surface, the way Safari Reader
        // does. Painting it on a block inside the pane left two nested
        // background systems and a slab floating in the window.
        .background(model.previewTheme.background)
        .onAppear(perform: load)
        .onChange(of: style.id) { load() }
        .onChange(of: sentenceText) { scheduleCommit() }
        .onDisappear {
            pendingCommit?.cancel()
            commit()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(style.name)
                // DESIGN_SYSTEM.md rules out an oversized title treatment.
                .font(.title3)
                .foregroundStyle(model.previewTheme.foreground ?? .primary)
                .accessibilityAddTraits(.isHeader)

            if !style.description.isEmpty {
                Text(style.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: measure, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var content: some View {
        if style.isEditable {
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
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(style.sentences.enumerated()), id: \.offset) { _, sentence in
                        Text(sentence)
                            .font(model.previewFont)
                            .foregroundStyle(model.previewTheme.foreground ?? .primary)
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

            Divider()

            Text("Built-in styles can't be edited. Duplicate this one to make your own version.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
        }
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
        updated.sentences = sentences
        model.update(updated)
    }
}
