import Foundation
import Testing

@testable import Lorem

@MainActor
@Suite("Optional styles")
struct ExtraStylesTests {

    private static func makeStore() -> PreferencesStore {
        PreferencesStore(defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!)
    }

    private static func style(_ name: String) -> TextStyle {
        TextStyle(
            id: UUID(),
            name: name,
            description: "A description.",
            sentences: ["A sentence.", "Another sentence."],
            isEnabled: true,
            origin: .bundled
        )
    }

    private static func makeModel(
        core: [TextStyle]? = nil,
        extras: [TextStyle]? = nil,
        preferences: PreferencesStore? = nil
    ) -> AppModel {
        AppModel(
            styles: core ?? [style("Core One"), style("Core Two")],
            extraStyles: extras ?? [style("Pirate"), style("Wine")],
            clipboard: ClipboardSpy(),
            preferences: preferences ?? makeStore()
        )
    }

    @Test("Optional styles are absent from the library until installed")
    func dormantByDefault() {
        let model = Self.makeModel()

        #expect(model.styles.count == 2)
        #expect(model.uninstalledExtraStyles.count == 2)
        #expect(model.availableExtraStyles.count == 2, "they still ship with the app")
        #expect(model.styles.contains { $0.name == "Pirate" } == false)
    }

    @Test("Installing one puts it in the library and the menu bar picker")
    func installAddsToLibrary() throws {
        let model = Self.makeModel()
        let pirate = try #require(model.availableExtraStyles.first { $0.name == "Pirate" })

        model.install(pirate)

        #expect(model.isInstalled(pirate))
        #expect(model.styles.contains { $0.id == pirate.id })
        #expect(model.enabledStyles.contains { $0.id == pirate.id })
        #expect(model.uninstalledExtraStyles.contains { $0.id == pirate.id } == false)
    }

    @Test("An installed style stays built-in, so it cannot be edited or deleted")
    func installedStyleIsStillBundled() throws {
        let model = Self.makeModel()
        let pirate = try #require(model.availableExtraStyles.first)

        model.install(pirate)

        let installed = try #require(model.styles.first { $0.id == pirate.id })
        #expect(installed.origin == .bundled)
        #expect(installed.isEditable == false)

        model.delete(installed)
        #expect(model.styles.contains { $0.id == pirate.id }, "built-in styles are not deletable")
    }

    @Test("Removing takes it back out without deleting anything")
    func uninstallRemovesButKeepsAvailable() throws {
        let model = Self.makeModel()
        let pirate = try #require(model.availableExtraStyles.first)

        model.install(pirate)
        model.uninstall(pirate)

        #expect(model.isInstalled(pirate) == false)
        #expect(model.styles.contains { $0.id == pirate.id } == false)
        #expect(model.availableExtraStyles.contains { $0.id == pirate.id }, "it still ships with the app")
        #expect(model.uninstalledExtraStyles.contains { $0.id == pirate.id })
    }

    @Test("Installing everything installs everything")
    func installAll() {
        let model = Self.makeModel()

        model.installAllExtraStyles()

        #expect(model.uninstalledExtraStyles.isEmpty)
        #expect(model.styles.count == 4)
    }

    @Test("Installed styles survive a relaunch, and uninstalled ones stay away")
    func installationPersists() throws {
        let store = Self.makeStore()
        let extras = [Self.style("Pirate"), Self.style("Wine")]

        let first = Self.makeModel(extras: extras, preferences: store)
        let pirate = try #require(first.availableExtraStyles.first { $0.name == "Pirate" })
        first.install(pirate)

        // A fresh model stands in for the next launch.
        let second = Self.makeModel(extras: extras, preferences: store)

        #expect(second.styles.contains { $0.id == pirate.id })
        #expect(second.styles.contains { $0.name == "Wine" } == false)
    }

    @Test("Uninstalling the selected style moves the selection somewhere valid")
    func uninstallingSelectedReselects() throws {
        let model = Self.makeModel()
        let pirate = try #require(model.availableExtraStyles.first)

        model.install(pirate)
        model.selectedStyleID = pirate.id
        model.librarySelection = pirate.id

        model.uninstall(pirate)

        let selected = try #require(model.selectedStyleID)
        #expect(selected != pirate.id)
        #expect(model.styles.contains { $0.id == selected })
        #expect(model.librarySelection != pirate.id)
    }

    @Test("Installing twice is harmless")
    func installIsIdempotent() throws {
        let model = Self.makeModel()
        let pirate = try #require(model.availableExtraStyles.first)

        model.install(pirate)
        model.install(pirate)

        #expect(model.styles.filter { $0.id == pirate.id }.count == 1)
    }

    @Test("A style disabled before removal is still disabled when installed again")
    func disabledStateSurvivesReinstall() throws {
        let store = Self.makeStore()
        let extras = [Self.style("Pirate")]
        let model = Self.makeModel(extras: extras, preferences: store)
        let pirate = try #require(model.availableExtraStyles.first)

        model.install(pirate)
        model.setEnabled(false, for: try #require(model.styles.first { $0.id == pirate.id }))
        model.uninstall(pirate)
        model.install(pirate)

        let reinstalled = try #require(model.styles.first { $0.id == pirate.id })
        #expect(reinstalled.isEnabled == false, "the user's choice about it should not be forgotten")
    }

    @Test("Installing a style the app does not ship is refused")
    func installRejectsUnknownStyle() {
        let model = Self.makeModel()
        let stranger = Self.style("Not From Here")

        model.install(stranger)

        #expect(model.styles.contains { $0.id == stranger.id } == false)
    }
}
