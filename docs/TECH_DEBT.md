# Mali Ritam / Little Rhythm — Technical Debt & Modularization Tracker

> Ranked tracker of structural debt, CI optimization milestones, and deferred v1.1/v2.0 hooks. Updated whenever debt is discovered or retired.

## High Priority (Phase 2 — Compiler Boundaries & Cheap Linux Core Tests)

- **[P1 · Architecture] Modularize `LittleRhythmCore` into 5 scoped SPM targets:**
  - Currently `LittleRhythmCore` is a single SwiftPM target bundling pure domain math, `SQLite3`, `CryptoKit`/`CommonCrypto`, science content, and `WidgetProjectionStore`.
  - Splitting into `RhythmDomain` (Foundation only), `RhythmContent` (Foundation only), `RhythmSharedBridge` (Foundation + `RhythmDomain`), `RhythmStorage` (`SQLite3` with `#if os(iOS)` file-protection guard), and `RhythmBackup` (`CryptoKit`/`CommonCrypto`) unlocks:
    1. Compile-time guarantee that `LittleRhythmWidgets` can never import `SQLite3` or `SQLiteEventStore`.
    2. Running `RhythmDomain`, `RhythmContent`, `RhythmSharedBridge`, and `RhythmStorage` `swift test` suites on cheap `ubuntu-24.04-arm` Linux CI (`$0.005/min`) instead of `macos-26` (`$0.062/min`).
- **[DONE · Phase 2A · Safety] Eliminate `try!` fallback in `AppStore.swift:197` and 5 `UUID(...)!` literals:**
  - Resolved via non-throwing `InMemoryFallbackRepository` and 16-byte tuple `UUID(uuid:)` initializers (`0` production force unwraps / `try!` remaining across `ios/`).
- **[DONE · Phase 2A · Test Net] Expand DST (23h/25h) and Backup Restore Rollback characterization tests:**
  - Added `DSTTransitionTests.swift` (`Europe/Belgrade` & `America/New_York` 23h/25h DST, leap day `2028-02-29`, timezone travel) and `BackupRestoreRollbackTests.swift` (AAD header tampering, future schema rejection, on-disk SQLite atomic rollback, widget projection purge), plus fixed the `'Pregledi'` toolbar race in `LittleRhythmAppUITests.swift`.

## Medium Priority (Phase 3 — Split `21` Oversized Swift Files + Dead-Code Sweep)

- **[P2 · AI Quota & Maintainability] Split `21` Swift files over 400 lines (one feature per PR):**
  - Full ranked inventory tracked in [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md).
  - Top 5 priority splits: `SQLiteEventStore.swift` (2,883), `UtilitySheets.swift` (1,501), `HistoryView.swift` (1,484), `HomeView.swift` (1,443), `CaptureSheets.swift` (1,386).
- **[P2 · Dead Code] Run `outskirts scan --strict --config ios/.outskirts.yml` after each module split:**
  - Prune unreachable helpers and stale view code left behind during refactoring.
- **[P2 · Project Generation] Transition `ios/LittleRhythm.xcodeproj` to fully gitignored XcodeGen output:**
  - Keep `.xcodeproj` tracked until `xcodegen generate --spec ios/project.yml` is verified green inside `macos-26` PR CI and all Xcode build phases match `ios/project.yml` 1:1.

## Low Priority / Release Gates (Phase 4 & Post-v1.0 Parking)

- **[P3 · Phase 4 Gate] Promote full-tree `--strict` lint & format (`./scripts/check.sh --all`):**
  - Flip CI from changed-file strict checking to entire `ios/` tree strict checking once Phase 3 reaches 0 files >400 lines.
- **[P3 · Platform Deadline] Verify Xcode 27 / iOS 27 SDK scene-based lifecycle build before April 2027:**
  - Run manual `workflow_dispatch` on GitHub's `xcode-27` preview image well ahead of Apple's April 2027 upload mandate.
- **[P3 · App Store Connect] File Regulated Medical Device Status = `No`:**
  - Mandatory in EEA, UK, and US by early 2027 for Health & Fitness / Medical apps.
- **[Parked · v1.1 / v2.0]** `Mali Ritam Pro` StoreKit 2 one-time unlock (`ADR-016`), multi-baby UI switching (`babies` table already present in schema v2), and conditional cross-platform sync (only if external caregiver poll validates demand).
