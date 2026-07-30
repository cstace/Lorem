# Initial Agent Prompt

Use this prompt after placing the starter kit inside the repository.

---

Build the first working phase of Lorem, a native macOS menu bar placeholder text generator.

Before writing code, read every Markdown file in the repository root and `Docs` directory. Treat `SPEC.md` and `Docs/DECISIONS.md` as product authority.

For this pass, implement only Phases 1–3 from `Docs/IMPLEMENTATION_PLAN.md`:

- macOS SwiftUI project shell
- MenuBarExtra
- Main window shell
- Settings scene shell
- Core models
- Local bundled style loading
- Text generation for the supported sentence and paragraph presets
- Menu bar style picker
- Menu bar amount picker
- Copy
- Regenerate
- Remembered style and amount
- Unit tests for generation

Constraints:

- Swift 6
- macOS 26 deployment target
- No third-party dependencies
- No network entitlements or network code
- App Sandbox enabled
- Use standard SwiftUI controls and native macOS behaviour
- Do not add custom amounts
- Do not implement AI features
- Do not expand scope beyond these phases

Keep the project buildable throughout. At the end, report:

1. Files created or changed
2. Architecture used
3. Tests added and their results
4. Any platform limitation discovered
5. The next recommended phase
