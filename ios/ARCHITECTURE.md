# Little Rhythm / Mali Ritam — iOS Architecture (v2 Baseline)

> **Canonical Specification:** This overview summarizes the approved **v2 full-companion architecture**. For full DDL, lossless `v1 -> v2` migration steps, backup/restore cryptography, and Legacy Web importer rules, see [docs/README.md](docs/README.md) and [docs/02-ARCHITECTURE-AND-DATA-CONTRACT.md](docs/02-ARCHITECTURE-AND-DATA-CONTRACT.md). For current agent workflow and ownership, see [`AGENTS.md`](../AGENTS.md) and the [account coordination rules](../.agents/rules/multi-account-coordination.md).

## 1. Module Layout & Naming Strategy

Internal identifiers, code symbols, and Apple bundle identifiers use global English so multi-language expansion requires zero refactoring. User-facing brand names are localized (`Mali Ritam` in `sr-Latn`, `Little Rhythm` in `en`).

- **Bundle IDs:** `com.kljaja.littlerhythm` (App, suffixed `.dev` / `.beta` in non-release configs), `com.kljaja.littlerhythm.widgets` (Live Activities & Home Screen Widget Extension), `com.kljaja.littlerhythm.uitests` (XCUITest & Visual/A11y QA Harness)
- **App Group ID (Sanitized Opt-In Widget Projection ONLY):** `group.com.kljaja.littlerhythm` (suffixed `.dev` / `.beta` in non-release configs)
- **Primary Deployment Target:** iOS 17.0+ with Swift 6 strict concurrency (`SWIFT_STRICT_CONCURRENCY = complete`), and macOS 14.0+ support in `LittleRhythmCore` so `swift test` and `swift run LittleRhythmCoreCLIHarness` run directly on macOS CLI without Xcode.app.

```text
ios/
├── docs/                              # v2 product and architecture specs
│   ├── README.md                      # Index, locked decisions & operational boundaries
│   ├── 01-PRODUCT-REQUIREMENTS.md     # 4-tab PRD, Web-to-iOS parity matrix & acceptance criteria
│   ├── 02-ARCHITECTURE-AND-DATA-CONTRACT.md # Swift 6 models, SQLite v2 DDL & v1->v2 migration, CryptoKit backup, R2 SyncEngine
│   ├── 03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md   # Quiet Bedside Notebook tokens, Canvas clock, Charts, a11y
│   ├── 04-CLINICAL-COPY-AND-COMPLIANCE.md   # 3-layer trust boundary, citations, Apple/ZZPL compliance
│   ├── 05-ENGINEERING-QA-CICD-AND-OPERATIONS.md # Build configs, MetricKit/OSLog, CI/CD, screenshot harness
│   ├── 06-MULTI-AGENT-EXECUTION-PLAYBOOK.md # Superseded v2 workstream plan
│   ├── 07-MONETIZATION-AND-GROWTH-PLAN.md   # StoreKit 2 Pro (v1.1), Routine CKShare, Serbian tax/legal & Stage D gates
│   └── 08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md # 1-20 Maternal UX ranking, 4-wave v1.1-v2.0 specs, SQLite v4-v6 & OSLog rules
├── AUDIT.md                           # M0 read-only inventory of legacy Next.js prototype
├── ARCHITECTURE.md                    # High-level architectural overview (reconciled to v2)
├── DECISIONS.md                       # Architecture Decision Records (ADR-001..023+)
├── THREAT_MODEL.md                    # Local-first & portability threat model
├── COPY_GLOSSARY_SR.md                # Gender-neutral Serbian Ekavica/Latinica + English copy contract (v2)
├── QA_DEVICE_RUNBOOK.md               # Real-device USB sideloading & 3 A.M. QA runbook
├── CLINICAL_AND_COPY_REVIEW_PACK.md   # Pediatrician, patronažna sestra & editor sign-off pack
├── PRIVACY_AND_APP_STORE_PACK.md      # Bilingual Privacy Policy, HTML page & App Store Connect guide
├── PrivacyInfo.xcprivacy              # Apple Privacy Manifest (Data Not Collected)
├── CHANGELOG.md                       # Release & milestone history
├── Config/                            # Debug / BetaSynthetic / Release .xcconfig isolation (+ optional Local.xcconfig)
├── LittleRhythmCore/                  # Zero-dependency Swift 6 modular package (ADR-018)
│   ├── Package.swift
│   ├── Sources/
│   │   ├── RhythmDomain/              # Foundation-only models, Clock, RhythmEngine, Snapshots, Validators, Entitlements, SyncEngine, InMemoryFallbackRepository
│   │   ├── RhythmContent/             # SerbianFormatter, CSVExporter, ScienceCatalog, MomSupportCatalog, FamilyPostcardFormatter
│   │   ├── RhythmSharedBridge/        # DatabaseLocator, WidgetProjectionStore (ONLY product linked by LittleRhythmWidgets — zero SQLite3)
│   │   ├── RhythmStorage/             # Modular SQLiteEventStore*.swift (17 focused <=268-line files), EventService, DatabaseLocator+CSVExport
│   │   ├── CSQLite/                   # Linux systemLibrary modulemap wrapping libsqlite3-dev for ARM64 CI
│   │   ├── RhythmBackup/              # Apple-only BackupCrypto (CryptoKit AES-GCM + PBKDF2), JSONBackupCodec, LegacyWeb & Nara/Huckleberry importers
│   │   └── LittleRhythmCore/          # Thin umbrella re-exporting all targets for LittleRhythmApp
│   ├── Tests/LittleRhythmCoreTests/   # Swift Testing unit, DST, migration, rollback, crypto & importer suites
│   └── Tools/CoreTestRunner/          # CLI verification harness (`swift run LittleRhythmCoreCLIHarness`)
├── LittleRhythmApp/                   # SwiftUI iOS 17+ 4-tab app shell (Početna, Ritam, Nauka, Zapisi)
│   ├── Design/                        # NurseryTheme (softened Pastel Day #FFF7EE / Night v3 #101413, ADR-031), NurseryHaptics
│   ├── State/                         # AppStore (@Observable, UndoBannerState), DatabaseLocator bridge
│   ├── Views/                         # RootView, Onboarding, Home, CaptureSheets, Ritam, RhythmRadialClock, Nauka, History, CareTherapy, UtilitySheets, Postcard, BackupImport
│   ├── Intents/                       # LittleRhythmShortcuts (requiresAuthentication)
│   ├── LiveActivity/                  # Sleep & Breastfeeding Live Activity attributes, controllers & unlock-gated intents
│   ├── Diagnostics/                   # Zero-PII MetricKit subscriber, redacted os.Logger & diagnostic bundle
│   └── Resources/                     # Localizable.xcstrings (sr-Latn + en full parity)
├── LittleRhythmWidgets/               # Opt-in Sleep & Feed Live Activities + Privacy-Safe Latest Ledger WidgetKit extension
├── LittleRhythmUITests/               # E2E XCUITest suite, performAccessibilityAudit() & Visual QA screenshot harness
├── LittleRhythm.xcodeproj/            # Generated from project.yml via XcodeGen
└── project.yml                        # Single source of truth for targets, build configs & entitlements
```

## 2. Core Boundaries & Testability

- **`Clock` (`SystemClock` / `FixedClock`):** Domain logic, validation, snapshot grouping, rhythm clock clipping, theme resolution, and relative formatting never call `Date()` or `TimeZone.current` implicitly where determinism matters.
- **`EventRepository` & `CareRepository` protocols:** All persistence sits behind async `Sendable` repository protocols (`SQLiteEventStore` in Release 1). Release 2 cloud sync (`SyncEngine`) plugs in cleanly via `outbox_ops` without rewriting SwiftUI views.
- **4-Tab Navigation & Layered Bedside Home:** `RootView` hosts `Početna`, `Ritam`, `Nauka`, and `Zapisi` using the softened Pastel Day palette (`#FFF7EE` cream / `#5A3D6B` plum, `ADR-031`) and Night v3 (`#101413` / dusty lavender `#BDB3DA`), with disciplined chart-only tones inside `Ritam`.
- **`UndoBannerState` & VoiceOver Parity:** Universal 8-second Undo banner after creates and deletes with automatic single VoiceOver announcements and zero 1-second timer chatter.

## 3. Local Storage, Schema v2 & Privacy Boundaries

`SQLiteEventStore` wraps native `libsqlite3` directly with zero third-party dependencies:
- **Journal & Durability:** `PRAGMA journal_mode = WAL;`, `PRAGMA synchronous = FULL;`, `PRAGMA foreign_keys = ON;`, `PRAGMA busy_timeout = 5000;`.
- **iOS File Protection & Backup Exclusion:** Parent directory uses POSIX `0o700`. Primary DB and WAL/SHM sidecars enforce `FileProtectionType.complete` with device backup allowed (`ADR-032`), while `Diagnostics/`, pre-migration snapshots, spool, widget projections, and temporary staging files enforce `URLResourceValues.isExcludedFromBackup = true`.
- **Schema `v2` (Atomic `v1 -> v2` Migration):** Adds `babies` (silently defaulting to 1 implicit unnamed baby for zero-migration multi-baby scaling), widens `events` (`baby_id`, `tummy_time`, `bottle_content`, `left_duration_sec`, `right_duration_sec`, `sleep_tags_json`, `stool_note`, `duration_min`, `note`, `legacy_source_id`), extends `active_sleep_draft` (`tags_json`), and adds `active_feed_draft`, `care_items`, `care_entries`, `outbox_ops`, and `sync_metadata`.
- **Portable Backups & Legacy Web Import:** Supports versioned JSON v2 backups with optional `CryptoKit` AES-GCM passphrase encryption (PBKDF2-HMAC-SHA256) and opt-in one-way Legacy Web App JSON import with preview and atomic rollback.
- **Zero-PII Observability:** `os.Logger` (`CoreDiagnosticsLog` + app loggers) logs only structural codes/counts with `privacy: .private` redaction; `MetricKit` persists redacted JSON payloads into a private backup-excluded `Diagnostics/` folder (`0o700`/`0o600`, `FileProtectionType.complete`, capped at `10` files / `2 MB`, wiped by `eraseAllData()`) alongside a last-24h `OSLogStore` excerpt (`<= 500` lines) for opt-in preview and `ShareLink` export.

## 4. Lock Screen Live Activities, Siri & Privacy-Safe Home Widgets

- Primary SQLite remains strictly `FileProtectionType.complete` in private App Support.
- Interactive `AppIntents` and Lock Screen **Sleep** and **Breastfeeding** Live Activity controls enforce `authenticationPolicy = .requiresAuthentication` and display strictly neutral text (`Spavanje · od 02:14`, `Dojenje · Leva`) on deep ink `#121817` with `#9FD9C2` accent — never exposing baby nickname, notes, or `Nega i terapija`.
- Opt-in Home Screen Widgets (`LatestLedgerWidget`) read **only** a sanitized `WidgetProjection.json` (last times, running-sleep start and today's counts; `ADR-036`) in the App Group (`isExcludedFromBackup = true`, zero baby name, zero notes, zero `Nega i terapija`), which is immediately deleted when toggled off or when `eraseAllData()` runs.
