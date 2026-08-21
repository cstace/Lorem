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

## D013: Quit is visible by default

Settings and Quit appear in the menu bar menu without a modifier. A preference hides them behind the Option key for anyone who prefers a shorter menu, and it persists.

Reason:

They were originally hidden by default. Lorem has no Dock icon, so someone who did not know the gesture had no way to quit the app at all. Apple's own Option-reveal menus add diagnostic extras behind the modifier; they never hide the way out.

Consequence:

The modifier-polling timer only runs when something is actually hidden, so the default configuration has no timer while the menu is open.

## D014: Optional styles ship dormant

Fourteen styles ship inside the app. Eight are present from first launch and six stay out of the library until added from Settings.

Reason:

Every style in the picker lengthens the menu that exists to be fast, which is the same concern behind D003 fixing the amount presets. Shipping the rest dormant keeps the default menu short while putting the others one click away.

Consequence:

"Install" means reveal, not fetch — nothing is downloaded and no network entitlement is needed. An installed optional style is still a bundled style: read-only, duplicable and not deletable (D006). Removing one deletes nothing, and a style disabled before removal returns disabled.

## D030: The preview size is dragged, not chosen

The library window's toolbar carries a typeface menu and, beside it, a slider running from 9 to 36 points with a small A at one end and a large one at the other. The three named presets are gone.

Reason:

Font Book, which this window has followed in every other respect, splits the two: the typeface is picked from a control and the size is dragged. Sizes buried in a menu meant opening it, reading three words, choosing one, and finding out afterwards whether the result was readable — where a slider shows the answer while the hand is still moving.

Three presets were also a smaller decision than it looked. Small, Medium and Large were 11, 13 and 16 points, which is a narrow band around the body size; someone who wants a specimen large enough to read across a desk had no way to ask for it.

Consequence:

The stored value is a point size rather than a named case, clamped to the range on the way in and out, so a preferences file edited by hand cannot produce a window that renders sentences at 400 points or at nothing. An absent value reads as the default rather than the zero `double(forKey:)` would otherwise return.

D015 stands otherwise: this is display only, the faces are still the system's own three designs, and nothing is bundled. It amends only the part of D015 that named three sizes.

## D015: The preview font is display only

The library window chooses how sentences are displayed: sans serif, serif or monospaced, at one of three sizes. It changes nothing about generated text.

All three come from the system font's own designs — SF Pro, New York and SF Mono — so nothing is bundled, nothing is an optional install, and every option renders on every Mac.

Reason:

Generated text reaches the clipboard as plain text and carries no font, so this is about reading libraries comfortably rather than about output. The control lives in the library window rather than Settings because it belongs to the window it affects, and the editor's text area keeps the system font since composing and reading are different jobs.

Supersedes a version that offered Safari Reader's full curation — nine typefaces and four colourways. It worked, but it was more apparatus than a small utility needs, and several of those faces are optional installs whose absence had to be handled. Bundling them was never an option: Athelas, Iowan Old Style and Seravek are licensed by Apple for use as installed system fonts, Georgia and Times New Roman are Microsoft's and Palatino is Linotype's, so none may be redistributed inside a third-party app — and `Docs/DESIGN_SYSTEM.md` forbids bundling fonts regardless.

## D016: The menu bar symbol is `text.alignleft`

`text.alignleft` for the menu bar item. `paragraphsign` remains in the library's empty states.

Reason:

`Docs/DESIGN_SYSTEM.md` requires the candidates to be compared at menu bar scale before choosing. Five were rendered at 18pt in light and dark; the sheet is in `dev-tools/reference`. The pilcrow is unmistakable at that size and means paragraphs, which is what the amount picker deals in. `text.alignleft`, the original choice, reads as a text-alignment control of the sort the system itself uses.

## D017: The detail pane is content; metadata lives in an inspector

The library window is a source list, a content pane and an inspector. The pane holds only the style's name, description and sentences; name, description, menu bar visibility, kind and count live in an inspector behind the toolbar toggle.

Reason:

Two layouts meant the window changed shape as the selection moved down the sidebar, which Font Book and System Settings never do. Built-in styles also had no enable control in the detail view at all, reachable only from a context menu that the keyboard could not open.

An earlier version of this decision put all of it in one grouped `Form`. That was wrong in a way worth recording: a grouped form is the idiom of System Settings and of inspectors, and using it as the primary content pane of a source-list window mixed two idioms that never meet in a shipping Apple app. The window read as a settings sheet with prose in it, and it led with a preference rather than with the thing the style is.

Font Book solves the identical problem — a list of items and a specimen to display — the same way: the specimen fills the pane, rendering options sit in the toolbar, and the item's details are behind the inspector.

Consequence:

Geometry is identical for built-in and custom styles, so the window does not change shape as the selection moves; only editability differs. The colourway themes the whole pane rather than a block inside it, as Safari Reader does. The toolbar carries only what belongs to the window — New Style, the preview menu and the inspector toggle — since Import, Export and Duplicate are menu commands with shortcuts. The sidebar sections by kind rather than by enabled state, because sectioning by state makes a row jump the moment its toggle flips.

## D018: Copy New and Copy Previous, with the stored text shown

The two clipboard commands are named `Copy New` and `Copy Previous`. Copy Previous carries a one-line preview of the stored text as its menu item subtitle, and appears in both the primary and the secondary menu, presented identically in each.

Reason:

They were `Copy` and `Copy Again`, adjacent, differing by one appended word. Nothing on screen said that one generates and the other does not, and the difference only becomes visible on the second press. Someone reading the menu had to already know the answer. The parallel pair puts the distinction in the same slot in both labels, so the eye lands on the word that differs rather than on an "Again" that reads as emphasis.

The subtitle does the rest by showing rather than telling: a row carrying the opening words of text copied earlier is self-evidently not a second way to generate. `NSMenuItem.subtitle` is available from macOS 14.4 and renders from macOS 15; Lorem targets macOS 26.

An earlier form of this decision put the subtitle only in the secondary menu, so that a secondary click became a more informative version of the primary one. That was rejected. The two rows are adjacent only in the primary menu, so the split withheld the clarification from the menu that has the ambiguity and gave it to the one that does not. It also invents an idiom: macOS contextual menus are subsets of what is already available, never richer twins, and a command that reads one way in one menu and another elsewhere is two commands as far as the reader is concerned.

Consequence:

Keeping Copy Previous in the primary menu is a deliberate departure from `SPEC.md`, which listed it only under the secondary menu; the specification has been updated to match rather than left to drift. `D005` describes the same stored result under its old name. The subtitle is truncated to roughly forty characters at a word boundary and collapsed to a single line, so a five-paragraph result cannot widen the menu, and it is left absent rather than blank while there is nothing to restore, because a disabled row with an empty second line reads as a rendering fault.

### Amendment, August 2026

The menu bar symbol is now `text.word.spacing`. The pilcrow was compared against it at 18pt in light and dark first, on the same terms as the original five; the sheet is `Menu Bar Symbol Pilcrow Versus Word Spacing.png` in `dev-tools/reference`.

Reason:

Owner preference. `text.word.spacing` reads as a block of text rather than a typographic mark, which is closer to what the app produces.

Worth recording against it, since the original decision turned on exactly this point: at menu bar size it has the same family resemblance to a text-formatting control that got `text.alignleft` rejected. That objection was heard and overruled, rather than missed.

The library's empty states keep `paragraphsign`, so the two are no longer the same symbol.

### Second amendment, August 2026

The menu bar symbol is `text.alignleft`, which is where this decision started before the pilcrow replaced it.

Reason:

Owner preference again, after `text.word.spacing` was lived with and did not settle. This reverses the original objection recorded above — that `text.alignleft` reads as a text-alignment control of the sort the system itself uses. That objection stands as a description of the symbol; it simply lost to preference on a second look, which is a legitimate way for a taste question to end.

The actual target is `text.menu`: three lines of decreasing length, which reads as a menu of text rather than as an alignment control, and answers the original objection outright. It cannot be used yet. SF Symbols records it as a 2026 symbol, and 2026 maps to macOS 27.0, so `NSImage(systemSymbolName:)` returns nil on macOS 26 and the status item would have no image at all. It is absent from `/System/Library/CoreServices/CoreGlyphs.bundle` on 26.5.2 for the same reason.

Consequence:

Switch to `text.menu` when macOS 27 becomes the minimum deployment target. Adopting it early behind an availability check was considered and rejected: `AGENTS.md` rules out speculative architecture, and until 27 ships every user would see the fallback anyway, so the second code path would buy nothing.

## D019: Copying is confirmed by a sound, and by nothing on screen

Copying plays a short system sound — `NSSound(named:)`, so nothing is bundled — behind the `playsCopySound` preference, which defaults to on. The menu bar symbol does not change. The VoiceOver announcement is posted separately and unconditionally, so switching the sound off never takes the spoken feedback with it.

Reason:

The menu bar symbol used to swap to a checkmark for a second. Research into what macOS expects here found that Apple documents nothing about feedback in a menu bar extra at all, and ships no transient-confirmation affordance to use instead: the system HUD is private, HUD-style panels are a window style rather than a confirmation, notifications are for information arriving independently of what someone is doing, Live Activities are not available on macOS, and haptics require a Force Touch trackpad.

The one relevant thing the Human Interface Guidelines do say cuts against a visual confirmation: "because people typically expect their action or task to succeed, they only need to know when it doesn't", with an Apple Pay transaction offered as the example of an action significant enough to confirm. A clipboard write is not that.

A sound is different, and has the first-party precedent the checkmark never had. macOS marks discrete completed actions with sound routinely — sending mail, taking a screenshot, emptying the trash — even though it does not mark them in the menu bar. The confirmation moved to the channel the platform actually uses for this, and left the channel it does not.

The complaint that started it was concrete: the status item is `variableLength`, so a 16pt symbol swapping for a 14pt checkmark changed the item's width and slid every icon to its left across and back again. That was first fixed by padding both symbols onto one canvas. Removing the swap removes the problem outright, and the padding machinery went with it.

Consequence:

An earlier version of this decision kept the checkmark and recorded it as a deliberate departure from an undocumented area. That is superseded. Nothing on screen now reports a copy, which is the documented macOS default; the sound is the only addition. The preference is the hedge for anyone who works in silence, and `SystemSoundService.soundName` is the one place the sound is chosen.

Tested, not assumed: the sound does **not** trigger "Flash the screen when an alert sound occurs". That setting hooks the system alert path — `NSBeep()` — and `NSSound` has no notion of being an alert, so playback never reaches it. Checked on a Mac with the setting already switched on: copying makes the sound and the screen does not flash.

This matters because it was the argument for the sound covering people who cannot hear it, and it does not. After removing the checkmark, nobody gets a visual confirmation of a copy. No public API exposes the flash preference either — AppKit vends five `accessibilityDisplayShould…` properties and none concerns audio — so the app cannot detect the need and adapt.

Accepted deliberately. Silent success is the documented macOS default for everyone, not a concession: the Guidelines' "they only need to know when it doesn't" is not qualified by whether someone can hear. A copy is verifiable by pasting, missing it costs nothing, and VoiceOver users still get the announcement. Reaching the flash would mean calling `NSBeep()`, which plays whatever alert sound the user has chosen — the sound their Mac makes when something is wrong — on every successful copy, which misuses the alert channel rather than serving anybody.

Not established: whether the announcement reaches VoiceOver from an accessory app with no main window, on both the menu and secondary-click paths, and whether `.high` priority interrupts speech. Apple documents neither. Both want a pass with VoiceOver actually running.

## D020: Option turns a choice into a command

Holding Option in the Style or Amount submenu replaces every row with an imperative twin — `2 paragraphs` becomes `Copy 2 paragraphs`, `Hipster` becomes `Copy using Hipster` — which sets the value and copies in one click.

Reason:

Changing the amount closed the menu without copying, so getting three paragraphs meant opening the menu, choosing, watching it close, opening it again and pressing Copy New. The second trip was pure overhead: the only reason to change the amount is to copy that amount.

Copying on the plain click was rejected. Those rows carry checkmarks, persist across launches and have a default in Settings, so they are settings, and a setting that silently overwrites the clipboard is the same hazard already recorded against acting on a secondary click — someone opening the submenu to see what is currently set would lose their clipboard for looking. Apple's own selection rows behave the same way: Finder's Sort By, text encoding menus and input pickers set, they do not act.

The modifier resolves it without choosing. Alternate menu items are a first-class macOS idiom — Close Window becomes Close All Windows under Option — and `NSMenuItem.isAlternate` is AppKit's own mechanism for it, so the swap needs no polling timer, unlike the Option-revealed Settings and Quit rows in D013, which appear and disappear rather than replacing a sibling. The plain path is untouched, so nothing became less safe and nothing became unreachable.

Verified rather than assumed: every documented example of `isAlternate` pairs it with a real keyboard shortcut, and these rows have none. A standalone probe confirmed that alternates with empty key equivalents do swap correctly inside a submenu on macOS 26; the captures are `Alternates Plain.png` and `Alternates With Option.png` in `dev-tools/reference`, and the probe is kept as `dev-tools/scripts/alternate-item-probe.swift`.

Consequence:

The alternates carry no checkmark. A tick means "this is the current setting" and these rows are commands, so a ticked `Copy 2 paragraphs` would read as the command being switched on. Nothing is lost by leaving it off: the parent row still reads `Amount: 2 paragraphs` and does not change with the modifier.

They also set the value rather than copying at it transiently, so the remembered selection can never disagree with what was just put on the clipboard.

The submenu widens slightly while Option is held, since the imperative titles are longer. Apple's own alternates do the same.

## D021: The flash is removed; a copy is confirmed by sound alone

Copying plays a short system sound and changes nothing on screen. An earlier version of this decision added a brief flash of the status item's selected state; it is gone.

Reason:

The flash existed to close the gap D019 identified — the sound is inaudible to some people, and the screen flash accessibility setting does not fire for `NSSound`, so without it nobody gets a visual confirmation. It worked, and it was removed anyway, deliberately and with that cost understood.

The case for removing it is the one the research already established: macOS does not confirm a copy. The Human Interface Guidelines reserve confirmation for actions significant enough that succeeding is worth reporting, and offer an Apple Pay transaction as the example. Silent success is the default for everyone, not a concession made to any group — the guidance is not qualified by whether a person can hear. A copy is verifiable by pasting and costs nothing to miss.

So the accessibility argument for the flash is real but does not survive contact with the fact that the platform gives sighted hearing users nothing either. Adding a visual confirmation would have meant Lorem confirming copies more loudly than macOS does, in order to reach parity with a baseline that macOS itself does not provide.

Consequence:

The gap D019 records stays open by choice: nobody now receives a visual confirmation of a copy. The VoiceOver announcement is unaffected and remains outside the sound preference.

The work is not wasted. `dev-tools` keeps the finding that a status item flash raised synchronously never appears, because the menu's own teardown clears the highlight — a trap worth knowing whatever the app ends up doing.

## D022: The sidebar holds categories; the styles moved to their own column

The library window is four panes: categories, the styles in the selected category, the specimen, and the inspector. The categories are All Styles, Built-in and My Styles. The window no longer prints "Lorem" inside itself.

Reason:

D017 named Font Book as the model and then followed it only partly. Font Book's first column holds collections and its second holds the fonts in the chosen collection; Lorem put the styles themselves in the first column and expressed kind as section headers inside that list. Apple's own source-list samples do the same as Font Book — the Fruta sample has Menu and Favorites in the sidebar with the smoothies alongside, and the recipe sample has Dessert, Pancake, Salad and Sandwich.

Printing the app's name inside the window was the second half of the mistake. No first-party app does it: where Lorem wrote "Lorem", the samples write the name of the selected category. The app's name belongs in the title bar, which already carries it.

So this supersedes D017's column layout, though not its reasoning. Everything D017 established about the *content* pane holds unchanged: the specimen fills it, metadata lives in the inspector, and geometry stays identical for built-in and custom styles so the window does not change shape as the selection moves.

Consequence:

No category for hidden styles, for the reason D017 gives about sectioning by state — a row that changes category the moment its own toggle flips jumps under the user's hand, and it would now leave the column entirely. Font Book behaves the same way: disabling a font does not move it. The "Hidden" caption stays on the row.

Search and the New Style button moved from the sidebar to the style list, since both act on the list rather than on the categories.

### Amendment: no per-row marker for built-in versus custom — reversed, see D029

Considered and declined at the time, then reversed once Font Book was actually looked at. The reasoning below is kept because it was sound on the evidence available, and because how it failed is worth remembering: it argued from documented silence, and a screenshot beat it. A row shows a style's name, and a caption only when the style is hidden from the menu bar.

The reasoning D022 gives — that the category column carries kind — is only true in Built-in and My Styles. In All Styles the two are interleaved alphabetically and the category carries nothing, which is a real hole in the argument above and the reason this came up.

Declined anyway, because Apple documents no guidance on this at all and its own apps carry the distinction by grouping rather than by marking rows. Finder's Favourites mixes default and user-added entries with nothing to tell them apart; Font Book's All Fonts does the same with system and user-installed fonts. Where Apple does mark a row it marks the kind of thing it is, as the gear does on a smart collection, or its state, as dimming does on a deactivated font — never who made it.

The distinction is also not actually absent. The inspector states Kind, VoiceOver appends "built-in" or "custom" to every row label in every category, and the consequence of being built-in appears where someone would act on it: no Rename in the context menu, and no Edit Sentences button. Font Book behaves the same way — system fonts cannot be removed, and nothing says so until you try.

If it ever proves annoying, the fallback is a trailing "Built-in" caption on built-in rows only, matching the existing "Hidden" treatment; Apple's own `badge(_:)` sample is `badge(server.isDefault ? "Default" : nil)`, so the conditional trailing label has first-party precedent even though marking provenance does not. That would be a second annotation on a row `SPEC.md` authorises only one of, so it needs a specification amendment rather than a quiet addition. Nobody has yet looked at what a row reading "Built-in" and "Hidden" together does to the eye.

Selecting a style that the current category does not contain — after creating one, importing one, or an Export command aimed elsewhere — switches the category to reveal it, rather than leaving the selection invisible.

The window's title now follows the selected category rather than staying "Lorem", which is a side effect of titling the column that way. Not yet decided whether to pin it.

## D023: Prose sits under its label, not in the value column

In the inspector, Description is laid out with its label above and the text beneath it, full width and left-aligned. Name, Kind and Sentences keep the ordinary form layout, with the value on the right.

Reason:

A form's right-hand column is for short, scannable values. The clean right edge is the whole point of it — the eye runs down a column of states and counts. Prose wrapped into that column produces a ragged *left* edge instead, and reading starts from the left, so every line begins somewhere different. It read as a rendering fault rather than as a layout.

Apple's own apps split the same way. Get Info keeps its comments field full width and left-aligned; System Settings gives explanatory text its own row rather than squeezing it into the value column, and reserves the right column for things like "On", "Automatic" or a number. So this is not a departure from the form idiom, it is the part of the idiom that governs length.

Recorded as observed behaviour, not as documentation. Apple describes neither layout anywhere: the macOS User Guide's Get Info page says only how to open the window, and there is no Human Interface Guidelines page for Get Info or for inspectors at all. The conclusion stands; the citation is to what Apple ships, not to what Apple says.

Consequence:

Both the editable and read-only forms stack, even though only the read-only one wrapped badly. D017 requires the inspector to hold its geometry as the selection moves between built-in and custom styles, and laying the two out differently would make the window change shape exactly as it used to.

The editable field grows on a vertical axis, up to six lines, so a longer description grows downward rather than scrolling sideways inside one line.

### Amendment: Name is laid out the same way

Name stacks too. It was a bordered field squeezed into the right-hand value column, which looked cramped and wrong beside a full-width Description.

Finder's Get Info settles the pattern, and the screenshot that settled it is `Finder Get Info.png` in `dev-tools/reference`. Get Info puts **no** editable text in the value column: Name & Extension and Comments are full-width bordered fields beneath their headings, while Kind, Size, Where, Created and Modified use the label-and-value column. So the column is for values that are read, and text that can be typed into gets the width.

Both fields now go through one builder, so they cannot drift apart again, and both forms stack for the reason already recorded — D017 requires the inspector to hold its geometry as the selection moves.

## D024: Styles are renamed, sorted and imported from the window they live in

A custom style can be renamed in place in the style list, by the context menu's Rename or by pressing Return. The list is sorted alphabetically. The toolbar's plus is a menu offering New Style and Import…, and Import and Export moved from the Style menu to File.

Reason:

Each of these was a route that existed but could not be found from the window.

Renaming was only possible in the inspector, where the name sits in a form row that reads as a value rather than as something you can type into. Renaming in the list is the macOS answer — Finder and Font Book both do it — and `RenameButton` with `renameAction` is the framework's own support for it. Return does the same thing, as in Finder, so the keyboard has a route as `Docs/ACCEPTANCE_CRITERIA.md` requires.

The list took the model's order, which puts built-in styles first and appends new ones at the end, so a style created or imported while All Styles was showing landed at the bottom rather than under its own initial. Now that the category column carries kind, nothing is left for a kind-first order to express, so the list is plainly alphabetical by `localizedStandardCompare` — the Finder comparison, which puts "Style 2" before "Style 10".

Import and Export were real commands with real shortcuts, sitting in a Style menu that only exists while the window is frontmost. macOS keeps these in File — Photos, Contacts and Font Book all do — and SwiftUI has an `importExport` command placement for it. The plus button became a menu for the same reason Font Book's is one: adding a style from a file is the other half of adding a style, and nobody staring at this window goes hunting through the menu bar for it.

Consequence:

An empty rename is treated as a cancel rather than as a rename to nothing, since a style with no name would be an unreachable blank row. Clicking away commits rather than discarding: the typing was deliberate and there is no undo for losing it.

Built-in styles have no Rename in their context menu at all, rather than a disabled one — they are read-only by D006, and offering the command would imply otherwise.

That is a deliberate departure from documented guidance, recorded here rather than left to be discovered. The Guidelines say the opposite: "Show people when a menu item is unavailable. An unavailable menu item often appears dimmed and doesn't respond to interactions. If all of a menu's items are unavailable, the menu itself needs to remain available so people can open it and learn about the commands it contains." Apple's reason is discoverability — a dimmed item teaches that the command exists. Lorem's reason is that a dimmed Rename on a style that can never be renamed teaches nothing except that it can't be renamed, which the absence of the item says without occupying a row. Worth revisiting if the omission ever confuses anybody, since the documentation is against it.

## D025: A custom style is read before it is edited

Every style shows the same specimen, in the chosen preview typeface, with the same spacing. A custom style adds an Edit Sentences button in the footer, which swaps the specimen for the editor until Done.

Reason:

Custom styles sat in an open `TextEditor` permanently. That made the pane they appeared in a different pane: system font instead of the chosen typeface, no spacing between sentences, and the toolbar's font control silently doing nothing for exactly the styles the user had written themselves. Selecting between a built-in style and a custom one changed the window's character completely, which is what D017 exists to prevent — it promises the two are identical but for editability.

That promise only holds if editing is a mode rather than a separate view. Font Book behaves this way: the specimen is for reading, and nothing is typed into it.

D015 is unaffected and still applies. Composing keeps the system font, because the preview typeface is for reading libraries rather than writing them — but that now governs the editor rather than governing every custom style permanently.

Consequence:

Leaving a style leaves its editor, so the next selection is never presented mid-edit.

### Amendment: the footer states a count, not a restriction

The footer reads "14 sentences." for every style. The Edit Sentences button appears only where there is something to edit. A built-in style no longer explains that it can't be edited or that duplicating is the way round it.

Apple states restrictions of exactly this kind in its user guides rather than on screen. Font Book's guide says system fonts can't be removed or deactivated; Preview's says a locked document can be changed only by "creating a duplicate of the document and editing the duplicate" — almost word for word what Lorem was printing, written by Apple, in the documentation and not in the window.

The locked-document idiom points the same way. `NSDocument.checkAutosavingSafety()` produces its Duplicate, Cancel and Unlock recovery options **when the user tries to change a locked document**, not in advance. macOS offers the remedy at the moment it is wanted; it does not narrate it beforehand. None of that machinery exists outside `NSDocument`, so it can be imitated but not obtained.

Two Guidelines lines finish it: "check each word to be sure it needs to be there", and help should be "easy for people to dismiss or avoid… if they don't need it". The sentence was permanent, and at 77 characters it exceeded the 60 to 75 Apple sets even for a tooltip, which at least appears only on hover.

Nothing is lost that is not said elsewhere. Kind is in the inspector, every row's accessibility label already carries "built-in" or "custom", and Duplicate is in the Style menu with a shortcut and in the context menu. The footer keeps the same height in both cases, so D017's geometry holds.

Recorded honestly: this rests on what Apple ships and on a brevity rule, not on a page saying "don't explain restrictions in a content pane". There is no such page. There is no Guidelines page for detail panes or inspectors at all.

The footer reserves the Edit button's space when there is no button to show. Removing the sentence removed the thing that had been holding the row's height for a built-in style, so the pane started changing height as the selection moved — the exact fault D017 exists to prevent, reintroduced by the change meant to respect it. A hidden copy of the real button holds the space rather than a fixed height, so it stays correct if the title, the font or the control size changes.

Saving is gated on having edited. Before, the pane committed on disappear whether or not anything had changed, rewriting the file every time a style was merely looked at. It also committed when the selection changed, at which point the bound style is already the new one — so it would have written the previous style's sentences into the newly selected style. Neither was reachable in practice, because the pane is rebuilt per style, but both were waiting for the first refactor that removed the `.id()`.

## D026: The editable field keeps its own appearance

The inspector's editable name and description render at their default appearance. Only the read-only branch uses the secondary label colour. An earlier version of this decision forced the editable description grey to match, and that was wrong.

Reason:

The reversal rests on documentation rather than taste. Apple's macOS forms segment in WWDC22 session 10052 says that inside a grouped form, "since the form itself provides a lot of visual structure, other controls adapt to this context with a lighter-weight visual appearance, and reveal more prominent control backings on rollover". The borderless field is the platform's intended appearance, and the backing returns on rollover — so the signal was never missing, only hover-gated. What looked like an arbitrary difference between a built-in style and a custom one was the form doing its job.

The Human Interface Guidelines' Color page then rules the change out directly: "Avoid redefining the semantic meanings of dynamic system colors … use dynamic system colors as intended." `secondaryLabelColor` is documented for "subheads or additional information". A style's own name and description, in the inspector whose entire purpose is that style's identity, are the primary content of their rows. Painting them secondary used a system colour against its documented meaning.

The reservation recorded against the previous version was also aimed at the wrong grey. Secondary is not the disabled colour: Apple documents `tertiaryLabelColor` for "text that describes an unavailable item" and `disabledControlTextColor` for "text on disabled controls".

Consequence:

Editability is now carried by the control backing on rollover, the focus ring, and the I-beam pointer, none of which are colour. At rest with the pointer elsewhere, colour is the only difference — which is a real cost, accepted because System Settings has the same property and because the alternatives are worse.

### Amendment: the rollover backing does not exist on macOS 26

Verified rather than assumed. A throwaway grouped form holding a read-only `LabeledContent` and three text field styles was built, hovered and captured; the images are `Form At Rest.png` and `Form Hovering Automatic.png` in `dev-tools/reference`, and the probe is `dev-tools/scripts/grouped-form-probe.swift`.

At rest, a read-only value renders in secondary grey and an editable field renders in primary black, with no border on either. `.automatic` and `.plain` are indistinguishable. Only `.roundedBorder` draws a field. On rollover, nothing changes at all — the two captures are identical.

So the behaviour WWDC22 describes is Ventura's and is gone under Liquid Glass, and the platform's only remaining at-rest signal for an editable field in a grouped form is the colour of its text. That fails `SPEC.md`'s requirement that no essential information is carried by colour alone, which is now also an acceptance criterion.

The editable name and description therefore use `.textFieldStyle(.roundedBorder)`. This is not decoration added over the platform's judgement; it restores a signal the platform used to provide and no longer does. Everything else in D026 stands: the text keeps its own colour, and the read-only branch keeps the secondary grey that is documented for it.

`.roundedBorder` is deprecated at macOS 27 in favour of `.bordered` with `.textInputBorderShape(.roundedRectangle)`, which is beta-only and unavailable to a macOS 26 target. Switch when 27 becomes the minimum, alongside the `text.menu` symbol change recorded in D016.

Still unmeasured: the contrast ratio of `secondaryLabelColor` at 13pt over a grouped form row. Apple forbids hard-coding the values and publishes no figure, so it needs Accessibility Inspector rather than reasoning.

Still open as the fallback: give the inspector what D025 gave the specimen — read by default, explicit edit action — which answers the colour-alone question outright. Ranked below this only because no shipping Apple inspector works that way. Xcode, Pages and Get Info all put live fields in the panel.

## D027: The specimen pane's heading carries weight, not size

The style name is `.headline`; its description is `.callout` in the secondary label colour. They were `.title3` and `.subheadline`.

Reason:

The heading did not read as a heading, and the metrics say why. On macOS, Title 3 is 15pt **Regular** against a 13pt body, so it was distinguished from ordinary text by two points of size and no weight whatever. The specimen below it is set at 11, 13 or 16pt by the preview control (D015) — so at the large size the content was a point *larger* than the heading above it, in a serif with a generous x-height, against one short line of SF Pro Regular. The hierarchy inverted, literally rather than perceptually.

Headline is the one style the Human Interface Guidelines assign a role to: it "assigns a font size and weight that help distinguish a heading from surrounding content". At 13pt Bold it moves the contrast from size onto weight, which is the axis that survives the reader rescaling the specimen. No fixed size can win that contest, since the preview can always be turned up; weight does not enter it.

Subheadline was worse than it sounds. The name suggests the line beneath a heading, and on iOS the metrics agree, but on macOS it is 11pt — the third smallest style in the scale, one point above the documented 10pt minimum — and it was carrying the pane's only explanatory prose in reduced-contrast grey. It was also a point smaller than the sentence-count footer below it, which was backwards on any reading.

The secondary colour stays: the Guidelines document `secondaryLabelColor` for "a subheading or supplemental text", which is exactly this.

Consequence:

macOS does not support Dynamic Type, so a semantic style here is a fixed-size choice rather than a scaling one. Semantic styles are still right — `Docs/DESIGN_SYSTEM.md` requires them and they match the system's control metrics — but the choice has to be judged as a choice of size and weight, not deferred to the framework.

`accessibilityHeading(.h1)` joins the existing header trait, so the VoiceOver rotor's Headings list can filter by level.

Settled, by looking at Font Book. Selecting a family shows its name at the top of the content pane with "18 styles" beneath it, and the inspector alongside repeats the name with the style under it. So Apple's closest analogue restates the item's name in the pane **and** in the inspector at the same time, exactly as Lorem does. The header stays, and the earlier worry that three appearances was one too many does not survive the comparison. The screenshot is `Font Book Family Selected.png` in `dev-tools/reference`.

Superseded question, left for the record: whether a detail pane should restate the selected item's name at all. Lorem shows it three times at once — the selected row, this heading, and the inspector's Name field — which D017 authorises deliberately. Apple documents nothing about detail-pane headers, and its guidance on split views assigns orientation to the selection highlight rather than to a restated title. Removing the heading is a live alternative; it was not taken because the description would then have no always-visible home, the inspector being closable. Font Book's treatment of the family name above its own rescalable specimen would settle it, and nobody has looked.

## D028: The amount submenu's groups are divided by their headers alone

The separator between Sentences and Paragraphs is removed. The two `NSMenuItem.sectionHeader` items divide the groups on their own.

Reason:

It was added on the strength of the Apple menu's Recent Items submenu, which separates Applications, Documents and Servers with rules. That precedent does not transfer: Recent Items predates `sectionHeader` and draws its group titles as disabled items, so the rule is doing the work the header now does. Apple's own menus that use real section headers — the Wi-Fi extra's Known Networks and Other Networks among them — carry no separator between them.

On screen the pair read as double-spaced, which is what a header plus a rule amounts to: the same break drawn twice.

Consequence:

`Docs/DESIGN_SYSTEM.md` sanctions "native section headers, separators and checkmarks", which remains true — separators are still right between groups that have no headers, as they are in the primary menu between the pickers, the copy commands and Open Lorem.

## D029: Built-in styles carry a lock

A style that ships with the app is marked "Read-only", with a `lock.fill` symbol, in the specimen pane's footer — on the right, where an editable style shows its Edit Sentences button. The sidebar's Built-in category carries the outlined `lock`.

Reason:

This reverses the amendment to D022, which declined a per-row marker on the grounds that Apple carries provenance by grouping and never marks rows. That conclusion came from research that could find no first-party example — reasoning from documented silence, and reasoning wrongly. Font Book badges system fonts with a padlock, in the grid, in the app this project has treated as its model all along. Nobody had opened it and looked.

The distinction the research drew still holds, and is what makes the lock right rather than a change of mind about markers in general. Apple marks a row's *state*, not who created it. A lock does not say "Apple wrote this font"; it says "you cannot change this one". Lorem's built-in styles are read-only by D006, so the lock reports the same fact about the same kind of thing.

It also answers the accessibility criterion added this session on its own terms: a lock is a shape, so the information is not carried by colour alone.

Consequence:

`SPEC.md` authorised exactly one row annotation and now lists two, so the specification is amended rather than left to drift, as D018 set the precedent for.

It appears on all fourteen bundled styles, including the six optional ones once installed. Installing an optional style reveals it rather than creating it (D014), so it is exactly as read-only as the eight that are present from the start, and marking only some of them would draw a line the app does not actually have.

Nothing changes for VoiceOver: the row's accessibility label has said "built-in" or "custom" since D022, so the symbol is decorative and hidden from it rather than announced twice.

One mark, not fourteen. The lock began on every row of the list, as Font Book badges every system font in its grid, and it was tried both permanently and on hover. Permanently it read as noise — twelve of the fourteen styles ship with the app, so the mark was on almost every line and distinguished almost nothing. On hover it could not be read at a glance at all, which defeats the purpose of a mark.

Moving it to the footer puts it where the answer is wanted: the pane showing the style, opposite the sentence count, in the position an editable style fills with its Edit button. The two states now occupy the same place and say the opposite thing.

The word does the work and the symbol makes it recognisable. Finder marks a locked file with a padlock and macOS says "Locked"; there is no distinct read-only symbol in SF Symbols, so a lock alone would be a glyph to decode. "Read-only" is what the state is called.

Worth noticing about the shape of the thing: "remove" means two different things in this app and neither is deletion. The eight styles present from first launch cannot be removed at all; the six optional ones can be removed from Settings, but that only hides them and a removed style returns with its enabled state intact. The lock reports read-only-ness, which is true of all fourteen, and says nothing about removability, which differs.

## D031: The inspector discloses, and stops holding a Name field

The inspector is a header carrying the style's name and kind, the Show in menu bar toggle, and two disclosure groups — Description, open by default, and Details, shut. The Name field is gone.

Reason:

Font Book's inspector is the model, as the rest of this window has been: the family name and its style count at the top, then sections that disclose — Description, Language Support, Identifiers, Usage, Details — each opening onto label and value pairs. Lorem's panel was a flat form of five rows, which is the System Settings idiom rather than the inspector one.

Dropping the Name field is the part worth explaining. It was there because the inspector was once the only way to rename a style. D024 moved renaming into the list, where Finder and Font Book put it, and left this field doing the same job twice — in the place where it had been complained about for not looking editable. The header now shows the name the way Font Book shows a family name, and renaming happens on the row.

Consequence:

That also settles, by removing it, the problem D026 recorded and could not resolve: the inspector had two editable fields whose editability was carried by a colour, then by a border, and never quite read right. One field remains, behind a disclosure that names it.

The toggle stays out of the disclosures. It is the only live control in the panel and the reason to open it; hiding the reason behind a chevron would be the wrong economy.

Not a grouped `Form`. That was the first attempt and it was wrong in a way worth recording: a grouped form draws every section as a rounded card, which is the System Settings idiom, so the panel read as a stack of tiles rather than as an inspector. Font Book's sections are flat, divided by hairlines, each headed by a bold title with the chevron at the *trailing* edge — where `DisclosureGroup` puts its chevron on the leading edge and offers no way to move it. The headers are therefore a `Button` holding a `Text` and a rotating chevron: standard pieces in a standard arrangement, nothing drawn, which is the line `AGENTS.md` actually draws.

Values sit under their labels rather than beside them, as Font Book sets Designer above the designer's name and Family Name above the family. That is the same conclusion D023 reached for prose, arrived at from the other direction.

Description opens by default and Details does not, which is a judgement rather than a copy of Font Book — everything in Font Book's inspector is reference material and starts shut, while a description is the one thing here somebody might sit down to change.
