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
