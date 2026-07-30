@AGENTS.md

# Lorem project instructions

## Reading order

`SPEC.md` and `Docs/DECISIONS.md` are the product authority. Read them plus the read-first list in `AGENTS.md` before writing code, and use `Docs/DATA_FORMAT.md`, `Docs/ACCEPTANCE_CRITERIA.md` and `Docs/TEST_PLAN.md` as reference while working in the relevant area.

## Workflow

- The first session follows `Docs/BUILD_PROMPT.md`, which deliberately covers Phases 1 to 3 of `Docs/IMPLEMENTATION_PLAN.md` in one pass. After that pass, work one phase at a time, in order.
- Each phase's "Success condition" is the acceptance test for that phase, and `Docs/ACCEPTANCE_CRITERIA.md` is the release-level checklist behind all of them.
- Stop and report at the end of the Phase 1 to 3 pass, and after every phase thereafter. Do not start the next phase without being asked.

## Version control

- This project is under git from the start. Commit after every meaningful change, at minimum at the end of every phase or stop-and-report point, with a clear message describing what changed.
- A remote is optional; local history is the requirement. Never end a session with uncommitted work.
- If the repository has staged but uncommitted starter-kit content, make the initial commit before starting any other work.

## Dependencies

- No third-party dependency without asking first (decision D007). Lorem v1 builds with Apple frameworks only, and adds no network entitlement under any circumstances.

## Native fidelity

- The finished app should feel like a utility shipped with macOS. The kit already names the references: the main window sits closer to Font Book or Notes than a bespoke tool, and the menu bar experience behaves like the system's own menu bar extras. When a design choice is ambiguous, pick whatever disappears into the platform, and follow the avoid-lists in `AGENTS.md` and `Docs/DESIGN_SYSTEM.md`.

## Subagents

Four project agents live in `.claude/agents/`. Implementation stays in this main session; the agents research and review. Use them at these moments rather than doing the work inline:

- Before building on any platform assumption (`MenuBarExtra` behaviour including the Phase 4 secondary-click question, `SMAppService` launch at login, sandbox file-panel access for import and export): `apple-docs-researcher` for cited, current documentation evidence.
- Before reporting the Phase 1 to 3 pass or any later phase complete: `phase-gate-verifier` must attempt to refute the success condition. A phase is not complete until this gate passes.
- Before each phase exit, and after any change to entitlements, pasteboard code, import and export or the amount model: `scope-and-privacy-auditor`.
- Before reporting a UI-touching phase complete: `native-fidelity-reviewer`.

Act on their findings or record the disagreement explicitly in the phase report. Do not skip a gate because the change feels small.

## Reusable tooling

- Check `dev-tools/README.md` before writing a throwaway helper script. If a new helper proves reusable, copy it into `dev-tools/scripts/` and add a row to the README.
- Record dead ends (approaches that demonstrably don't work, and why) in `dev-tools/README.md` so a future session doesn't re-diagnose them.

## Generated output

- Name generated images that are meant to be looked at (screenshots, comparison sheets) in Title Case with spaces, e.g. `Menu Bar Popover In Light And Dark.png`, and open them in Preview right after generating them. Scripts and source files keep ordinary lowercase naming.
- Open web artifacts with `dev-tools/scripts/open-artifact.sh <url>` rather than plain `open`, so they appear in a new browser window on the current Space.
