# Session Handoff (3-Account Rotation Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Baseline:** [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md) | **Debt:** [`docs/TECH_DEBT.md`](TECH_DEBT.md)

- **Handoff Timestamp (UTC):** `2026-11-23T15:03:00Z`
- **Outgoing Environment:** Linux Devbox (Antigravity)
- **Active Git Branch:** `refactor/phase-3a-split-sqlite-event-store` (branched from `main` at `da68123`)
- **Merged Milestones on `main`:** PR #1 (`bc143df` — Phase 0), PR #2 (`ba705e6` — Phase 1 + Ruleset), PR #3 (`1ab9520` — Phase 2A: `0` force unwraps + `83/83` core tests), PR #4 (`da68123` — Phase 2B: 5-target `LittleRhythmCore` + `RhythmSharedBridge` widget lock + Linux ARM64 `swift test` CI)

## Completed in This Session (Phase 3A)

1. **Decomposed [`SQLiteEventStore.swift`](../ios/LittleRhythmCore/Sources/RhythmStorage/SQLiteEventStore.swift) (`2,893` lines -> `17` cohesive `<= 268`-line files):**
   - `SQLiteEventStore.swift` (118 lines): actor declaration, stored properties, `init`/`deinit`, `schemaVersion()`, sidecar security re-apply.
   - `SQLiteEventStore+Connection.swift` (173 lines): connection pragmas (`WAL`, `synchronous = FULL`, `foreign_keys = ON`), `0o700` parent directory, `FileProtectionType.complete` + `isExcludedFromBackup = true` sidecar security, transaction wrapper.
   - `SQLiteEventStore+Binding.swift` (143 lines): prepared statements, generic `collectRows`/`fetchSingleRow`, parameter bindings, column decoders.
   - `SQLiteEventStore+SchemaDDL.swift` (256 lines) & `SQLiteEventStore+Migrations.swift` (219 lines): frozen v2 DDL and atomic `v0 -> v2` / `v1 -> v2` migrations.
   - `SQLiteEventStore+Events.swift` (268 lines), `SQLiteEventStore+EventRows.swift` (159 lines), `SQLiteEventStore+EventCodec.swift` (148 lines): `EventRepository` queries/mutations and payload codecs.
   - `SQLiteEventStore+BabiesAndPreferences.swift` (187 lines), `SQLiteEventStore+SleepDraft.swift` (147 lines), `SQLiteEventStore+FeedDraft.swift` (165 lines).
   - `SQLiteEventStore+CareItems.swift` (168 lines), `SQLiteEventStore+CareEntries.swift` (199 lines), `SQLiteEventStore+CareEntryRows.swift` (163 lines): strictly local `Nega i terapija` storage.
   - `SQLiteEventStore+Outbox.swift` (97 lines), `SQLiteEventStore+Backup.swift` (172 lines), `SQLiteEventStore+BackupMerge.swift` (125 lines): atomic import/replace/merge/erase & dormant outbox.
2. **Governance & Documentation Sync:**
   - Expanded `scripts/check-docs-drift.py` to watch all `SQLiteEventStore*.swift` files under `RhythmStorage/` for schema/DDL changes.
   - Updated `ios/ARCHITECTURE.md`, `ios/CHANGELOG.md`, `docs/TECH_DEBT.md`, `docs/PROJECT_STATE.md`, and this handoff checkpoint (`20` oversized >400-line files remaining).

## Latest Verification Evidence

- `./scripts/check.sh --base main`: **PASS** on Linux (`278/278` bilingual keys, copy/privacy/plist compliance, docs & quarantine drift, path-guard hook).
- Static pre-flight & `scan_swift_metrics.py`: **PASS** (`17/17` `SQLiteEventStore*.swift` files between `97`–`268` lines, `44/44` public API parity, `0` `print`, `0` force unwraps/`try!`, `0` `swiftlint:disable`, `0` functions > 48 lines, max column `<= 109`).
- GitHub PR #5 Tier 1 (`ubuntu-slim`) + Tier 2 (`ubuntu-24.04-arm` `swift-format --strict` + Linux SQLite/migration `swift test`) + Tier 3 (`macos-26` full 83/83 tests + full strict SwiftLint + unsigned builds + Release `ZERO_LEAKS`): **PENDING** live run upon PR creation.
- Physical iPhone 3 a.m. validation & detached Console.app `0xdead10cc` check: **BLOCKED (needs Mac/device)**.

## Exact Next Actions for Incoming Account (Execute in Order)

1. **Task 1 (Phase 3B — Core Domain Split or XcodeGen Migration):** Either split the next `LittleRhythmCore` monolith (`Models.swift` at `1,146` lines — zero `.pbxproj` risk, verified on Linux ARM64 + `macos-26`) OR migrate `ios/LittleRhythm.xcodeproj` to XcodeGen (`ios/project.yml` as single source of truth) so upcoming `LittleRhythmApp/Views/` splits (`UtilitySheets.swift`, `HistoryView.swift`, `HomeView.swift`, `CaptureSheets.swift`) never touch `.pbxproj`.
2. **Task 2 (Simulator & Xcode 27 Verification):** Trigger one manual Tier 4 Simulator run (`ios-ci.yml` `workflow_dispatch`) to verify the fixed `'Pregledi'` UI test + 11 screenshots pass end-to-end on `macos-26`, and one manual `.github/workflows/xcode27-readiness.yml` build ahead of April 2027.
3. **Task 3 (Product Owner — Hardware & Billing):** Confirm `$0.00` overage GitHub Billing cap and run physical iPhone 3 a.m. validation per `ios/QA_DEVICE_RUNBOOK.md`.

## Do-Not-Touch / Warnings for Next Agent

- **Do NOT** read, index, or modify `legacy-web/`.
- **Do NOT** weaken `FileProtectionType.complete` or `PRAGMA synchronous = FULL` on the primary App Support SQLite database (`ADR-004`, `ADR-017`).
- **Do NOT** add `RhythmStorage` or `SQLite3` back into `LittleRhythmWidgets` (`ADR-018`).
- **Always** match the Product Owner's language (English or Serbian `sr-Latn`, Ekavica), keep explanations clear and jargon-light, and end every stop/checkpoint with interactive questions including a `(Recommended)` option.
