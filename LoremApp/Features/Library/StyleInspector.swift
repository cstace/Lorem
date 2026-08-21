import SwiftUI

/// A style's metadata, in the inspector.
///
/// Laid out as Font Book's is (decision D031): the name and kind at the top,
/// then flat sections divided by hairlines, each headed by a bold label with a
/// chevron at the trailing edge. Not a grouped `Form` — that draws every
/// section as a rounded card, which is the System Settings idiom and reads as
/// a stack of tiles rather than an inspector.
///
/// Nearly all read-only, as Font Book's is. Renaming moved to the list in D024,
/// which left the Name field here with nothing to do that the row does better.
struct StyleInspector: View {
    @Environment(AppModel.self) private var model
    let style: TextStyle

    @State private var description: String = ""
    @State private var pendingCommit: Task<Void, Never>?

    /// Description open, Details shut. The description is the one thing here
    /// somebody might want to change; the kind and count are for looking up.
    @State private var showsDescription = true
    @State private var showsDetails = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                Divider()

                // The one live control, and the reason to open this panel at
                // all, so it is never behind a disclosure.
                Toggle("Show in menu bar", isOn: enabledBinding)
                    .disabled(style.isEnabled && !model.canDisable(style))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                if style.isEnabled && !model.canDisable(style) {
                    Text("At least one style must stay enabled.")
                        .font(.callout)
                        .foregroundStyle(Color(nsColor: .secondaryLabelColor))
                        .padding(.horizontal, 16)
                        .padding(.bottom, 10)
                }

                Divider()

                section("Description", isExpanded: $showsDescription) {
                    descriptionContent
                }

                Divider()

                section("Details", isExpanded: $showsDetails) {
                    field("Kind", value: style.origin == .bundled ? "Built-in" : "Custom")
                    field("Sentences", value: "\(style.sentences.count)")
                }

                Divider()
            }
        }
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
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }

    /// A disclosure headed the way Font Book heads one: the title in bold at
    /// the leading edge, the chevron at the trailing edge, no card behind it.
    ///
    /// Built from a `Button`, a `Text` and an `Image` rather than
    /// `DisclosureGroup`, whose chevron sits on the left and cannot be moved.
    /// Nothing here is drawn — these are standard pieces in a standard
    /// arrangement, which is what `AGENTS.md` asks for.
    @ViewBuilder
    private func section<Content: View>(
        _ title: String,
        isExpanded: Binding<Bool>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        Button {
            isExpanded.wrappedValue.toggle()
        } label: {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(nsColor: .secondaryLabelColor))
                    .rotationEffect(.degrees(isExpanded.wrappedValue ? 90 : 0))
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .accessibilityAddTraits(isExpanded.wrappedValue ? [.isButton, .isSelected] : .isButton)

        if isExpanded.wrappedValue {
            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }

    /// A label above its value, as Font Book sets Designer above the name and
    /// Family Name above the family.
    private func field(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            Text(value)
                .foregroundStyle(Color(nsColor: .secondaryLabelColor))
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var descriptionContent: some View {
        if style.isEditable {
            // The grouped form drew no border of its own and no longer reveals
            // one on rollover, so without this nothing but the text colour says
            // the field can be typed into (D026).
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
