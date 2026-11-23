# Changelog

## [Unreleased]
### Added
- Declared `ITSAppUsesNonExemptEncryption = false` in `ios/LittleRhythmApp/Info.plist` so TestFlight and App Store Connect uploads do not stall on export compliance prompts.
- Added repository-root AI governance (`AGENTS.md`, flat `.agents/rules/*.md`, `.agents/hooks.json` with path/secret and handoff-drift guards, open-standard `.agents/skills/*`, `.antigravityignore`), tactical 3-account handoff checkpoints (`docs/PROJECT_STATE.md`, `docs/HANDOFF.md`), and `ADR-017` in `ios/DECISIONS.md`.
- Added AI-optimized strict static analysis and release tooling (`ios/.swiftlint.yml`, `ios/.swiftlint-safety.yml`, `.swift-format`, `ios/.outskirts.yml`, `cliff.toml`, `scripts/check.sh`, `scripts/lint-copy.py`, `scripts/check-docs-drift.py`, `scripts/gen-xcodeproj.sh`, `scripts/release.sh`), structural baseline/debt trackers (`docs/AUDIT_BASELINE.md`, `docs/TECH_DEBT.md`), optional gitignored `Local.xcconfig` includes in `ios/Config/*.xcconfig`, and a manual zero-recurring-cost Xcode 27 / iOS 27 SDK readiness workflow (`.github/workflows/xcode27-readiness.yml`).
- Added non-throwing `InMemoryFallbackRepository` (`LittleRhythmCore`) and Phase 2A Swift Testing characterization suites (`DSTTransitionTests.swift` covering 23h/25h DST in `Europe/Belgrade` & `America/New_York`, leap day `2028-02-29`, and cross-timezone shifts; `BackupRestoreRollbackTests.swift` covering AAD header tamper rejection, future schema rejection, on-disk SQLite atomic rollback, and widget projection purge).

### Fixed
- Eliminated all `6` production force-unwrap / `try!` hits (`AppStore.swift:197` now falls back safely to `InMemoryFallbackRepository`, and `Models.swift` / `UITestScenarioSeeder.swift` use safe 16-byte tuple `UUID(uuid:)` initializers).
- Fixed a sheet-dismissal race condition in `LittleRhythmAppUITests.swift` where tapping the `'Pregledi'` toolbar menu immediately after dismissing `'Za smenu'` triggered `kAXScrollToVisibleAction` on headless CI simulators.

### Changed
- Migrated Xcode project generation to XcodeGen (`ios/project.yml` as single source of truth, `ADR-019`), untracked and gitignored `ios/LittleRhythm.xcodeproj/`, added 3-config build-setting isolation & `PrivacyInfo.xcprivacy` bundle checks to Tier 3 CI and `ios/scripts/audit_copy_and_release.sh`, and moved default `DEVELOPMENT_TEAM` above `#include? Local.xcconfig` in `ios/Config/*.xcconfig`.
- Decomposed `SQLiteEventStore.swift` (formerly `2,893` lines) into 17 cohesive `<= 268`-line files under `ios/LittleRhythmCore/Sources/RhythmStorage/` (connection/security, statement binding, schema DDL, migrations, events, event rows/codec, babies & preferences, sleep/feed drafts, care items, care entries/rows, outbox, backup & merge) with zero schema or API changes and updated `scripts/check-docs-drift.py` to watch all `SQLiteEventStore*.swift` files.
- Modularized `LittleRhythmCore` into 5 compiler-enforced SwiftPM targets (`RhythmDomain`, `RhythmContent`, `RhythmSharedBridge`, `RhythmStorage` with Linux `CSQLite`, and Apple `RhythmBackup`) behind a thin `LittleRhythmCore` umbrella (`ADR-018`), locked `LittleRhythmWidgets` to link exclusively against `RhythmSharedBridge` (zero `SQLite3` linkage), and enabled continuous Linux ARM64 `swift test` execution inside Tier 2 CI (`$0.005/min`).
- Quarantined the frozen legacy Next.js web prototype into `legacy-web/` via `git mv` (preserving Git history while keeping iOS development isolated) and replaced the root `README.md` with the Mali Ritam iOS overview.
- Upgraded `.github/workflows/ios-ci.yml` to late-2026 cost-optimized 4-tier runners (`ubuntu-slim`, `ubuntu-24.04-arm` with pinned Gitleaks v3 & `tryswift/setup-swift`, and `macos-26` / Xcode 26.6 reserved for PRs, `main`, and release tags) using Node 24 actions (`checkout@v7`, `upload-artifact@v7`) and concurrency cancellation.
- Updated `.github/PULL_REQUEST_TEMPLATE.md` with unified `./scripts/check.sh`, quarantine, code-hygiene, and 3-account living-docs verification checkboxes.

## [2.0.0 / Release 1.0] - 2026-11-22 (Wave 1–3 Complete: M0, M1, M2, M3, M4, M5)
### Added
- **M1 — `LittleRhythmCore` v2 (Swift 6 Strict Concurrency, 73/73 `swift test` + 41/41 `LittleRhythmCoreCLIHarness`):**
  - Expanded domain models (`BabyProfile`, `FeedDetails` v2 with `leftDurationSeconds`/`rightDurationSeconds` and `BottleContent`, `SleepTag`, `StoolNote`, `TummyTimeDetails`, `ActiveFeedDraft`, `CareItem`/`CareEntry`, `originDeviceId`, `legacySourceId`, `AppLocale`, `VolumeUnit`, `FeedingMode`, `DevelopmentalStage`).
  - Release 1.0 free-core `EntitlementProviding` contract (`ProFeature`, `EntitlementSnapshot.freeCoreRelease1`, `FreeCoreEntitlementService`).
  - Atomic lossless SQLite `v1 -> v2` migration (`SQLiteEventStore` with `babies`, `active_feed_draft`, `care_items`, `care_entries`, `outbox_ops`, `sync_metadata`, `PRAGMA user_version = 2`, WAL + `synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`) verified against frozen v1 database fixtures.
  - Private local-only `CareTherapyService` & `CareValidator` (templates for `Vitamin D`, `Pelenska krema`, `Fiziološki rastvor (nos)`, pin/archive, 30-minute duplicate guard, and strict exclusion from `ShiftHandoffSnapshot`, `FamilyPostcardSnapshot`, `CheckupSnapshot`, `CSVExporter`, and `WidgetProjectionStore`).
  - `RhythmEngine` (24-hour radial clock arc clipping across midnight and `06:30`/`20:00` day/night boundaries, sparse-day `"—"` honesty, 0–12m developmental sleep stages).
  - Full bilingual (`sr-Latn` + `en`) `ScienceCatalog` (5 peer-reviewed articles citing Dr. André Fenton/Wallisch NYU, Dr. Mark Blumberg University of Iowa, Dr. Rebecca Spencer UMass Amherst, Dr. Michelle Lampl Emory University, and AAP + Halo Beba / UNICEF Serbia; 5-item interactive Blumberg decoder; contextual Brain Micro-Insights).
  - Gender-neutral, sparse-safe `FamilyPostcardFormatter` (`Dnevna razglednica`) and expanded `SerbianFormatter` (`ml`/`oz`, `24 sata`, neutral baby age).
  - `BackupCrypto` (`CryptoKit` AES-GCM 256-bit + PBKDF2-HMAC-SHA256 `210,000` iterations with strict DoS bounds), `JSONBackupCodec` (v2 merge & replace-all restore), `LegacyWebImporter` (Mali Ritam Web v1 JSON importer with sample skip & Vitamin D deduplication), `NaraHuckleberryCSVImporter` (free Nara Baby & Huckleberry CSV importer), and sanitized `WidgetProjectionStore`.
- **M2 — `LittleRhythmApp` v2 4-Tab Quiet Bedside Notebook UI (278/278 `Localizable.xcstrings` bilingual parity):**
  - Reconciled Quiet Bedside Notebook palette (`NurseryTheme`: Day `#F7F4EF`/`#212B2A`/`#216052`, Night `#121817`/`#E6EEE9`/`#9FD9C2`, and disciplined `Ritam` chart tokens).
  - 4-tab `RootView` (`Početna`, `Ritam`, `Nauka`, `Zapisi`) with compact top toolbar (`Za smenu`, `Pregledi` menu -> `Za pregled`, `Dnevna razglednica`, quick theme toggle, and `Podešavanja`), universal 8-second 1-tap Undo banner (`Sačuvano · Poništi` / `Zapis je obrisan · Vrati`), and App Switcher privacy shield.
  - Layered 3 a.m. `HomeView` with live Sleep & Dual-Side Breastfeeding timer strips, shared 3-row `Poslednji zapisi` ledger, three `>= 52 pt` primary action rows, and below-the-fold companions (`Nega i terapija`, `Vreme na stomaku` `+3 min`, collapsible `Šta bebin mozak radi sada`).
  - Enhanced `FeedCaptureSheet` (2-tap `Brzi unos` + live `Tajmer dojenja`), `DiaperCaptureSheet` (2-tap instant save + neutral `StoolNote`), `SleepCaptureSheet` (tags + completed sleep backfill), `RhythmRadialClockView` (SwiftUI `Canvas` 24h concentric clock), `RitamView` (clock + stage timeline + 3 Swift `Charts`), `NaukaView`, day-grouped `HistoryView`, `CareTherapyViews`, `FamilyPostcardSheet`, `BackupImportSheets`, and `SettingsSheet` v2.
- **M3 — Platform Extensions, Zero-PII Observability & 3-Config Build Isolation (Wave 2B — W6):**
  - Dual Lock Screen Live Activities (`SleepLiveActivityWidget` + `FeedLiveActivityWidget` with interactive `.requiresAuthentication` intents: `StopSleepLiveActivityIntent`, `SwitchBreastSideLiveActivityIntent`, `PauseResumeFeedLiveActivityIntent`, `StopFeedLiveActivityIntent`).
  - Opt-in privacy-safe Home Screen Widget (`LatestLedgerWidget` in `.systemSmall` and `.systemMedium`, reading only sanitized `WidgetProjection.json`).
  - Expanded Siri & Action Button `AppIntents` (`LittleRhythmShortcuts`: 6 authenticated shortcuts).
  - Zero-PII observability (`DiagnosticsManager` with 8 redacted `os.Logger` categories under `com.kljaja.littlerhythm`, `MXMetricManagerSubscriber`, and user-copied non-PII diagnostic bundle).
  - Three isolated Xcode build configurations (`Config/{Debug,BetaSynthetic,Release}.xcconfig`), entitlements, `PrivacyInfo.xcprivacy`, and compile-time guarded `UITestScenarioSeeder` (`ZERO_LEAKS` in Release binary).
- **M4 & M5 — Automated QA, Accessibility Audits, 11-Scenario Visual QA Matrix, CI/CD & Compliance Docs (Wave 3 — W7):**
  - Updated `LittleRhythmCoreCLIHarness` (`41/41` checks) and added `ios/scripts/audit_copy_and_release.sh` (bilingual parity, forbidden-copy scan, plist lint, and Release binary symbol isolation gate).
  - Updated `LittleRhythmAppUITests` (end-to-end 4-tab v2 flows + `performAccessibilityAudit()`) and `LittleRhythmVisualQATests` (11-scenario `SYNTHETIC SIMULATOR CAPTURE` PNG matrix exported to `ios/qa-artifacts/screenshots/`) verified on both `MaliRitam-SE3` (`375 pt`) and `MaliRitam-iPhone16`.
  - Added 3-job GitHub Actions pipeline (`.github/workflows/ios-ci.yml`) and updated `THREAT_MODEL.md`, `QA_DEVICE_RUNBOOK.md`, `CLINICAL_AND_COPY_REVIEW_PACK.md`, and `PRIVACY_AND_APP_STORE_PACK.md` to v2.0.

## [1.0.0-rc1] - 2026-11-21 (v1 Baseline — Superseded by v2.0 Release 1.0)
- Initial 2-tab v1 baseline (`Početna`, `Zapisi`, `Za smenu`, `Za pregled`, `Podešavanja`, SQLite v1, Sleep Live Activity, CSV export).
