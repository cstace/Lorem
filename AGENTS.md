# AGENTS.md

This file defines how an AI coding agent should work on Lorem.

## Read first

Before changing code, read:

- `SPEC.md`
- `Docs/ARCHITECTURE.md`
- `Docs/IMPLEMENTATION_PLAN.md`
- `Docs/DESIGN_SYSTEM.md`
- `Docs/ACCEPTANCE_CRITERIA.md`

## Working principles

- Prefer the smallest implementation that fully satisfies the specification.
- Use native platform APIs before introducing abstractions.
- Do not add product features that are not explicitly requested.
- Keep source files focused and easy to understand.
- Avoid speculative architecture.
- Avoid third-party packages unless they are approved first.
- Preserve Mac App Store compatibility.
- Keep all generation local and deterministic.
- Do not add network entitlements.
- Do not add analytics, telemetry or logging that captures user content.

## Design principles

The app must feel native to macOS rather than merely styled to resemble macOS.

Use:

- Standard controls
- Standard spacing
- System typography
- Native menus and popovers
- Platform materials only where appropriate
- SF Symbols
- Keyboard navigation
- VoiceOver labels

Avoid:

- Custom-drawn controls
- Decorative gradients
- Excessive animation
- Oversized cards
- Web-style dashboards
- Persistent side panels in the menu bar UI
- Unnecessary confirmation dialogs

## Engineering expectations

- Swift 6 concurrency checking enabled
- Clear separation between models, persistence, generation and UI
- Unit tests for text generation and persistence
- UI tests for the critical copy flow where practical
- No force unwraps in production code
- No fatal errors for recoverable conditions
- User content must never be silently discarded
- Bundled styles are read-only
- User-created styles are editable

## Commit discipline

Each implementation phase should leave the project buildable.

Recommended commit sequence:

1. Project shell
2. Core models and generation
3. Menu bar flow
4. Main library editor
5. Persistence and import/export
6. Settings and launch at login
7. Accessibility, tests and release polish

## Definition of done

A task is complete only when:

- The app builds without warnings introduced by the change
- Relevant tests pass
- Keyboard interaction works
- VoiceOver labels are present for new controls
- Error states are handled
- Documentation is updated if behaviour changes
