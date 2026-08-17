# Test Plan

## Unit tests

### TextGenerator

Test:

- Each allowed sentence count
- Each allowed paragraph count
- Empty library rejection
- Single-sentence library behaviour
- Duplicate avoidance
- Correct paragraph separation
- Deterministic output with a seeded random source

### UserStyleStore

Test:

- Save and load
- Atomic replacement
- Missing directory creation
- Corrupt file isolation
- Delete
- Rename

### ImportExportService

Test:

- Valid version 1 file
- Unsupported version
- Empty name
- Empty sentences
- Invalid UUID
- Oversized file
- Identifier collision
- Name collision

## UI tests

Prioritise the critical workflow:

1. Open menu bar interface
2. Select a style
3. Select 3 paragraphs
4. Copy
5. Verify confirmation appears
6. Trigger Copy Previous

Also test:

- Opening the main window
- Creating a custom style
- Disabling a style
- Relaunch persistence

## Manual testing

- Light and dark appearances
- Increased contrast
- Reduce Motion
- VoiceOver
- Keyboard-only operation
- Multiple Spaces
- Full-screen applications
- Launch at login
- App relaunch after system restart
- Import and export through sandbox panels
