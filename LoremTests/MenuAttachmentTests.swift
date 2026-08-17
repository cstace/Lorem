import AppKit
import Foundation
import Testing

@testable import Lorem

/// Covers which menu is attached to the status item, and when.
///
/// The rest of the menu tests build a detached `NSMenu` through `MenuBuilder`,
/// which is fast and needs no window server — but it made them blind to the
/// attach and detach cycle, and a defect lived there: the secondary menu had no
/// delegate, so it was never detached, and after one secondary click every
/// click opened it. The primary menu became unreachable for the life of the
/// process.
@MainActor
@Suite("Status item menu attachment")
struct MenuAttachmentTests {

    private static func makeController() -> MenuBarController {
        let model = AppModel(
            styles: [
                TextStyle(
                    id: UUID(),
                    name: "Style",
                    description: "",
                    sentences: ["A sentence."],
                    isEnabled: true,
                    origin: .bundled
                )
            ],
            clipboard: ClipboardSpy(),
            preferences: PreferencesStore(
                defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
            )
        )
        return MenuBarController(model: model, openLibrary: {}, openSettings: {})
    }

    @Test("Both menus have a delegate, so both are detached when they close")
    func bothMenusHaveDelegates() {
        let controller = Self.makeController()

        #expect(controller.menu.delegate != nil)
        #expect(
            controller.secondaryMenu.delegate != nil,
            "without this the secondary menu is never detached and hijacks the status item"
        )
    }

    @Test("Closing either menu detaches it from the status item")
    func closingDetaches() {
        let controller = Self.makeController()

        controller.menuDidClose(controller.menu)
        #expect(controller.attachedMenu == nil)

        controller.menuDidClose(controller.secondaryMenu)
        #expect(controller.attachedMenu == nil, "a stuck secondary menu blocks the primary one")
    }

    @Test("Rebuilding is driven by the primary menu only")
    func onlyPrimaryMenuRebuilds() {
        let controller = Self.makeController()

        // The secondary menu is built at click time; asking it to update must
        // not overwrite the primary menu's contents.
        MenuBuilder.buildSecondary(
            into: controller.secondaryMenu,
            model: AppModel(
                styles: [],
                preferences: PreferencesStore(
                    defaults: UserDefaults(suiteName: "LoremTests.\(UUID().uuidString)")!
                )
            ),
            target: MenuActionTarget(),
            actions: MenuBarController.actions()
        )

        controller.menuNeedsUpdate(controller.secondaryMenu)

        let titles = controller.secondaryMenu.items.map(\.title)
        #expect(titles.first == "Copy Previous", "the secondary menu was rebuilt as the primary one")
        #expect(titles.contains { $0.hasPrefix("Style:") } == false)
    }

    @Test("The two menus stay distinct objects")
    func menusAreDistinct() {
        let controller = Self.makeController()
        #expect(controller.menu !== controller.secondaryMenu)
    }
}
