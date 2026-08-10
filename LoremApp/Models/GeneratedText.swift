import Foundation

/// One generated result, along with the inputs that produced it.
struct GeneratedText: Codable, Hashable, Sendable {
    let value: String
    let styleID: UUID
    let amount: GenerationAmount
    let generatedAt: Date
}
