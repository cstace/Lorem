# Implementation Plan

## Phase 1: Project shell

Deliverables:

- New macOS SwiftUI project
- A menu bar item (built on `NSStatusItem`, per decision D009 — this originally said `MenuBarExtra`)
- Main window
- Settings scene
- App sandbox enabled
- Basic app model
- Placeholder bundled style

Success condition:

The app launches, displays a menu bar item and can open its main window.

## Phase 2: Core generation

Deliverables:

- `TextStyle`
- `GenerationAmount`
- `GeneratedText`
- `TextGenerator`
- Sentence generation
- Paragraph generation
- Unit tests

Success condition:

All supported sentence and paragraph amounts generate valid text locally.

## Phase 3: Menu bar workflow

Deliverables:

- Style picker
- Amount picker with grouped sentence and paragraph options
- Copy
- Regenerate
- Remembered selection
- Subtle copy confirmation (a sound, per D019)
- Open Lorem action

Success condition:

A user can generate and copy text without opening the main window.

## Phase 4: Copy Previous

Deliverables:

- Persist last copied result
- Secondary menu for the menu bar item
- Copy Previous
- Open Lorem
- Settings
- Quit

Success condition:

The exact previous result can be copied again without regeneration.

Technical note:

Prototype the interaction with `MenuBarExtra`. If macOS does not expose the required secondary-click behaviour cleanly, implement a small `NSStatusItem` coordinator rather than compromising the interaction.

## Phase 5: Library manager

Deliverables:

- `NavigationSplitView`
- Bundled style list
- Custom style creation
- Custom style editing
- Duplicate bundled style
- Delete custom style
- Enable and disable styles

Success condition:

Users can manage the set of styles shown in the menu bar.

## Phase 6: Persistence and files

Deliverables:

- User style storage in Application Support
- Atomic writes
- Import `.loremstyle`
- Export `.loremstyle`
- Validation and collision handling
- Persistence tests

Success condition:

Custom styles survive relaunch and can be moved between installations.

## Phase 7: Settings and system integration

Deliverables:

- Launch at login using ServiceManagement
- Copy sound preference
- Default style
- Default amount
- Native menu commands and keyboard shortcuts

Success condition:

Settings work without adding background helpers or unnecessary privileges.

## Phase 8: Release polish

Deliverables:

- VoiceOver review
- Keyboard navigation review
- High contrast review
- Reduce Motion review
- Empty and error states
- App icon
- Mac App Store metadata draft
- Privacy summary
- Release build validation

Success condition:

The app is stable, accessible and ready for TestFlight or direct App Store submission.
