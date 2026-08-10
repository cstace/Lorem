import Foundation

protocol TextGenerating: Sendable {
    func generate(style: TextStyle, amount: GenerationAmount) throws -> GeneratedText
}

/// Builds placeholder text by sampling complete sentences from a style.
///
/// Sampling uses a shuffle bag: the sentence list is shuffled and consumed in
/// order, then reshuffled when exhausted. That spreads sentences evenly instead
/// of relying on independent random draws, and gives the duplicate avoidance the
/// specification asks for. The generator holds no state between calls and never
/// touches persistence.
struct TextGenerator: TextGenerating {
    /// Injected so tests can seed generation and assert deterministic output.
    private let makeRandomSource: @Sendable () -> any RandomNumberGenerator

    init(makeRandomSource: @escaping @Sendable () -> any RandomNumberGenerator = { SystemRandomNumberGenerator() }) {
        self.makeRandomSource = makeRandomSource
    }

    /// Sentences per paragraph. `SPEC.md` suggests a bounded 3–6 range.
    static let paragraphLengthRange = 3...6

    func generate(style: TextStyle, amount: GenerationAmount) throws -> GeneratedText {
        let sentences = style.sentences.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !sentences.isEmpty else {
            throw AppError.emptyStyleLibrary(styleName: style.name)
        }
        guard amount.isSupported else {
            throw AppError.unsupportedAmount(amount)
        }

        var random = makeRandomSource()
        var bag = ShuffleBag(items: sentences, using: &random)

        let value: String
        switch amount {
        case .sentences(let count):
            value = bag.draw(count, using: &random).joined(separator: " ")

        case .paragraphs(let count):
            let paragraphs = (0..<count).map { _ in
                let length = Int.random(in: Self.paragraphLengthRange, using: &random)
                return bag.draw(length, using: &random).joined(separator: " ")
            }
            value = paragraphs.joined(separator: "\n\n")
        }

        return GeneratedText(
            value: value,
            styleID: style.id,
            amount: amount,
            generatedAt: Date()
        )
    }
}

/// Draws items in shuffled order, reshuffling once the supply is exhausted.
///
/// On refill the bag avoids handing back the item it just returned, so a result
/// never contains the same sentence twice in a row unless the library has only
/// one sentence to offer.
private struct ShuffleBag {
    private let items: [String]
    private var remaining: [String]
    private var lastDrawn: String?

    init(items: [String], using random: inout any RandomNumberGenerator) {
        self.items = items
        self.remaining = items.shuffled(using: &random)
    }

    mutating func draw(_ count: Int, using random: inout any RandomNumberGenerator) -> [String] {
        (0..<count).map { _ in draw(using: &random) }
    }

    mutating func draw(using random: inout any RandomNumberGenerator) -> String {
        if remaining.isEmpty {
            refill(using: &random)
        }
        let item = remaining.removeLast()
        lastDrawn = item
        return item
    }

    private mutating func refill(using random: inout any RandomNumberGenerator) {
        remaining = items.shuffled(using: &random)

        // `draw` takes from the end, so the repeat risk sits at the last index.
        if items.count > 1, remaining.last == lastDrawn {
            remaining.swapAt(remaining.count - 1, 0)
        }
    }
}
