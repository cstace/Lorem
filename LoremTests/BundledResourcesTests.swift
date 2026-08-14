import Foundation
import Testing

@testable import Lorem

/// Checks what the built app actually ships.
///
/// Hosted-only: `swift test` has no app bundle, so `Bundle.main` there is the
/// test runner and every lookup comes back empty. This suite therefore lives
/// outside Package.swift and runs under xcodebuild.
@MainActor
@Suite("Bundled resources")
struct BundledResourcesTests {

    @Test("The bundle ships exactly the styles the specification lists")
    func bundleContentsMatchSpecification() {
        let repository = StyleRepository()
        let core = repository.loadBundledStyles()
        let extras = repository.loadExtraStyles()

        // Pinned deliberately. The split rests on the resources being a folder
        // reference and on Bundle.urls not recursing; if either changed, all
        // fourteen styles would ship present at first launch and nothing else
        // in the suite would fail.
        #expect(core.map(\.name).sorted() == [
            "Business Jargon",
            "Cheese",
            "Classic Lorem Ipsum",
            "Estate Agent",
            "Hipster",
            "Nature Documentary",
            "Plain English",
            "Product Marketing",
        ])

        #expect(extras.map(\.name).sorted() == [
            "Legal Boilerplate",
            "Long-form Article",
            "Pirate",
            "Sports Commentary",
            "Technical Documentation",
            "Wine Tasting Notes",
        ])

        #expect(Set(core.map(\.id)).isDisjoint(with: Set(extras.map(\.id))), "a style must not ship in both groups")
        #expect(core.allSatisfy { !$0.sentences.isEmpty })
        #expect(extras.allSatisfy { !$0.sentences.isEmpty })
        #expect((core + extras).allSatisfy { $0.origin == .bundled })
    }

    @Test("Every shipped sentence has visible characters")
    func shippedSentencesAreUsable() {
        let all = StyleRepository().loadBundledStyles() + StyleRepository().loadExtraStyles()

        for style in all {
            for sentence in style.sentences {
                #expect(
                    ImportExportService.hasVisibleCharacters(sentence),
                    "\(style.name) ships a sentence with nothing visible in it"
                )
            }
        }
    }
}
