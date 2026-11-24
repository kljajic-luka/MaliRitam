# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-24T17:12:00Z`
- **Verified `main` Head:** `498af78` (PRs #1–#15 merged; PR #17 merging on top)

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| *(none after PR #17 merges)* | — | — | — | All prior open PRs (#14, #15) are merged on `main`; PR #17 (`refactor/split-history-view`) is merging now. |

## Recently Merged PRs

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#17** | *(merging)* | **Account A** (UI / A11y) | **MERGING** — Phase 3E: split `HistoryView.swift` (`1,484` lines) into 10 cohesive `<= 246`-line SwiftUI files (`18` -> `17` files >400 lines), zero UI/AX5/privacy changes, independent review `APPROVE`. |
| **#15** | `498af78` | **Account C** (Gov / CI / Docs) | **MERGED** — Added `docs/TASK_BOARD.md`, `.agents/rules/multi-account-coordination.md`, `.agents/rules/pii-session-hygiene.md`, updated `AGENTS.md` map, and synced living docs. |
| **#14** | `714a4c8` | **Account B** (Storage / Backup) | **MERGED** — `ADR-020`: WAL-safe pre-migration SQLite snapshots, `25 MB` import cap, calm `"Last backup"` status (`lastBackupExportedAtUtc`), fuzz & 3-year scale tests. |
| **#12** | `f0253bb` | **Account A** (UI / A11y) | **MERGED** — Narrowed `AccessibilityAuditSupport.swift` chrome contrast exemptions, achieved **100% green Tier 4** live contrast audits across all 4 tabs + `FeedCaptureSheet` + `11/11` Visual QA (`d321f02`, `Run 45285522593`), deepened Day `secondaryText` (`#3B4D49`), and added 36-pair WCAG contrast gate in `scripts/lint-copy.py`. |
| **#13** | `5368bf8` | **Account C** (Gov / CI / Docs) | **MERGED** — Hardened `guard-paths.py` & capped `stop-handoff.py` (`test-hooks.py`), added `check.sh --quiet`, `.agents/skills/{independent-review,founder-explain}`, [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md), and 2026–2027 App Store compliance docs. |

## Locked Files

| Locked File Path | Locked By | Reason / Unlock Condition |
|---|---|---|
| *(none)* | — | All PR #14 locks (`UtilitySheets.swift`, `AppStore.swift`, `Models.swift`, `BackupImportSheets.swift`) are **unlocked** now that PR #14 is merged on `main`. |

## Blocked Queue & External Gates

- **`BLOCKED: GitHub Actions monthly quota / $0.00 spending limit reached`** — Remote runners fail pre-flight with `steps: 0`; PRs require local `./scripts/check.sh` verification + independent review + Founder admin-bypass merge until Actions billing/quota resets.
- **`BLOCKED: Physical iPhone 3 a.m. validation & detached Console.app 0xdead10cc check`** — Needs Mac/Xcode/physical iPhone ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md)).
- **`BLOCKED: App Store Connect & legal calls`** — Needs Founder-only calls in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) (Category, Individual vs. Legal Entity / EU DSA, App Name, Privacy Policy legal review).

## Next Recommended Queue

1. **Phase 3F (Account A):** Split `ios/LittleRhythmApp/Views/UtilitySheets.swift` (`1,521` lines — now unlocked!) into cohesive `<= 300`-line files (`17` -> `16` files >400 lines).
2. **Phase 3G (Account A):** Split `ios/LittleRhythmApp/Views/HomeView.swift` (`1,443` lines).
3. **Phase 3H (Account B):** Split `ios/LittleRhythmApp/State/AppStore.swift` (`1,336` lines) or `ios/LittleRhythmCore/Sources/RhythmDomain/Models.swift` (`1,151` lines).

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
