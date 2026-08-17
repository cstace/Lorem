import Foundation

/// One generated result, along with the inputs that produced it.
struct GeneratedText: Codable, Hashable, Sendable {
    let value: String
    let styleID: UUID
    let amount: GenerationAmount
    let generatedAt: Date

    /// A single-line preview, short enough to sit under a menu item's title.
    ///
    /// A menu is not somewhere to read prose. This exists only to show that a
    /// row holds text copied earlier, so it collapses to one line and cuts at a
    /// word boundary — five paragraphs would otherwise stretch the menu to the
    /// width of the screen.
    var summary: String {
        let collapsed = value
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        guard collapsed.count > Self.summaryLimit else { return collapsed }

        let clipped = collapsed.prefix(Self.summaryLimit)
        let atBoundary = clipped.lastIndex(of: " ").map(clipped.prefix(upTo:)) ?? clipped
        return "\(String(atBoundary).trimmingCharacters(in: .whitespaces))…"
    }

    /// Long enough to recognise the text, short enough to leave the menu's
    /// width governed by its titles.
    private static let summaryLimit = 40
}
