# Lorem Product Specification

## Summary

Lorem is a native macOS placeholder text generator that lives primarily in the menu bar.

It is designed for designers, developers and anyone who regularly needs temporary copy. The app provides a small set of locally bundled text styles and lets users create or amend their own libraries in the full app.

The product should feel calm, obvious and almost invisible.

## Product statement

Generate and copy useful placeholder text without opening a website, configuring a writing tool or leaving the current workflow.

## Principles

1. One clear purpose
2. Fast enough to become muscle memory
3. Entirely local
4. Native before novel
5. Minimal options in the menu bar
6. Editing belongs in the full app
7. No AI

## Primary experience

The menu bar menu contains:

- Current text style
- Current amount
- Copy New action
- Copy Previous action
- Open Lorem action

A menu, not a popover. The Human Interface Guidelines are explicit — "Display a
menu — not a popover — when people click your menu bar extra" — and this
document previously said popover, which would have licensed the opposite.

The app remembers the most recently selected style and amount.

### Style selection

The style menu lists enabled libraries, for example:

Present from first launch:

- Classic Lorem Ipsum
- Plain English
- Hipster
- Cheese
- Business Jargon
- Product Marketing
- Nature Documentary
- Estate Agent

Shipped inside the app but dormant until added from Settings:

- Pirate
- Wine Tasting Notes
- Sports Commentary
- Technical Documentation
- Legal Boilerplate
- Long-form Article

Optional styles are revealed, never downloaded. Lorem makes no network requests
(decision D014).

### Amount selection

The amount menu is grouped into two sections.

#### Sentences

- 1 sentence
- 2 sentences
- 3 sentences
- 4 sentences

#### Paragraphs

- 1 paragraph
- 2 paragraphs
- 3 paragraphs
- 4 paragraphs
- 5 paragraphs

There is no custom option, stepper or advanced amount control in v1.

Holding Option in either submenu turns each row into a command — "2 paragraphs"
becomes "Copy 2 paragraphs", "Hipster" becomes "Copy using Hipster" — which sets
the value and copies in one click (decision D020). Without the modifier the rows
only set the value, as they always have.

### Copy

Selecting Copy:

1. Generates fresh text using the active style and amount
2. Writes it to the system clipboard
3. Stores it as the most recently copied result
4. Plays a short system sound if the preference is on, and changes nothing on screen (decisions D019 and D021)

### Regenerate

There is no Regenerate command. Copy New generates on every press, so pressing
it twice is already a regenerate, and a second verb for identical behaviour
would only mislead (decision D010).

### Copy Previous

A secondary menu attached to the menu bar item should include:

- Copy Previous
- Open Lorem…
- Settings…
- Quit

Copy Previous also appears in the primary menu, directly below Copy New, and is
presented identically in both (decision D018).

Copy Previous places the exact previous result back on the clipboard without generating new text.

If no result has been copied yet, Copy Previous is disabled.

## Main application

The full application is a library manager, not the primary generation surface.

It allows users to:

- View bundled styles
- Enable or disable styles
- Create a custom style
- Duplicate an existing style
- Rename a custom style
- Edit custom text content
- Delete custom styles
- Import styles
- Export styles

Bundled styles are read-only. They may be duplicated into editable user styles.

## Suggested main window

Use a standard `NavigationSplitView`.

### Sidebar

Categories, not items (decision D022):

- All Styles
- Built-in
- My Styles

There is no category for hidden styles. Disabling one never moves it, exactly as
disabling a font in Font Book leaves it where it is.

### Style list

The middle column, titled with the selected category:

- The styles in that category
- Search
- Add button
- A lock marking any style that ships with the app, which cannot be edited
- A caption marking any style hidden from the menu bar
- Context menu for duplicate, export, hide and delete where applicable

### Detail view

For the selected style:

- Name
- Optional short description
- Editable source content for custom styles
- Read-only preview for bundled styles
- Enable or disable toggle
- Duplicate action for bundled styles

Avoid turning the window into a document editor with complex formatting controls.

## Settings

Keep settings minimal:

- Launch at login
- Play a sound after copying
- Default style
- Default amount
- Hide Settings and Quit unless Option is held (off by default, decision D013)
- Additional styles, to add or remove the optional set (decision D014)

Previous selection should generally take precedence after first use.

The font sentences are previewed in is chosen in the library window rather than
here, since it belongs to the window it affects (decision D015). Its typeface is
a toolbar menu; its size is a toolbar slider (decision D030).

## Text generation

All generation is local.

A style may use one of two v1 strategies:

1. A collection of complete sentences sampled and combined
2. A simple vocabulary and template-based generator

The initial implementation should favour complete sentence libraries because they are easier to curate and produce more predictable results.

### Paragraph rules

- Paragraphs contain a variable but bounded number of sentences
- Suggested default range: 3 to 6 sentences
- Separate paragraphs with a blank line
- Avoid immediate sentence repetition within a result where possible
- Preserve punctuation supplied by the library

## Persistence

Store:

- User preferences in `AppStorage` or `UserDefaults`
- User-created styles in Application Support
- Last copied text locally
- Bundled styles in app resources

Use an atomic write strategy for user-created style files.

## Import and export

Use a simple, documented JSON format.

Recommended extension:

`loremstyle`

The exported file should contain:

- Format version
- Stable identifier
- Name
- Description
- Sentence collection
- Optional metadata

Imported files must be validated before being added.

## Accessibility

- Full keyboard navigation
- VoiceOver labels and hints
- Sufficient contrast
- Reduce Motion respected
- Native focus behaviour
- No essential information conveyed by colour alone

## Privacy

Lorem:

- Makes no network requests
- Collects no analytics
- Contains no account system
- Does not inspect clipboard contents
- Writes only generated text to the clipboard when requested

## Distribution

The v1 architecture must remain compatible with Mac App Store sandboxing.

Expected entitlements:

- App Sandbox
- User-selected file read/write for import and export

No networking entitlement is required.

## Out of scope

- AI generation
- Cloud sync
- iOS companion app
- Clipboard history beyond the single last result
- Rich text generation
- Markdown generation
- Character or word count modes
- Custom amount controls
- Browser extensions
- Team libraries
- Marketplace
