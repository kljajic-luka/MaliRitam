# Mali Ritam / Little Rhythm — Technical Debt & Modularization Tracker

> Ranked tracker of structural debt, CI optimization milestones, and deferred v1.1/v2.0 hooks. Updated whenever debt is discovered or retired.

## High Priority (Phase 2 — Compiler Boundaries & Cheap Linux Core Tests)

- **[DONE · Phase 2B · Architecture] Modularize `LittleRhythmCore` into 5 scoped SPM targets (`ADR-018`):**
  - Split into `RhythmDomain` (Foundation only), `RhythmContent` (Foundation + `RhythmDomain`), `RhythmSharedBridge` (Foundation + `RhythmDomain` + `RhythmContent`, zero SQLite3), `RhythmStorage` (`SQLite3`/`CSQLite` + `#if canImport(Darwin)` guards), and `RhythmBackup` (`CryptoKit`/`CommonCrypto`).
  - `LittleRhythmWidgets` now links exclusively to `RhythmSharedBridge`, and Tier 2 Linux ARM64 CI (`$0.005/min`) runs core + SQLite + `v1 -> v2` migration tests on every push.
- **[DONE · Phase 2A · Safety] Eliminate `try!` fallback in `AppStore.swift:197` and 5 `UUID(...)!` literals:**
  - Resolved via non-throwing `InMemoryFallbackRepository` and 16-byte tuple `UUID(uuid:)` initializers (`0` production force unwraps / `try!` remaining across `ios/`).
- **[DONE · Phase 2A · Test Net] Expand DST (23h/25h) and Backup Restore Rollback characterization tests:**
  - Added `DSTTransitionTests.swift` (`Europe/Belgrade` & `America/New_York` 23h/25h DST, leap day `2028-02-29`, timezone travel) and `BackupRestoreRollbackTests.swift` (AAD header tampering, future schema rejection, on-disk SQLite atomic rollback, widget projection purge), plus fixed the `'Pregledi'` toolbar race in `LittleRhythmAppUITests.swift`.

## Medium Priority (Phase 3 — Split Oversized Swift Files + Dead-Code Sweep)

- **[IN PROGRESS · Phase 3E · AI Quota & Maintainability] Split `21` -> `17` remaining Swift files over 400 lines (one feature per PR):**
  - Full ranked inventory tracked in [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md).
  - **Done (Phase 3A):** `SQLiteEventStore.swift` (`2,893` lines -> `17` cohesive `<= 268`-line files under `RhythmStorage/`).
  - **Done (Phase 3C):** `NurseryTheme.swift` (`1,244` lines -> `9` cohesive `<= 208`-line Design/L10n files + iOS 26 Dynamic Type button clipping fix).
  - **Done (Phase 3D):** `CaptureSheets.swift` (`1,387` lines -> `8` cohesive `<= 287`-line Views files + AX5 capture-sheet detent/wrapping fix, iOS 26 Liquid Glass Cancel fix, and Tier 2 Linux Swift `6.3.2` bump).
  - **Done (Phase 3E):** `HistoryView.swift` (`1,484` lines -> `10` cohesive `<= 246`-line Views files under `ios/LittleRhythmApp/Views/` with zero `.xcodeproj` edits via XcodeGen).
  - Next priority splits: `UtilitySheets.swift` (1,521), `HomeView.swift` (1,446), `AppStore.swift` (1,323), `Models.swift` (1,146).
- **[P2 · Dead Code] Run `outskirts scan --strict --config ios/.outskirts.yml` after each module split:**
  - Prune unreachable helpers and stale view code left behind during refactoring.
- **[DONE · Phase 3B · Project Generation (`ADR-019`)] Transition `ios/LittleRhythm.xcodeproj` to gitignored XcodeGen output:**
  - `ios/project.yml` is now the single source of truth; `ios/LittleRhythm.xcodeproj/` is untracked & gitignored; Tier 3/4 CI, `xcode27-readiness.yml`, and `audit_copy_and_release.sh` run `./scripts/gen-xcodeproj.sh` and enforce 3-config build-setting & `PrivacyInfo.xcprivacy` parity.

## Pre-Public-Launch Hardening Gates (`ADR-022` — Queued Before Stage B App Store Submission)

- **[P0 · Pre-Stage B · 3 a.m. Lock-Screen Safety] Add Class C `PendingIntentOps.jsonl` Atomic Spool + `isProtectedDataAvailable` Guard (`fix/live-activity-locked-spool`, Account B/A):**
  - Keep primary SQLite strictly at `FileProtectionType.complete` (Class A). Fix the Apple Watch Smart Stack `.requiresAuthentication` bypass and silent `try?` error swallowing in `StopSleepLiveActivityIntent.swift` / `FeedLiveActivityIntents.swift` / `LittleRhythmShortcuts.swift` by appending locked-state mutations (`CLOCK_MONOTONIC_RAW` + boot UUID + wall clock) to a Class C `PendingIntentOps.jsonl` spool in private App Support, replaying on next unlock, never ending a Live Activity on uncommitted failure, and migrating `openAppWhenRun = false` to iOS 26 `supportedModes = .background`.
- **[P0 · Pre-Stage B · App Review Lexical Scrub] Rename `"Nega i terapija"` -> `"Dnevna nega"` / `"Daily care notes"` (`copy/daily-care-lexical-scrub`, Account A):**
  - Replace user-facing `"Nega i terapija"` / `"Care & therapy"` with `"Dnevna nega"` / `"Daily care notes"`, replace preset `"lek"` / `"medication"` label with `"Lična beleška"` / `"Custom note"` (preserving internal SQLite enum `'medication'` for backwards compatibility), reframe the 30-minute duplicate prompt as neutral accidental double-tap debounce copy, and tighten `scripts/lint-copy.py` exemptions.

## Low Priority / Release Gates (Phase 4 & Post-v1.0 Parking)

- **[P3 · Phase 4 Gate] Promote full-tree `--strict` lint & format (`./scripts/check.sh --all`):**
  - Flip CI from changed-file strict checking to entire `ios/` tree strict checking once Phase 3 reaches 0 files >400 lines.
- **[P3 · Platform Deadline] Verify Xcode 27.1+ / iOS 27 SDK & automate `iPhone Duo` screenshots (`1398 × 2034`, `2007 × 2853`) before April 2027:**
  - Run manual `workflow_dispatch` on GitHub's `xcode-27` image well ahead of Apple's April 2027 upload & screenshot mandate.
- **[P3 · App Store Connect] Configure `Lifestyle` + `9+` Age Rating + France (`FR`) exclusion + Accessibility Nutrition Labels (`ADR-022`):**
  - Set Regulated Medical Device Status = `No` if prompted; uncheck France (`FR`) at v1.0 launch pending ANSSI encryption declaration.
- **[Parked · v1.1.0 / v2.0 (`ADR-022`)]** `Mali Ritam Pro` StoreKit 2 one-time Family-Shareable unlock (`$9.99 USD` RS / `€24.99` EU / `$24.99` US, `watchOS` cut, adding Routine-Only CloudKit `CKShare` with `Dnevna nega` physically excluded + Pumping/Milk-Stash Countdown + Newborn Weight Log + daytime `07:00–21:00` Pro overview), and hard-gated `Stage D` cross-platform sync (`>= 12,000–15,000` sustained MAU + priced smoke test + Serbian `d.o.o.` + EU/UK Art. 27 Reps + Android PWA).
