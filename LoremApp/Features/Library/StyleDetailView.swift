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

    private var bundledStyle: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(style.name)
                .font(.title2)

            if !style.description.isEmpty {
                Text(style.description)
                    .foregroundStyle(.secondary)
            }

            Text("\(style.sentences.count) sentences")
                .font(.callout)
                .foregroundStyle(.secondary)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(style.sentences.enumerated()), id: \.offset) { _, sentence in
                        Text(sentence)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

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
