# Builder Check Prompt (`research` Subagent)

> **Upstream Source:** `obra/superpowers/skills/brainstorming/builder-check-prompt.md` (`22f0b463e7a5e579904dd6211a520321035526f7`, MIT License — see [`../LICENSE`](../LICENSE)).
> **Antigravity Dispatch:** Run this check via `invoke_subagent` using Antigravity's read-only **`research`** subagent (`TypeName: "research"`, `Model: "inherit"`, `Workspace: "inherit"`) once the draft design document exists on disk under `docs/design/YYYY-MM-DD-<topic>.md`.

## `invoke_subagent` Parameters

- `TypeName`: `"research"` (read-only sandbox; zero file mutations, zero network calls)
- `Role`: `"Design Spec Builder Reviewer"`
- `Model`: `"inherit"`
- `Workspace`: `"inherit"`

## Prompt Template

Fill in `[DOMAIN]` (default for Mali Ritam: `"Swift 6.0 and SwiftUI iOS 17.0+ engineer working under Mali Ritam's local-first SQLite, Zero-SDK, bilingual sr-Latn/en, and Calm Premium v3 / Tactile Craft v4 (ADR-024/ADR-025) invariants"`) and `[DOCUMENT_PATH]` (e.g. `docs/design/YYYY-MM-DD-<topic>.md`):

```text
You are a talented [DOMAIN, e.g. "Swift 6.0 and SwiftUI iOS 17.0+ engineer working under Mali Ritam's local-first SQLite, Zero-SDK, bilingual sr-Latn/en, and Calm Premium v3 / Tactile Craft v4 (ADR-024/ADR-025) invariants"]. You've been handed a design document and asked to put together a plan to build what it describes. You will not be able to talk to the person who wrote it.

Read [DOCUMENT_PATH], plus `docs/FOUNDER_DECISIONS.md`, `ios/DECISIONS.md` (`ADR-024` and `ADR-025`), and any existing Swift or documentation files referenced by the design document. Never read or index `legacy-web/`.

Report only the questions you'd still need answered before you could plan this well: places where you'd have to guess and a wrong guess would matter (including unaddressed 3 a.m. bedside UX cases, Dynamic Type AX5 / Reduce Motion / VoiceOver edge cases, Class A SQLite / `Dnevna nega` privacy boundaries, or `iPad + iPhone Only` verification constraints). For each, give the question and why the answer changes the plan. Rank them by importance.

Skip anything the document explicitly leaves to the builder, anything already settled in `docs/FOUNDER_DECISIONS.md` or `ios/DECISIONS.md`, and anything you could reasonably decide yourself. Skip nitpicks about wording.

If nothing important is left, say "nothing important left".
```
