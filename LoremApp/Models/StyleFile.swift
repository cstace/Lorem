import Foundation

/// The on-disk representation of a style, per `Docs/DATA_FORMAT.md`.
///
/// Kept separate from `TextStyle` so the file format can stay stable while the
/// in-memory model changes. Bundled resources and `.loremstyle` files share it.
struct StyleFile: Codable, Hashable, Sendable {
    static let currentFormatVersion = 1
    static let supportedFormatVersions: Set<Int> = [1]

    var formatVersion: Int
    var id: UUID
    var name: String
    var description: String
    var sentences: [String]

    /// Converts to the in-memory model. Validation belongs to the caller, so
    /// bundled loading and file import can report failures differently.
    func textStyle(origin: TextStyle.Origin, isEnabled: Bool = true) -> TextStyle {
        TextStyle(
            id: id,
            name: name,
            description: description,
            sentences: sentences,
            isEnabled: isEnabled,
            origin: origin
        )
    }
}
