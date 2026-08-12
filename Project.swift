import ProjectDescription

// The Xcode project is generated from this manifest (decision D008).
// Run `tuist generate` after checkout; the .xcodeproj is not committed.

let deploymentTargets: DeploymentTargets = .macOS("26.0")

let project = Project(
    name: "Lorem",
    organizationName: "Cameron Stace",
    settings: .settings(
        base: [
            "SWIFT_VERSION": "6.0",
            "SWIFT_STRICT_CONCURRENCY": "complete",
            "MARKETING_VERSION": "1.0",
            "CURRENT_PROJECT_VERSION": "1",
        ],
        configurations: [
            .debug(name: "Debug"),
            .release(name: "Release"),
        ]
    ),
    targets: [
        .target(
            name: "Lorem",
            destinations: [.mac],
            product: .app,
            bundleId: "com.cameronstace.Lorem",
            deploymentTargets: deploymentTargets,
            // Declared in full rather than extending Tuist's defaults, which
            // inject NSMainStoryboardFile — a storyboard this app does not have
            // and never loads.
            infoPlist: .dictionary([
                "CFBundleDevelopmentRegion": "en",
                "CFBundleExecutable": "$(EXECUTABLE_NAME)",
                "CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)",
                "CFBundleInfoDictionaryVersion": "6.0",
                "CFBundlePackageType": "APPL",
                "CFBundleShortVersionString": "$(MARKETING_VERSION)",
                "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
                "NSPrincipalClass": "NSApplication",
                "CFBundleName": "Lorem",
                "CFBundleDisplayName": "Lorem",
                "LSApplicationCategoryType": "public.app-category.utilities",
                // Menu bar first (decision D002): no Dock icon, no window at
                // launch. The app promotes itself to a regular app only while a
                // window is open.
                "LSUIElement": true,
                "NSHumanReadableCopyright": "Copyright © 2026 Cameron Stace. All rights reserved.",
                // The .loremstyle format, so exported files are recognised and
                // the open panel can filter to them.
                "UTExportedTypeDeclarations": [
                    [
                        "UTTypeIdentifier": "com.cameronstace.Lorem.style",
                        "UTTypeDescription": "Lorem Style",
                        "UTTypeConformsTo": ["public.json"],
                        "UTTypeTagSpecification": [
                            "public.filename-extension": ["loremstyle"],
                        ],
                    ],
                ],
            ]),
            sources: ["LoremApp/**/*.swift"],
            // A folder reference so `Styles/` survives into the built bundle and
            // `Bundle.urls(forResourcesWithExtension:subdirectory:)` still works.
            resources: [.folderReference(path: "LoremApp/Resources/Styles")],
            entitlements: "LoremApp/Lorem.entitlements",
            settings: .settings(
                base: [
                    "ENABLE_HARDENED_RUNTIME": "YES",
                    "CODE_SIGN_IDENTITY": "-",
                    "CODE_SIGN_STYLE": "Automatic",
                    "COMBINE_HIDPI_IMAGES": "YES",
                ],
                configurations: [
                    .debug(name: "Debug"),
                    // Keeps the debugging entitlement (get-task-allow) out of
                    // release builds, so the shipped app carries only the
                    // sandbox entitlement.
                    .release(name: "Release", settings: ["CODE_SIGN_INJECT_BASE_ENTITLEMENTS": "NO"]),
                ]
            )
        ),
        .target(
            name: "LoremTests",
            destinations: [.mac],
            product: .unitTests,
            bundleId: "com.cameronstace.LoremTests",
            deploymentTargets: deploymentTargets,
            infoPlist: .default,
            sources: ["LoremTests/**/*.swift"],
            dependencies: [.target(name: "Lorem")]
        ),
    ]
)
