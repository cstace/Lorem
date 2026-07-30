# Lorem

A small, native macOS menu bar utility for generating and copying placeholder text.

Lorem is intentionally plain. It runs locally, stores no accounts, uses no AI and makes no network requests. The primary experience lives in the menu bar. The main app exists only to manage and edit text libraries.

## Product goals

- Feel like a utility shipped with macOS
- Generate placeholder text in one or two clicks
- Remain fully offline
- Use native SwiftUI and AppKit only where SwiftUI is insufficient
- Keep the interface restrained and predictable
- Be suitable for Mac App Store distribution

## Core interaction

1. Open the menu bar item
2. Choose a text style
3. Choose an amount
4. Copy

The app remembers the previous style and amount.

## Starter repository

This kit contains the product brief, technical direction, implementation phases, data model, agent instructions and acceptance criteria.

Start with:

1. `AGENTS.md`
2. `SPEC.md`
3. `Docs/IMPLEMENTATION_PLAN.md`
4. `Docs/ARCHITECTURE.md`

## Initial build target

- macOS 26 or later
- Swift 6
- SwiftUI
- Xcode 26
- Sandboxed app
- No third-party dependencies for v1

## Explicit exclusions

- AI features
- Accounts
- Cloud sync
- Telemetry
- Analytics
- Subscriptions
- Network access
- Plug-ins
- Marketplace features
