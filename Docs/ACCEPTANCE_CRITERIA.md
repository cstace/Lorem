# Acceptance Criteria

## Menu bar

- The app exposes a menu bar item whenever it is running.
- The primary menu opens without activating an unnecessary main window.
- Enabled styles are available from the style picker.
- The amount picker contains exactly 1–4 sentences and 1–5 paragraphs.
- There is no custom amount option.
- The previous style and amount survive relaunch.

## Generation

- Sentence selections return the requested number of sentences.
- Paragraph selections return the requested number of paragraphs.
- Paragraphs are separated by a blank line.
- Generated output is not empty.
- The generator avoids immediate duplicate sentences when the library contains sufficient alternatives.
- Generation requires no network access.

## Copy

- Copy writes newly generated text to the system clipboard.
- Copy stores the exact copied result as the last result.
- Copy Previous restores the exact last result without regeneration.
- Copy Previous is disabled before the first successful copy.
- Copy Previous carries the start of the stored text, so it cannot be mistaken for Copy New.
- Copy New and Copy Previous read identically in the primary and secondary menus.
- The app never reads unrelated clipboard contents.

## Library manager

- Bundled styles are visible and read-only.
- Bundled styles can be duplicated.
- Custom styles can be created, edited, renamed and deleted.
- Styles can be enabled or disabled.
- Disabled styles do not appear in the menu bar style picker.
- At least one style must remain enabled.

## Persistence

- Custom styles survive relaunch.
- A failed write does not corrupt the previous valid file.
- One malformed custom style does not prevent other valid styles from loading.
- Last copied text survives relaunch unless the product decision changes before release.

## Import and export

- Valid `.loremstyle` files import successfully.
- Invalid files produce a clear native error.
- Exported files can be imported into a clean installation.
- Identifier collisions are resolved without overwriting existing styles.

## Accessibility

- Every interactive control is keyboard accessible.
- Every icon-only control has an accessibility label.
- VoiceOver announces current style and amount.
- Focus order follows visual order.
- Copy feedback is announced without stealing focus.
- No essential information is conveyed by colour alone, as `SPEC.md` requires. This criterion was missing while the specification mandated it.

## Privacy and distribution

- The app contains no network entitlement.
- The app makes no network requests.
- The app contains no analytics or telemetry SDK.
- The project builds with App Sandbox enabled.
- Import and export use user-selected file permissions only.
