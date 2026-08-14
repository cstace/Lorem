// swift-tools-version: 6.2
import PackageDescription

// Test-only package. The shipping app is built from Project.swift by Tuist
// (decision D008); this compiles the same sources so `swift test` can run the
// logic tests headlessly — no app host, so no window server and no unlocked
// screen required. Nothing here is used to build or distribute Lorem.
//
// Tests that need a real status item or the app's resource bundle stay in the
// Xcode test target, which is hosted by Lorem.app.

let package = Package(
    name: "Lorem",
    platforms: [.macOS(.v26)],
    targets: [
        .target(
            name: "Lorem",
            path: "LoremApp",
            exclude: [
                // The app entry point; a library cannot have @main.
                "App/LoremApp.swift",
                "Resources",
                "Lorem.entitlements",
            ]
        ),
        .testTarget(
            name: "LoremLogicTests",
            dependencies: ["Lorem"],
            path: "LoremTests",
            sources: [
                "TestDoubles.swift",
                "SeededRandomNumberGenerator.swift",
                "TextGeneratorTests.swift",
                "UserStyleStoreTests.swift",
                "ImportExportTests.swift",
                "LibraryManagementTests.swift",
                "SettingsTests.swift",
                "OptionRevealTests.swift",
                "MenuAttachmentTests.swift",
                "PreviewFontTests.swift",
                "ExtraStylesTests.swift",
            ]
        ),
    ]
)
