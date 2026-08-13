# Product Decisions

## D001: No AI

Lorem uses only local, curated text libraries and deterministic generation logic.

Reason:

The product is a tiny system utility. AI would add latency, cost, privacy complexity and unpredictable output without improving the core task.

## D002: Menu bar first

The menu bar is the primary product surface.

Reason:

Placeholder text is usually needed during another task. Opening a full application adds unnecessary friction.

## D003: Fixed amount presets

The menu bar supports 1–4 sentences and 1–5 paragraphs only.

Reason:

These options cover common use while preserving a fast, native menu interaction. There is no custom option in v1.

## D004: Main app manages libraries

The main window exists to create, amend, enable, disable, import and export text styles.

Reason:

Generation should remain in the menu bar. Moving configuration and editing elsewhere keeps the primary flow simple.

## D005: Copy Again stores one result

Lorem stores only the most recently copied result.

Reason:

This solves accidental clipboard replacement without turning Lorem into a clipboard manager.

## D006: Bundled styles are immutable

Bundled styles are read-only but can be duplicated.

Reason:

Updates should be able to improve bundled content without overwriting user edits.

## D007: Native dependencies only

Version 1 uses no third-party packages.

Reason:

The feature set is small and entirely supported by macOS frameworks. This reduces maintenance and review risk.

## D008: Tuist generates the Xcode project

The Xcode project is generated from a `Project.swift` manifest by Tuist. The generated `.xcodeproj` is not committed.

Reason:

Tuist is build-time tooling, not an application dependency. Nothing it provides is linked into or shipped inside the app, so D007 and Mac App Store compatibility are unaffected. A declarative manifest also keeps target settings, entitlements and the deployment target reviewable in a plain text file rather than buried in project metadata.

Consequence:

A checkout requires Tuist installed, and `tuist generate` must be run before the project can be opened or built.

## D009: The menu bar is AppKit, not MenuBarExtra

The menu bar item is an `NSStatusItem` with an `NSMenu`, built in `Features/MenuBar`. The rest of the app stays SwiftUI.

Reason:

Settings and Quit are revealed by holding Option, and their keyboard shortcuts work while they are hidden. SwiftUI's `MenuBarExtra` exposes neither the status item nor its menu, so `NSMenuItem.isHidden` and `allowsKeyEquivalentWhenHidden` are unreachable from it. `Docs/IMPLEMENTATION_PLAN.md` anticipates this and sanctions a narrowly scoped `NSStatusItem` coordinator rather than compromising the interaction.

Consequence:

An open menu runs its own event loop, so the Option key is tracked by polling `NSEvent.modifierFlags` from a timer in the common run loop modes. An event monitor does not fire during menu tracking.

## D010: There is no Regenerate item

The menu offers Copy, not Copy and Regenerate.

Reason:

Copy generates fresh text on every press, so pressing it twice already is a regenerate. Regenerate was briefly made to copy as well, since a system menu has no preview for a preview-only command to update — but that left two rows with different verbs and identical behaviour, which misleads anyone who reads "Regenerate" as "make a new one without touching my clipboard".

Supersedes an earlier version of this decision, in which Regenerate copied.

## D011: Secondary click opens a menu

Right-clicking or control-clicking the menu bar item opens a second menu holding Copy Again, Open Lorem…, Settings… and Quit, as `SPEC.md` describes. Copy Again leads, since it is what the click is mostly for.

Reason:

The direct action this replaces was faster but destructive: it discarded whatever was on the clipboard at that moment, with no undo, from a gesture that could be an accident. On macOS a secondary click offers choices rather than committing one. The menu also gives Quit a discoverable home.

Supersedes an earlier version of this decision, in which a secondary click copied immediately and carried a tooltip in place of an affordance.

## D012: Settings is hosted by the app delegate

The single Settings window is created by `AppDelegate`, not opened as a SwiftUI `Settings` scene. The scene exists only to satisfy the `App` protocol, and its menu item is replaced.

Reason:

From the menu bar Lorem is an accessory app with no app menu, so there is no menu item to invoke and nothing in the responder chain receives `showSettingsWindow:`. Routing through the scene was tried and does not open anything from that state.
