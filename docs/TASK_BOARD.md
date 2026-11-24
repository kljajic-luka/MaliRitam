# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-24T14:40:00Z`
- **Verified `main` Head:** `f0253bb` (PRs #1–#13 merged)

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| **#14** | `feat/backup-safety-and-migration-snapshots` | **Account B** (Storage / Backup) | `ADR-020`: WAL-safe pre-migration SQLite snapshots, `25 MB` import cap, calm `"Last backup"` status (`lastBackupExportedAtUtc`), fuzz & 3-year scale tests | Tiers 1–3 **PASS** at `e5ac5fb` (`Run 45282994136`) · **`CONFLICTING` (`BLOCKED: needs Account B rebase onto `main` for `ios/CHANGELOG.md` & `docs/HANDOFF.md` after PR #15 merges, then Founder merge + Actions quota/bypass)** |
| **#15** | `docs/task-board-and-coordination-rules` | **Account C** (Gov / CI / Docs) | Add `docs/TASK_BOARD.md`, `.agents/rules/multi-account-coordination.md`, `.agents/rules/pii-session-hygiene.md`, update `AGENTS.md` map, and sync `HANDOFF.md` / `PROJECT_STATE.md` / `GLAVNI_KOMPAS.md` | Local `./scripts/check.sh --base origin/main` **PASS**; synced onto `main @ f0253bb` (`BLOCKED: GitHub Actions monthly quota exhausted on remote runners & awaiting Founder merge via admin bypass`) |

## Recently Merged PRs (On `main @ f0253bb`)

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#12** | `f0253bb` | **Account A** (UI / A11y) | **MERGED** — Narrowed `AccessibilityAuditSupport.swift` chrome contrast exemptions, achieved **100% green Tier 4** live contrast audits across all 4 tabs + `FeedCaptureSheet` + `11/11` Visual QA (`d321f02`, `Run 45285522593`), deepened Day `secondaryText` (`#3B4D49`), and added 36-pair WCAG contrast gate in `scripts/lint-copy.py`. |
| **#13** | `5368bf8` | **Account C** (Gov / CI / Docs) | **MERGED** — Hardened `guard-paths.py` & capped `stop-handoff.py` (`test-hooks.py`), added `check.sh --quiet`, `.agents/skills/{independent-review,founder-explain}`, [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md), and 2026–2027 App Store compliance docs. |

## Locked Files (Do Not Edit Until PR #14 Merges)

| Locked File Path | Locked By | Reason / Unlock Condition |
|---|---|---|
| `ios/LittleRhythmApp/Views/UtilitySheets.swift` | **PR #14 (Account B)** | Modified by PR #14; **Phase 3E split is `BLOCKED: waiting for PR #14 to merge to main`**. |
| `ios/LittleRhythmApp/State/AppStore.swift` | **PR #14 (Account B)** | Modified by PR #14 (`lastBackupExportedAtUtc` tracking); locked until PR #14 merges. |
| `ios/LittleRhythmCore/Sources/RhythmDomain/Models.swift` | **PR #14 (Account B)** | Modified by PR #14 (`UserPreferences` field); locked until PR #14 merges. |
| `ios/LittleRhythmApp/Views/BackupImportSheets.swift` | **PR #14 (Account B)** | Modified by PR #14 (`25 MB` pre-read cap & backup status UI); locked until PR #14 merges. |

## Other Claimed Paths on Open PR #14 (Account B)

- `docs/HANDOFF.md` *(note: PR #15 updates `docs/HANDOFF.md` for `main @ f0253bb`, so Account B should rebase PR #14 onto `main` after PR #15 merges and resolve `docs/HANDOFF.md` + append-only `ios/CHANGELOG.md`)*
- `ios/CHANGELOG.md` (`### Added` top)
- `ios/DECISIONS.md` (`ADR-020`)
- `ios/LittleRhythmApp/Design/L10n+{PortabilityErrors,SheetsAndSettings}.swift`, `ios/LittleRhythmApp/Resources/Localizable.xcstrings`
- `ios/LittleRhythmCore/Sources/RhythmBackup/*`
- `ios/LittleRhythmCore/Sources/RhythmStorage/SQLiteEventStore*.swift`
- `ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/*`

## Blocked Queue & External Gates

- **`BLOCKED: GitHub Actions monthly quota / $0.00 spending limit reached`** — Remote runners fail pre-flight with `steps: 0` (observed on `Run 45413379832` on `main @ f0253bb`); PR #15 and rebased PR #14 require local `./scripts/check.sh` verification plus either Actions billing/quota replenishment or Founder admin-bypass merge.
- **`BLOCKED: PR #14 rebase & merge`** — Account B must rebase PR #14 onto `main` (resolving `ios/CHANGELOG.md` + `docs/HANDOFF.md`) after PR #15 merges, before Founder merge.
- **`BLOCKED: Phase 3E UtilitySheets.swift split`** — Locked until PR #14 merges to `main`.
- **`BLOCKED: Physical iPhone 3 a.m. validation & detached Console.app 0xdead10cc check`** — Needs Mac/Xcode/physical iPhone ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md)).
- **`BLOCKED: App Store Connect & legal calls`** — Needs Founder-only calls in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) (Category, Individual vs. Legal Entity / EU DSA, App Name, Privacy Policy legal review).

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
