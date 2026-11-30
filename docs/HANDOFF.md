# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Build #1 redesign plan](plans/2026-11-29-build1-premium-redesign-sessions.md) · [Five-of-Five Roadmap](plans/2026-11-29-five-of-five-roadmap.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-11-30 · Account B · `main` `9931467` (**Session S4 merged via PR #103**)
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Session S4 (`#103`, `9931467`) merged.** Primary SQLite device/iCloud backup inclusion & explicit auxiliary exclusion matrix (`ADR-032`, amending `ADR-004`):
   - **Canonical Policy (`RhythmSharedBridge/DeviceBackupPolicy.swift`):** Added `DeviceBackupFileRole` encoding `ADR-032` (`.primaryDatabase` -> `isExcludedFromBackup = false`; `.preMigrationSnapshot`, `.pendingIntentSpool`, `.widgetProjection`, `.temporaryExport`, `.diagnosticsArchive` -> `isExcludedFromBackup = true`), wired across `SQLiteEventStore`, `SQLiteEventStore+Migrations`, `SQLiteEventStore+MigrationSnapshot`, `WidgetProjectionStore`, and `DatabaseLocator+CSVExport`.
   - **Primary DB Inclusion & Legacy Flag Clearing (`SQLiteEventStore.swift`, `SQLiteEventStore+Connection.swift`):** Default `excludeFromBackup` is now `false` while preserving `0o700`, `WAL`, `PRAGMA synchronous = FULL`, and `FileProtectionType.complete` in private Application Support (never App Group; zero DDL, schema `v3` untouched). Added `applyBackupPolicy` to clear legacy `isExcludedFromBackup = true` flags idempotently on launch across `.sqlite`, `-wal`, `-shm`, and parent dir; added live-handle `SQLiteEventStore.durabilityStatus()` (`SQLiteDurabilityStatus`).
   - **Snapshots & Cross-Device Restore Safety (`SQLiteEventStore+Migrations.swift`, `+MigrationSnapshot.swift`, `DeviceBackupPolicyAndRestoreTests.swift`, `SQLiteEventStoreTests.swift`, `SQLiteMigrationTests.swift`, `CoreTestRunner/main.swift`):** Pre-migration `.pre-v<N>.bak` snapshots remain excluded regardless of primary DB policy, while `restoreLatestPreMigrationSnapshot` clears inherited snapshot exclusion on the restored primary DB. Tests prove live-handle `WAL` + `PRAGMA synchronous = FULL`, uncheckpointed post-crash legacy `-wal`/`-shm` flag clearing, `PendingIntentOps.lock` exclusion, and `ADR-021` boot-session timer fallback across normal, clock-behind, and 36-hour stale device restores.
   - **Privacy Policy, Threat Model & Site (`ios/PRIVACY_AND_APP_STORE_PACK.md`, `site/privacy/index.html`, `site/index.html`, `ios/THREAT_MODEL.md`, `ios/CHANGELOG.md`):** Updated bilingual privacy copy word-for-word ("your entries are included in your own encrypted iPhone backup; we never see them"); Apple label stays **`Data Not Collected`**.

## Open follow-ups (not blocking)

- **S5 (REQUIRED before TestFlight Build #1 / App Store submission — Guideline 5.1.1 parity):** Update the 3 remaining in-app UI strings that still state iCloud/desktop backup exclusion (`L10n.swift` `onboardingBulletLocalBody`, `L10n+SheetsAndSettings.swift` `settingsCsvWarning` and `backupTransferReminder`, plus `Localizable.xcstrings`) alongside S5's calm welcome line and daytime export reminder.
- **R5 (Next code session):**
  - Undo swipe tick fires at the 24 pt dismiss point; the spec says "25% drag", and `HapticPatternCatalog.shouldFireSwipeDetent` is unused. Pick one and record it.
  - Tummy-time and `Dnevna nega` saves play `selectTick`, not `logCommit`.
  - The scrubber detent is now a full `selectTick`; check its feel on the device.
- **R5–R7 must consume** `tabPillAnimation`, `keepsakeBloom` and `hedgehogPurr`. Nothing uses them yet.
- **R9 proofreader sweep:** include the 4 flagged R3 Lock Screen strings (`liveActivity.sleep.{started,calmFinalHeadline,calmFinalFootnote,stop}`).
- **R10 visual spot-check:** Dynamic Island Expanded `.leading` `"Spavanje"` at `.xxLarge` + Bold Text on 393 pt iPhone, and Lock Screen `.live` English `"Sleeping since 21:15"` at `.xLarge` on 375 pt width.
- **CI polish (Account C / S7):**
  - Investigate why Codemagic's automatic PR webhook did not fire on `#103` (manual run succeeded); extend `scripts/ci/cm_pr_failure_comment.sh` to look up the open PR by `CM_BRANCH` when `CM_PULL_REQUEST_NUMBER` is empty and post a 1-line success comment too so agents can observe Codemagic completion without asking the Product Owner.
  - GitHub Actions Tier 1–3 remain listed in `Protect main` while billing is at `$0` (causing `mergeStateStatus: BLOCKED` even after Codemagic `ios-pr-check` is green); Codemagic is the active Swift gate until ~1 Dec reset.

## Verification

- **PASS (Linux `./scripts/check.sh --base origin/main`):** `lint-copy.py`, `check-docs-drift.py`, `test-hooks.py`, `check-site.py` (exact legal-pack parity), `swift-format --strict`, `swiftlint --strict`, `swiftlint-safety --strict`, and `swift test --package-path ios/LittleRhythmCore --parallel` (including `DeviceBackupPolicyAndRestoreTests`). Run `./scripts/check.sh` for live counts.
- **PASS (Codemagic `ios-pr-check`):** Green on `#103` head `3f73c08` (confirmed by Product Owner after manual run: Debug + Release compile, 5-module `swift test` incl. `RhythmBackup` + Darwin APFS `isExcludedFromBackup` assertions, `LittleRhythmCoreCLIHarness`, Release symbol audit).
- **PASS (Fresh-context Independent Data-Safety Review, Pass 2):** `APPROVE WITH MINOR NOTES` with full 5-item Roadmap D4 Data-Safety Checklist passed (`3f73c08`, posted on `#103`), plus explicit Product Owner approval in chat.
- **`BLOCKED (needs TestFlight on iPhone)`:** Runtime `#if os(iOS)` `FileProtectionType.complete` check, real iCloud/Finder backup-and-restore round-trip onto a physical iPhone (including active timer restore reconciliation), 9-hour real-night Lock Screen Live Activity check, and R2 nightstand haptic feel. Collected for the R10/S8 founder pass.

## Next Single Mission

- **Code (Account A / Claude Code — Build #1 Premium Redesign R5):**
  `Account A — Run Session R5 of docs/plans/2026-11-29-build1-premium-redesign-sessions.md.`
- **Founder, in parallel:**
  - approve R4 batch 1 on iPhone (`design/mascot/build1/contact_sheet.png`);
  - regenerate **R4** happy eyes as an R1 edit;
  - redo clips **V3** first, then V1, V2, V5, V6 and V4 (1080×1080, `#FF00FF`, exact durations, no audio), and P1 with blank pages.

## Do not touch

`legacy-web/**`, signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
