# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-23T22:50:00Z`
- **Verified `main` Head:** `2d3eca6` (PRs #1–#11 merged)

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| **#12** | `fix/uitest-navbar-contrast-bound` | **Account A** (UI / A11y) | `navBarMaxY` top-bar contrast bound, Day `secondaryText` (`#4D615D` -> `#3B4D49`), WCAG contrast gate in `scripts/lint-copy.py` | Tiers 1–3 **PASS** (`Run 45281188988`); Tier 4 `workflow_dispatch` (`Run 45281171138`) running · `BLOCKED: awaiting Tier 4 completion & Founder merge to main` |
| **#13** | `chore/agent-ci-and-compliance-upgrades` | **Account C** (Gov / CI / Docs) | `guard-paths.py` hardening, capped `stop-handoff.py`, `check.sh --quiet`, `.agents/skills/{independent-review,founder-explain}`, `FOUNDER_DECISIONS.md`, 2026–2027 compliance docs | Tiers 1–3 **PASS** (`Run 45277989708`); `CLEAN` / `MERGEABLE` · `MERGE-READY (BLOCKED: awaiting Founder merge to main)` |
| **#14** | `feat/backup-safety-and-migration-snapshots` | **Account B** (Storage / Backup) | `ADR-020`: WAL-safe pre-migration SQLite snapshots, `25 MB` import cap, calm `"Last backup"` status (`lastBackupExportedAtUtc`), fuzz & 3-year scale tests | Tiers 1–3 **PASS** (`Run 45278829868`); `CLEAN` / `MERGEABLE` · `MERGE-READY (BLOCKED: awaiting Founder merge to main)` |
| **#15** | `docs/task-board-and-coordination-rules` | **Account C** (Gov / CI / Docs) | Add `docs/TASK_BOARD.md`, `.agents/rules/multi-account-coordination.md`, `.agents/rules/pii-session-hygiene.md`, update `AGENTS.md` map, and sync `HANDOFF.md` / `PROJECT_STATE.md` / `GLAVNI_KOMPAS.md` | **IN FLIGHT** (this PR — awaiting Tier 1 CI & Founder merge to `main`) |

## Locked Files (Do Not Edit Until Lock Clears)

| Locked File Path | Locked By | Reason / Unlock Condition |
|---|---|---|
| `ios/LittleRhythmApp/Views/UtilitySheets.swift` | **PR #14 (Account B)** | Modified by PR #14; **Phase 3E split is `BLOCKED: waiting for PR #14 to merge to main`**. |
| `ios/LittleRhythmApp/State/AppStore.swift` | **PR #14 (Account B)** | Modified by PR #14 (`lastBackupExportedAtUtc` tracking); locked until PR #14 merges. |
| `ios/LittleRhythmCore/Sources/RhythmDomain/Models.swift` | **PR #14 (Account B)** | Modified by PR #14 (`UserPreferences` field); locked until PR #14 merges. |
| `ios/LittleRhythmApp/Views/BackupImportSheets.swift` | **PR #14 (Account B)** | Modified by PR #14 (`25 MB` pre-read cap & backup status UI); locked until PR #14 merges. |

## Other Claimed Paths on Open PRs (Stay Out of Active Lanes)

- **PR #12 (Account A):** `.agents/rules/little-rhythm-ios-guardrails.md`, `ios/LittleRhythmApp/Design/NurseryTheme.swift`, `ios/LittleRhythmUITests/*`, `ios/LittleRhythmWidgets/LatestLedgerWidget.swift`, `ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md`, `scripts/lint-copy.py`, `ios/CHANGELOG.md` (`### Fixed` top).
- **PR #13 (Account C):** `.agents/hooks.json`, `.agents/skills/{founder-explain,independent-review}/SKILL.md`, `.githooks/pre-push`, `.github/*`, `.gitignore`, `docs/FOUNDER_DECISIONS.md`, `ios/PRIVACY_AND_APP_STORE_PACK.md`, `ios/QA_DEVICE_RUNBOOK.md`, `ios/THREAT_MODEL.md`, `scripts/check-docs-drift.py`, `scripts/check.sh`, `scripts/hooks/*`, `ios/CHANGELOG.md` (`### Added` top).
- **PR #14 (Account B):** `ios/DECISIONS.md` (`ADR-020`), `ios/LittleRhythmApp/Design/L10n+{PortabilityErrors,SheetsAndSettings}.swift`, `ios/LittleRhythmApp/Resources/Localizable.xcstrings`, `ios/LittleRhythmCore/Sources/RhythmBackup/*`, `ios/LittleRhythmCore/Sources/RhythmStorage/SQLiteEventStore*.swift`, `ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/*`, `ios/CHANGELOG.md` (`### Added` top).

## Blocked Queue & External Gates

- **Phase 3E (`UtilitySheets.swift` split):** `BLOCKED: locked until PR #14 merges to main`.
- **Physical iPhone 3 a.m. validation & detached Console.app `0xdead10cc` check:** `BLOCKED: needs Mac/Xcode/physical iPhone (ios/QA_DEVICE_RUNBOOK.md)`.
- **App Store Connect & legal calls (`docs/FOUNDER_DECISIONS.md` once PR #13 merges):** `BLOCKED: needs Founder-only decisions (Category, Individual vs. Legal Entity / EU DSA, App Name, Privacy Policy legal review)`.

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
