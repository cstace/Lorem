import SwiftUI

/// Shows a style. Bundled styles are read-only and offer a Duplicate action;
/// custom styles are edited in place.
struct StyleDetailView: View {
    @Environment(AppModel.self) private var model
    let style: TextStyle

    var body: some View {
        Group {
            if style.isEditable {
                StyleEditorView(style: style)
            } else {
                bundledStyle
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var sentenceCountLabel: String {
        style.sentences.count == 1 ? "1 sentence" : "\(style.sentences.count) sentences"
    }

    private var bundledStyle: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(style.name)
                .font(.title2)
                .accessibilityAddTraits(.isHeader)

            if !style.description.isEmpty {
                Text(style.description)
                    .foregroundStyle(.secondary)
            }

            Text(sentenceCountLabel)
                .font(.callout)
                .foregroundStyle(.secondary)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(style.sentences.enumerated()), id: \.offset) { index, sentence in
                        Text(sentence)
                            .font(model.previewFont)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityLabel("Sentence \(index + 1) of \(style.sentences.count). \(sentence)")
                    }
                }
            }
            .accessibilityLabel("Sentences in \(style.name)")

            HStack {
                Text("Built-in styles can't be edited.")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                Spacer()

                Button("Duplicate") {
                    model.duplicate(style)
                }
                .help("Create an editable copy of this style")
            }
        }
        .padding()
    }
}
