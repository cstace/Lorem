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

## D010: Regenerate copies

Regenerate produces a new variation and puts it on the clipboard, rather than only updating preview state as `SPEC.md` describes.

Reason:

A system menu closes on selection and shows no preview, so a preview-only Regenerate would be an invisible no-op. Copy Again still restores the earlier result, so nothing is lost.

## D011: Secondary click copies again, instead of opening a second menu

Right-clicking or control-clicking the menu bar item puts the previously copied text back on the clipboard immediately. This replaces the secondary menu described in Phase 4 of `Docs/IMPLEMENTATION_PLAN.md`.

Reason:

Every item that menu would have held is already reachable: Copy Again from the primary menu, Settings and Quit from the Option-key reveal. A second menu would have duplicated all four and added no capability, while the direct action is the fastest path to the thing Copy Again exists for.

Consequence:

The action has no visible affordance. Nothing has been copied yet is announced for VoiceOver, and the clipboard is never cleared by a secondary click.

## D012: Settings is hosted by the app delegate

The single Settings window is created by `AppDelegate`, not opened as a SwiftUI `Settings` scene. The scene exists only to satisfy the `App` protocol, and its menu item is replaced.

Reason:

From the menu bar Lorem is an accessory app with no app menu, so there is no menu item to invoke and nothing in the responder chain receives `showSettingsWindow:`. Routing through the scene was tried and does not open anything from that state.
