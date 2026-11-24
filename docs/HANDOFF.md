# Session Handoff (3-Account Rotation Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Baseline:** [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md) | **Debt:** [`docs/TECH_DEBT.md`](TECH_DEBT.md)

- **Handoff Timestamp (UTC):** `2026-11-24T16:56:00Z`
- **Outgoing Account / Lane:** Account `B` (Storage / Backup / Timers / Core) — Linux Devbox (Antigravity)
- **Latest Verified `main` Commit:** `498af78` (PRs #1–#15 merged: PR #14 `714a4c8` + PR #15 `498af78`)
- **Active Git Branch:** `feat/monotonic-active-timer` (Final v1.0 reliability upgrade — `ADR-021`)
- **Merged Milestones on `main`:** PR #1 (`bc143df`), PR #2 (`ba705e6`), PR #3 (`1ab9520`), PR #4 (`da68123`), PR #5 (`32431db` — 3A `SQLiteEventStore`), PR #6 (`fd90d8e` — 3B XcodeGen `ADR-019`), PR #7 (`3fda57a` — 3C `NurseryTheme`), PR #8 (`096efa7` — 3D `CaptureSheets` split + Tier 2 Swift `6.3.2`), PR #9 (`642f6a9`), PR #10 (`97506d5`), PR #11 (`2d3eca6`), PR #12 (`f0253bb` — 100% Tier 4 green + 36-pair WCAG gate), PR #13 (`5368bf8` — hooks/compliance), PR #14 (`714a4c8` — `ADR-020` backup safety & pre-migration snapshots), PR #15 (`498af78` — `TASK_BOARD.md` & coordination rules)

## Completed in This Account B Session (`feat/monotonic-active-timer`, `ADR-021`)

1. **Installed `$0.00` Local Linux Swift `6.3.2` + SQLite Verification (`scripts/setup-linux-swift.sh` + `scripts/check.sh` auto-detect):**
   - Added idempotent `scripts/setup-linux-swift.sh` for Ubuntu 24.04 (`x86_64`/`aarch64`) and wired `scripts/check.sh` to auto-discover `$HOME/.local/swift-6.3.2/usr/bin` so live `swift format lint --strict` and `swift test --package-path ios/LittleRhythmCore --parallel` run locally at `$0.00` CI cost.
2. **Sleep-Safe Monotonic Active Timers (`RhythmDomain` + `RhythmStorage`, SQLite Schema `v3`, `ADR-021`):**
   - Created `ios/LittleRhythmCore/Sources/RhythmDomain/MonotonicClock.swift` (`92` lines) reading `CLOCK_MONOTONIC_RAW` (Darwin) / `CLOCK_BOOTTIME` with `CLOCK_MONOTONIC_RAW` fallback (Linux) paired with the anonymous kernel boot-session UUID (`kern.bootsessionuuid` / `/proc/sys/kernel/random/boot_id`).
   - Extended `Clock`, `SystemClock`, and `FixedClock` (`Clock.swift`, `61` lines) with `monotonicSample()`.
   - Added optional `bootSessionId` and `startedMonotonicSeconds` / `lastResumedMonotonicSeconds` to `ActiveSleepDraft` and `ActiveFeedDraft` (`Models.swift` shrank to `1,120` lines) and implemented monotonic elapsed, rollback, reboot fallback, and commit interval resolution in `ActiveDraftMonotonic.swift` (`289` lines).
   - Bumped SQLite schema `v2 -> v3` atomically and idempotently (`SQLiteEventStore+Migrations.swift`, `296` lines; automatically protected by `ADR-020`'s WAL-safe `pre-v2.bak` snapshot), updated `SQLiteEventStore+{SleepDraft,FeedDraft,SchemaDDL}.swift`, `EventRepository.swift`, `InMemoryFallbackRepository.swift`, `RhythmEngine.swift`, and `EventService.swift`.
   - Wired `AppStore.currentMonotonicSample()` through `AppStore.swift`, `HomeView.swift`, `FeedNursingTimerSection.swift`, `SleepLiveActivityController.swift`, `FeedLiveActivityController.swift`, `FeedActivityAttributes.swift`, `FeedLiveActivityIntents.swift`, and `DiagnosticsManager.swift`.
3. **Red-to-Green Tests & Living Docs:**
   - Added `MonotonicActiveTimerTests.swift` (`289` lines, 8 `@Test` cases — proved RED with 18 failures before implementation, then flipped 8/8 GREEN) covering backward/forward NTP wall-clock jumps, device reboot fallback, tag toggle vs. explicit start edit, dual-side nursing side-switch/pause/resume across jumps, and EU/US spring-forward & fall-back DST.
   - Added `SQLiteV2ToV3MigrationTests.swift` (`238` lines, 2 `@Test` cases) verifying real frozen v2 -> v3 upgrade, automatic `pre-v2.bak` snapshot + restore, `PRAGMA integrity_check == "ok"`, legacy nil-anchor wall-clock fallback, and legacy Codable decoding.
   - Updated `Tools/CoreTestRunner/main.swift`, `SQLiteEventStoreTests.swift`, `SQLiteMigrationTests.swift`, `ios/DECISIONS.md` (`ADR-021`), `ios/CHANGELOG.md` (append-only `[Unreleased]`), `docs/TASK_BOARD.md`, `docs/PROJECT_STATE.md`, and `docs/HANDOFF.md`.

## Latest Verification Evidence

- **Local Linux `./scripts/check.sh --base main` (live Swift `6.3.2`, `$0.00`):** **PASS**
  - `[1/5]` `scripts/lint-copy.py`: **PASS** (`282/282` bilingual keys, `36/36` Day/Night WCAG contrast pairs, `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption = NO`).
  - `[2/5]` `scripts/check-docs-drift.py --base main`: **PASS**.
  - `[3/5]` `scripts/hooks/test-hooks.py`: **PASS**.
  - `[4/5]` `swift format lint --strict --configuration .swift-format`: **PASS** (0 violations across all new/compact Swift files).
  - `[5/5]` `swift test --package-path ios/LittleRhythmCore --parallel`: **PASS (`81/81` tests in `13` suites green in `2.18s`)**.
- **`BLOCKED` Items:**
  - **`BLOCKED (needs Mac/device)`:** `RhythmBackup` (`CryptoKit`/`CommonCrypto`), `LittleRhythmCoreCLIHarness`, `swiftlint`, `xcodebuild`, and physical iPhone 3–5 night dark-room validation + detached Console.app `0xdead10cc` check ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md)).
  - **`BLOCKED: GitHub Actions monthly quota / $0.00 spending limit reached`** — remote CI runners fail pre-flight until quota resets.
  - **`BLOCKED (Founder-only)`:** App Store Connect Category, Legal Entity / EU DSA, App Name, and Privacy Policy legal review ([`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md)).

## Exact Next Actions (Execute in Order)

1. **Product Owner — Physical iPhone 3–5 Night Dark-Room Test (`ios/QA_DEVICE_RUNBOOK.md`):**
   - Plug iPhone into Mac via USB, run `./scripts/gen-xcodeproj.sh` and build `LittleRhythmApp` onto your iPhone from Xcode, then test real 3 a.m. Sleep/Nursing timers, Dark Mode, and backup/restore over 3–5 nights.
2. **Session 3 (Account A — Phase 3E `UtilitySheets.swift` Split):**
   - Pull latest `main` after `feat/monotonic-active-timer` merges, run `./scripts/setup-linux-swift.sh` if needed, and split `ios/LittleRhythmApp/Views/UtilitySheets.swift` (`1,522` lines) into cohesive `<= 300`-line files under `ios/LittleRhythmApp/Views/` (zero `.pbxproj` edits thanks to XcodeGen).
   - Remaining top targets after `UtilitySheets.swift`: `HistoryView.swift` (1,485), `HomeView.swift` (1,446), `AppStore.swift` (1,342), `Models.swift` (1,120).
3. **Product Owner — Founder Decisions:**
   - Finalize the 4 open pre-submission calls in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) before opening TestFlight / App Store Connect.

## Do-Not-Touch / Warnings for Next Agent

- **Always** read `docs/TASK_BOARD.md` + `docs/HANDOFF.md`, run `git fetch`, and check `gh pr list --state open` **before editing any file**.
- **Always** include `Account: A`, `Account: B`, or `Account: C` in every commit body, and treat `ios/CHANGELOG.md` `[Unreleased]` as append-only.
- **Never** paste parent emails, baby-name screenshots, or decrypted backups into an agent session.
- **Do NOT** read, index, or modify `legacy-web/`, re-commit `ios/LittleRhythm.xcodeproj/` (`ADR-019`), weaken `FileProtectionType.complete` / `synchronous = FULL` (`ADR-004`, `ADR-017`), or add `SQLite3` back into `LittleRhythmWidgets` (`ADR-018`).
