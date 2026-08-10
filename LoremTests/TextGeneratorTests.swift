import Foundation
import Testing

@testable import Lorem

@Suite("Text generation")
struct TextGeneratorTests {

    // MARK: - Fixtures

    private static func style(
        name: String = "Test Style",
        sentences: [String]
    ) -> TextStyle {
        TextStyle(
            id: UUID(),
            name: name,
            description: "",
            sentences: sentences,
            isEnabled: true,
            origin: .bundled
        )
    }

    private static let sampleSentences = [
        "The first sentence stands on its own.",
        "A second sentence follows the first.",
        "Here is a third sentence for variety.",
        "The fourth sentence completes the set.",
        "A fifth sentence gives the bag more room.",
    ]

    private static func generator(seed: UInt64 = 42) -> TextGenerator {
        TextGenerator(makeRandomSource: { SeededRandomNumberGenerator(seed: seed) })
    }

    /// Splits on sentence-ending punctuation followed by a space, which is how
    /// the generator joins sentences within a paragraph.
    private static func sentenceCount(in paragraph: String) -> Int {
        paragraph
            .components(separatedBy: ". ")
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .count
    }

    // MARK: - Sentence amounts

    @Test("Each supported sentence amount returns that many sentences", arguments: GenerationAmount.sentenceRange)
    func sentenceAmountsReturnRequestedCount(count: Int) throws {
        let result = try Self.generator().generate(
            style: Self.style(sentences: Self.sampleSentences),
            amount: .sentences(count)
        )

        #expect(Self.sentenceCount(in: result.value) == count)
        #expect(!result.value.isEmpty)
        #expect(!result.value.contains("\n"))
    }

    // MARK: - Paragraph amounts

    @Test("Each supported paragraph amount returns that many paragraphs", arguments: GenerationAmount.paragraphRange)
    func paragraphAmountsReturnRequestedCount(count: Int) throws {
        let result = try Self.generator().generate(
            style: Self.style(sentences: Self.sampleSentences),
            amount: .paragraphs(count)
        )

        let paragraphs = result.value.components(separatedBy: "\n\n")
        #expect(paragraphs.count == count)
        #expect(paragraphs.allSatisfy { !$0.isEmpty })
    }

    @Test("Paragraphs are separated by exactly one blank line")
    func paragraphsSeparatedByBlankLine() throws {
        let result = try Self.generator().generate(
            style: Self.style(sentences: Self.sampleSentences),
            amount: .paragraphs(3)
        )

        #expect(!result.value.contains("\n\n\n"))
        #expect(result.value.components(separatedBy: "\n\n").count == 3)
        // No stray single newlines inside a paragraph.
        #expect(result.value.replacingOccurrences(of: "\n\n", with: "").contains("\n") == false)
    }

    @Test("Paragraph length stays within the bounded range", arguments: 1...5)
    func paragraphLengthIsBounded(count: Int) throws {
        let result = try Self.generator().generate(
            style: Self.style(sentences: Self.sampleSentences),
            amount: .paragraphs(count)
        )

        for paragraph in result.value.components(separatedBy: "\n\n") {
            let sentences = Self.sentenceCount(in: paragraph)
            #expect(TextGenerator.paragraphLengthRange.contains(sentences))
        }
    }

    // MARK: - Library edge cases

    @Test("An empty library is rejected rather than producing empty output")
    func emptyLibraryThrows() {
        let style = Self.style(name: "Empty", sentences: [])

        #expect(throws: AppError.emptyStyleLibrary(styleName: "Empty")) {
            try Self.generator().generate(style: style, amount: .sentences(1))
        }
    }

    @Test("A library of only whitespace is treated as empty")
    func whitespaceOnlyLibraryThrows() {
        let style = Self.style(name: "Blank", sentences: ["   ", "\n"])

        #expect(throws: AppError.emptyStyleLibrary(styleName: "Blank")) {
            try Self.generator().generate(style: style, amount: .sentences(1))
        }
    }

    @Test("A single-sentence library repeats that sentence rather than failing")
    func singleSentenceLibrarySucceeds() throws {
        let sentence = "The only sentence available."
        let result = try Self.generator().generate(
            style: Self.style(sentences: [sentence]),
            amount: .sentences(4)
        )

        #expect(result.value == Array(repeating: sentence, count: 4).joined(separator: " "))
    }

    @Test("An unsupported amount is rejected")
    func unsupportedAmountThrows() {
        #expect(throws: AppError.unsupportedAmount(.sentences(9))) {
            try Self.generator().generate(
                style: Self.style(sentences: Self.sampleSentences),
                amount: .sentences(9)
            )
        }
    }

    // MARK: - Duplicate avoidance

    @Test("No sentence immediately repeats when the library has alternatives", arguments: 1...50)
    func avoidsImmediateDuplicates(seed: Int) throws {
        let result = try Self.generator(seed: UInt64(seed)).generate(
            style: Self.style(sentences: Self.sampleSentences),
            amount: .paragraphs(5)
        )

        let sentences = result.value
            .replacingOccurrences(of: "\n\n", with: " ")
            .components(separatedBy: ". ")
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }

        for (previous, next) in zip(sentences, sentences.dropFirst()) {
            #expect(previous != next, "Sentence repeated immediately with seed \(seed)")
        }
    }

    // MARK: - Determinism

    @Test("The same seed produces the same text")
    func seededOutputIsDeterministic() throws {
        let style = Self.style(sentences: Self.sampleSentences)

        let first = try Self.generator(seed: 7).generate(style: style, amount: .paragraphs(3))
        let second = try Self.generator(seed: 7).generate(style: style, amount: .paragraphs(3))

        #expect(first.value == second.value)
    }

    @Test("Different seeds produce different text")
    func differentSeedsDiffer() throws {
        let style = Self.style(sentences: Self.sampleSentences)

        let first = try Self.generator(seed: 7).generate(style: style, amount: .paragraphs(3))
        let second = try Self.generator(seed: 8).generate(style: style, amount: .paragraphs(3))

        #expect(first.value != second.value)
    }

    // MARK: - Result metadata

    @Test("The result carries the inputs that produced it")
    func resultRecordsItsInputs() throws {
        let style = Self.style(sentences: Self.sampleSentences)
        let result = try Self.generator().generate(style: style, amount: .paragraphs(2))

        #expect(result.styleID == style.id)
        #expect(result.amount == .paragraphs(2))
    }
}

@Suite("Generation amounts")
struct GenerationAmountTests {

    @Test("The supported options are exactly 1–4 sentences and 1–5 paragraphs")
    func supportedOptionsMatchSpecification() {
        #expect(GenerationAmount.sentenceOptions.count == 4)
        #expect(GenerationAmount.paragraphOptions.count == 5)
        #expect(GenerationAmount.allOptions.count == 9)
        #expect(GenerationAmount.allOptions.first == .sentences(1))
        #expect(GenerationAmount.allOptions.last == .paragraphs(5))
    }

    @Test("Amounts outside the supported presets are rejected")
    func unsupportedAmountsRejected() {
        #expect(GenerationAmount.sentences(0).isSupported == false)
        #expect(GenerationAmount.sentences(5).isSupported == false)
        #expect(GenerationAmount.paragraphs(0).isSupported == false)
        #expect(GenerationAmount.paragraphs(6).isSupported == false)
    }

    @Test("Display names are singular for one and plural otherwise")
    func displayNamesReadNaturally() {
        #expect(GenerationAmount.sentences(1).displayName == "1 sentence")
        #expect(GenerationAmount.sentences(3).displayName == "3 sentences")
        #expect(GenerationAmount.paragraphs(1).displayName == "1 paragraph")
        #expect(GenerationAmount.paragraphs(5).displayName == "5 paragraphs")
    }

    @Test("The preference encoding round-trips every supported amount")
    func rawValueRoundTrips() throws {
        for amount in GenerationAmount.allOptions {
            let restored = GenerationAmount(rawValue: amount.rawValue)
            #expect(restored == amount)
        }
    }

    @Test("Malformed or unsupported stored values decode to nil")
    func rawValueRejectsBadInput() {
        #expect(GenerationAmount(rawValue: "") == nil)
        #expect(GenerationAmount(rawValue: "sentences") == nil)
        #expect(GenerationAmount(rawValue: "sentences:many") == nil)
        #expect(GenerationAmount(rawValue: "words:3") == nil)
        #expect(GenerationAmount(rawValue: "paragraphs:9") == nil)
    }
}
