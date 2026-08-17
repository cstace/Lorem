# Architecture

## Recommended structure

```text
LoremApp/
  App/
    LoremApp.swift
    AppCommands.swift
    AppDelegate.swift              # Only if needed for status item behaviour
  Models/
    TextStyle.swift
    GenerationAmount.swift
    GeneratedText.swift
    StyleFile.swift
    PreviewFont.swift
  Services/
    TextGenerator.swift
    ClipboardService.swift
    StyleRepository.swift
    ImportExportService.swift
    LaunchAtLoginService.swift
  Persistence/
    PreferencesStore.swift
    UserStyleStore.swift
  Features/
    MenuBar/
      MenuBarView.swift
      StyleMenu.swift
      AmountMenu.swift
    Library/
      LibraryView.swift
      LibrarySidebar.swift
      StyleDetailView.swift
      StyleDocument.swift
    Settings/
      SettingsView.swift
  Resources/
    Styles/
      classic-lorem.json
      plain-english.json
      ... six more present at first launch
      Extras/
        ... six optional styles, installed from Settings (D014)
  Support/
    AppError.swift
    Constants.swift
LoremTests/
  TextGeneratorTests.swift
  UserStyleStoreTests.swift
  ImportExportTests.swift
  ... and others; see Package.swift for which run headlessly
```

## Application scenes

Use:

- `NSStatusItem` for the menu bar menu (decision D009)
- `WindowGroup` for the library manager
- `Settings` for preferences

This investigation is closed. `MenuBarExtra` exposes no secondary-click handling, no access to the underlying `NSStatusItem`, and no way to attach a second menu, so the sanctioned narrowly scoped `NSStatusItem` bridge is used and the rest of the app stays in SwiftUI.

Do not move to an AppKit-first architecture unless required.

## Core models

### TextStyle

```swift
struct TextStyle: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var name: String
    var description: String
    var sentences: [String]
    var isEnabled: Bool
    var origin: Origin

    enum Origin: String, Codable, Sendable {
        case bundled
        case user
    }
}
```

Bundled styles should be decoded into models with `origin == .bundled` and treated as immutable in the UI.

### GenerationAmount

```swift
enum GenerationAmount: Codable, Hashable, Sendable {
    case sentences(Int)
    case paragraphs(Int)
}
```

Only allow the values defined in the product specification.

### GeneratedText

```swift
struct GeneratedText: Codable, Hashable, Sendable {
    let value: String
    let styleID: UUID
    let amount: GenerationAmount
    let generatedAt: Date
}
```

## Services

### TextGenerator

Responsibilities:

- Generate sentence or paragraph output
- Avoid immediate duplicates where possible
- Use an injectable random source for deterministic tests
- Never read or write persistence directly

Suggested API:

```swift
protocol TextGenerating: Sendable {
    func generate(style: TextStyle, amount: GenerationAmount) throws -> GeneratedText
}
```

### ClipboardService

Responsibilities:

- Write generated text to `NSPasteboard.general`
- Never read clipboard content

### StyleRepository

Responsibilities:

- Merge bundled and user styles
- Maintain enabled state
- Expose styles in stable display order
- Prevent mutation of bundled source files

### UserStyleStore

Responsibilities:

- Read and write custom styles in Application Support
- Use atomic file writes
- Recover gracefully from malformed files
- Preserve valid files if one file fails to decode

### ImportExportService

Responsibilities:

- Validate file version
- Validate non-empty names and sentence libraries
- Resolve identifier collisions
- Export using a stable JSON schema

## State management

Use lightweight observable models.

A single application model may hold:

- Available styles
- Selected style ID
- Selected amount
- Current generated result
- Last copied result

Avoid global singletons except for tightly scoped system services where justified.

## Concurrency

Most operations are lightweight. File operations may use async functions, but avoid introducing actors where simple main-actor models and isolated file operations are sufficient.

UI-facing observable state should be `@MainActor`.

## Error handling

Present errors only when users need to act.

Examples:

- Invalid import file: show a native alert or sheet
- Failed export: show an actionable error
- One malformed user style at launch: skip it, preserve other styles and surface a non-blocking message in the main app

Do not show errors for successful routine actions.
