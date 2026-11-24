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
  - Next priority splits: `UtilitySheets.swift` (1,501 — after PR #14 merges), `HomeView.swift` (1,443), `AppStore.swift` (1,323), `Models.swift` (1,146).
- **[P2 · Dead Code] Run `outskirts scan --strict --config ios/.outskirts.yml` after each module split:**
  - Prune unreachable helpers and stale view code left behind during refactoring.
- **[DONE · Phase 3B · Project Generation (`ADR-019`)] Transition `ios/LittleRhythm.xcodeproj` to gitignored XcodeGen output:**
  - `ios/project.yml` is now the single source of truth; `ios/LittleRhythm.xcodeproj/` is untracked & gitignored; Tier 3/4 CI, `xcode27-readiness.yml`, and `audit_copy_and_release.sh` run `./scripts/gen-xcodeproj.sh` and enforce 3-config build-setting & `PrivacyInfo.xcprivacy` parity.

## Low Priority / Release Gates (Phase 4 & Post-v1.0 Parking)

- **[P3 · Phase 4 Gate] Promote full-tree `--strict` lint & format (`./scripts/check.sh --all`):**
  - Flip CI from changed-file strict checking to entire `ios/` tree strict checking once Phase 3 reaches 0 files >400 lines.
- **[P3 · Platform Deadline] Verify Xcode 27 / iOS 27 SDK scene-based lifecycle build before April 2027:**
  - Run manual `workflow_dispatch` on GitHub's `xcode-27` preview image well ahead of Apple's April 2027 upload mandate.
- **[P3 · App Store Connect] File Regulated Medical Device Status = `No`:**
  - Mandatory in EEA, UK, and US by early 2027 for Health & Fitness / Medical apps.
- **[Parked · v1.1 / v2.0]** `Mali Ritam Pro` StoreKit 2 one-time unlock (`ADR-016`), multi-baby UI switching (`babies` table already present in schema v2), and conditional cross-platform sync (only if external caregiver poll validates demand).
