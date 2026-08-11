import Foundation

/// A named library of complete sentences that generation samples from.
///
/// Bundled styles ship inside the app and are read-only (decision D006).
/// User styles are created in the library manager and may be edited freely.
struct TextStyle: Identifiable, Codable, Hashable, Sendable {
    /// Not `let`, because duplicating a style has to give the copy its own
    /// identity.
    var id: UUID
    var name: String
    var description: String
    var sentences: [String]
    var isEnabled: Bool
    var origin: Origin

    enum Origin: String, Codable, Sendable {
        case bundled
        case user
    }

    var isEditable: Bool {
        origin == .user
    }
}
