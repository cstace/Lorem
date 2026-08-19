# Design Direction

## Character

Lorem should feel like a small macOS utility rather than a branded creative application.

The visual language should be quiet, familiar and deferential to the current desktop.

## Menu bar popover

Use a compact native layout.

Suggested structure:

```text
Lorem

Style      Classic Lorem Ipsum  ›
Amount     3 paragraphs         ›

Copy
Regenerate

Open Lorem…
```

The exact arrangement may use standard menu rows rather than a custom card layout if that feels more native in implementation.

## Amount menu

```text
Sentences
  1 sentence
  2 sentences
  3 sentences
  4 sentences

Paragraphs
  1 paragraph
  2 paragraphs
  3 paragraphs
  4 paragraphs
  5 paragraphs
```

Use native section headers, separators and checkmarks.

Do not add:

- Custom amounts
- Sliders
- Steppers
- Explanatory footnotes
- Preview cards inside the menu

## Main window

Use standard macOS window chrome and a `NavigationSplitView`.

The window should feel closer to Notes or Font Book than a bespoke design tool.

Recommended traits:

- Sidebar width around the native default
- System background materials
- Standard toolbar
- Clear selection state
- Comfortable text editing area
- No oversized title treatment

## Liquid Glass

Use the system's current materials and toolbar treatments as provided by SwiftUI on macOS 26.

Do not simulate Liquid Glass with custom blur layers or manually painted highlights.

## Typography

Use system type styles.

- Window title: system title treatment
- Section labels: standard control labels
- Body copy: system body
- Secondary metadata: system secondary style

Do not bundle fonts.

## Iconography

Use SF Symbols where a symbol improves recognition.

Possible menu bar symbol directions:

- `text.alignleft`
- `paragraphsign`
- `text.quote`

Test at menu bar scale before choosing.

Chosen: `text.alignleft` for the menu bar item, after a round trip —
`text.alignleft`, then `paragraphsign`, then `text.word.spacing`, then back.
Every change was rendered at 18pt in light and dark before deciding; the
comparison sheets are in `dev-tools/reference`, and the reasoning is recorded as
decision D016.

Intended successor: `text.menu`, once macOS 27 is the minimum deployment target.
It is a 2026 symbol and returns nil on macOS 26, so it cannot be used yet.

The library's empty states still use `paragraphsign`.

## Motion

Use only platform-default transitions and feedback.

Copying is confirmed by a short system sound and by nothing on screen. The symbol
never changes, the item does not flash, and no toast, badge or overlay appears.
A flash of the item's selected state was built and then removed (D021): macOS
does not confirm a copy, and Lorem does not either.

This line previously described a checkmark swapped into the menu bar, and before
that offered two options that were never real: "briefly replace the Copy label"
is unreachable because the menu closes the moment the command is chosen, and
"a native transient confirmation" does not exist — macOS ships no public
affordance for it. Decision D019 records the whole trail.
