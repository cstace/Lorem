import Foundation

/// How much text to generate.
///
/// The supported values are fixed (decision D003): 1–4 sentences and
/// 1–5 paragraphs. There is no custom amount in v1.
enum GenerationAmount: Codable, Hashable, Sendable {
    case sentences(Int)
    case paragraphs(Int)

    static let sentenceRange = 1...4
    static let paragraphRange = 1...5

    static let sentenceOptions: [GenerationAmount] = sentenceRange.map(GenerationAmount.sentences)
    static let paragraphOptions: [GenerationAmount] = paragraphRange.map(GenerationAmount.paragraphs)

    /// Every amount the product supports, sentences first, in menu order.
    static let allOptions: [GenerationAmount] = sentenceOptions + paragraphOptions

    /// Whether the value is one of the supported presets.
    var isSupported: Bool {
        switch self {
        case .sentences(let count): Self.sentenceRange.contains(count)
        case .paragraphs(let count): Self.paragraphRange.contains(count)
        }
    }

    var displayName: String {
        switch self {
        case .sentences(let count):
            count == 1 ? "1 sentence" : "\(count) sentences"
        case .paragraphs(let count):
            count == 1 ? "1 paragraph" : "\(count) paragraphs"
        }
    }
}

extension GenerationAmount: RawRepresentable {
    /// A stable string encoding, used for preferences so stored values survive
    /// changes to the enum's synthesised `Codable` representation.
    var rawValue: String {
        switch self {
        case .sentences(let count): "sentences:\(count)"
        case .paragraphs(let count): "paragraphs:\(count)"
        }
    }

    init?(rawValue: String) {
        let parts = rawValue.split(separator: ":", maxSplits: 1)
        guard parts.count == 2, let count = Int(parts[1]) else { return nil }

        let amount: GenerationAmount
        switch parts[0] {
        case "sentences": amount = .sentences(count)
        case "paragraphs": amount = .paragraphs(count)
        default: return nil
        }

        guard amount.isSupported else { return nil }
        self = amount
    }
}
