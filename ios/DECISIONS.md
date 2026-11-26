# Architecture Decision Records (ADR)

> **v2 Planning Baseline:** `ADR-001` through `ADR-008` record the original v1.0 foundation. `ADR-009` through `ADR-015` record the approved **v2 full-companion product & engineering decisions** detailed in [docs/README.md](docs/README.md).

---

## Historical v1.0 Foundation (`ADR-001` .. `ADR-008`)

### ADR-001: Native SwiftUI (iOS 17+) in Isolated `ios/` Folder
- **Status:** Accepted (Active)
- **Decision:** Build the production app as a native Swift 6 / SwiftUI app targeting iOS 17+ inside `/Users/kljaja01/Desktop/mali-ritam/ios/`, leaving the legacy Next.js web prototype untouched.
- **Consequences:** Direct access to iOS file protection, `CoreHaptics`, `VoiceOver`, `Dynamic Type`, `Canvas`, `Charts`, `CryptoKit`, `AppIntents`, `WidgetKit`, and `ActivityKit`; zero web-wrapper review risk.

### ADR-002: Global English Internals, Localized User-Facing Brand
- **Status:** Accepted (Active)
- **Decision:** Use global English for Swift module names (`LittleRhythmCore`), bundle identifiers (`com.kljaja.littlerhythm`), App Group (`group.com.kljaja.littlerhythm`), and code symbols; localize the user-facing display name (`Mali Ritam` in `sr-Latn`, `Little Rhythm` in `en`).
- **Consequences:** Clean multi-language expansion without renaming targets, bundle IDs, or stored schemas later.

### ADR-003: Local-Only v1.0 with Zero External Dependencies
- **Status:** Extended by `ADR-013`, `ADR-014`, `ADR-015`
- **Decision:** Ship Release 1 without accounts, backend sync, analytics SDKs, or third-party Swift packages, using native Apple frameworks only (`Foundation`, `SQLite3`, `SwiftUI`, `Charts`, `CryptoKit`, `ActivityKit`, `WidgetKit`, `AppIntents`, `CoreHaptics`, `MetricKit`, `OSLog`).
- **Consequences:** Zero server operating costs, genuine Apple `"Data Not Collected"` privacy posture, and zero supply-chain dependency risk in Release 1.

### ADR-004: Strict Backup Exclusion & Complete File Protection
- **Status:** Active (Extended by `ADR-013` and `ADR-015`)
- **Decision:** Store the primary SQLite database in a `0o700` private App Support directory with `isExcludedFromBackup = true` and `FileProtectionType.complete` on iOS. Never weaken primary DB file protection for widgets or Siri intents.
- **Consequences:** Sensitive baby logs never leak into automatic unencrypted backups; recovery is provided via explicit user-controlled portable JSON/CSV backups (`ADR-013`).

### ADR-005: Cloud-Ready Local Schema from Day 1
- **Status:** Extended by `ADR-012` and `ADR-014`
- **Decision:** Use UUID event IDs, UTC instants alongside `entered_tz` and `entered_offset_sec`, soft deletes (`deleted_at_utc`), monotonic per-row `revision`, and `PRAGMA user_version` migrations from schema `v1`.

### ADR-006: Sparse-First Factual Baby Layer + Non-Clinical Mom Support Notes
- **Status:** Extended by `ADR-010`
- **Decision:** Record and display only factual baby observations and freshness; prohibit daily targets, streaks, fake zeros, hydration judgments, wake-window predictions, and gendered baby grammar.

### ADR-007: Instant 1–2 Tap Feed/Diaper Capture + Persistent Local Sleep Timer
- **Status:** Extended by `ADR-011`
- **Decision:** Preserve 1–2 tap instant feed/diaper saves as the default fast path at 3 a.m. alongside persisted sleep timers, extended in `ADR-011` with an opt-in live dual-side breastfeeding timer and richer optional details.

### ADR-008: System-First Theme with 1-Tap Override & Optional Auto Night Hours
- **Status:** Accepted (Active — Night palette values and category tints superseded by `ADR-024`)
- **Decision:** Resolve theme from `UserPreferences.themePreference` (`.system` default), honoring explicit `.day` (`Jutarnji lan`) or `.night` (`Noćni mir`) overrides and an optional `autoNightHoursEnabled` schedule (`21:00–06:29` local time).

---

## Approved v2 Full-Companion Decisions (`ADR-009` .. `ADR-015`)

### ADR-009: 4-Tab Companion Architecture in Quiet Bedside Notebook Aesthetic
- **Status:** Accepted (Visual, typography, motion, Night palette, and Home summary clauses superseded by `ADR-024`)
- **Decision:** Expand navigation from 2 tabs to **4 native tabs** (`Početna`, `Ritam`, `Nauka`, `Zapisi`) styled strictly under the **Quiet Bedside Notebook** visual contract (`#F7F4EF`/`#216052` Day; `#121817`/`#9FD9C2` Night; alignment & hairline dividers over card walls; `52 pt` action rows; `>= 44 pt` targets; `AX5` reflow). Use a **Layered Bedside Hierarchy** on `Početna` (active timers + 3-row ledger + 3 primary actions above a hairline divider; quiet opt-in `Nega i terapija` / Tummy Time strip + 1 collapsible contextual Brain Micro-Insight below).
- **Consequences:** Delivers full Web App companion depth without sacrificing 3 a.m. two-tap serenity or Quiet Bedside Notebook craft.

### ADR-010: Strict 3-Layer Pediatric Trust Separation (Factual Logs vs. Peer-Reviewed Science)
- **Status:** Accepted
- **Decision:** Restore the Web App's visual rhythm (`Ritam` 24h concentric clock & 7-day charts) and neuroscience education (`Nauka` 5 articles + interactive *"Da li je ovo normalno?"* Blumberg sleep decoder + contextual Brain Micro-Insights + safe sleep / pediatrician red-flag checklist), while strictly enforcing **3-Layer Trust Separation**:
  1. Personal logs and `Ritam` charts show **factual observations only** (no pass/fail target bands, no `"6+ wet"` goal lines, no clinical adequacy verdicts, no wake-window countdowns, no fake `0` counts on sparse days).
  2. `Nauka` cites original peer-reviewed researchers & institutions directly (Fenton & Wallisch NYU, Blumberg Iowa, Spencer UMass, Lampl Emory, AAP, Halo Beba / UNICEF Serbia) with **zero Netflix *"Babies"* branding**.
  3. All baby references across every surface (including `Dnevna razglednica`) are **strictly gender-neutral Serbian (`sr-Latn`) and English (`en`)**.
- **Consequences:** Preserves warmth and evidence-based education while preventing Apple Guideline 1.4.1 clinical rejection and sparse-logging guilt.

### ADR-011: Full Web App Logging Parity + Optional Baby Profile + Private `Nega i terapija`
- **Status:** Accepted
- **Decision:** Add Web App logging depth strictly as **opt-in enrichments** preserving zero onboarding friction and 2-tap instant logging:
  - Live dual-side Breastfeeding timer (`ActiveFeedDraft`: L/R switch, pause, duration) alongside instant 2-tap feed save.
  - Bottle milk type (`Izdojeno mleko` / `Adaptirana formula`) + `ml`/`oz` unit preference (canonically stored in `volumeMl`).
  - Sleep context tags (`Krevetac`, `Naručje`, `Kolica`, `Aktivan san`) + optional short notes (`<= 160` chars).
  - Neutral stool appearance notes on dirty diapers (`Senf žuta`, `Žuto-zelena`, `Zrnasta`, `Braon`).
  - `Vreme na stomaku` (Tummy Time) quick-log event.
  - Private, strictly local `Nega i terapija` module (Vitamin D, diaper cream, saline drops templates + custom items, action verbs `Davanje`/`Nanošenje`, optional personal pediatrician note, pin/archive, 30-min duplicate guard, caregiver label) excluded from `Za smenu`, `Razglednica`, Widgets, and Live Activities.
  - Optional Baby Profile in Settings (nickname, optional birth date / stage for 0–12m developmental stage highlighting, feeding mode, volume unit).
  - Gender-neutral, sparse-safe `Dnevna razglednica` (Family Postcard) alongside `Za smenu` and `Za pregled`.

### ADR-012: Full Bilingual Parity (`sr-Latn` + `en`) & Multi-Baby Schema v2 Future-Proofing
- **Status:** Accepted
- **Decision:** Require 100% bilingual `sr-Latn` (Ekavica) + `en` parity across all 4 tabs (including `Nauka` articles, decoder, care templates, and exports). Introduce a `babies` table in SQLite Schema `v2` (via atomic `v1 -> v2` table-rebuild migration) defaulting silently to 1 implicit unnamed baby in Release 1 UI.
- **Consequences:** Zero onboarding wall today, zero schema migration risk when multi-baby UI switching is added later.

### ADR-013: Portable `CryptoKit` Encrypted JSON Backup/Restore & Legacy Web JSON Importer
- **Status:** Accepted
- **Decision:** Add versioned JSON Backup & Restore (`schemaVersion = 2`) with optional Apple `CryptoKit` AES-GCM passphrase encryption (PBKDF2-HMAC-SHA256, `600_000` iterations) and Merge/Replace preview confirmation, plus an opt-in one-way **Legacy Mali Ritam Web App JSON Importer** (`BackupPayload` v1) with preview, sample-data exclusion, vitamin D deduplication, deterministic `legacySourceId` dedupe, and atomic rollback.
- **Consequences:** Solves local-only phone-loss recovery cleanly without weakening `isExcludedFromBackup = true` and provides a safe migration path for existing Web App users.

### ADR-014: Phased Clean Sync Architecture (Local-First R1, Sync-Ready R2)
- **Status:** Accepted
- **Decision:** Ship Release 1 strictly local-first (zero cloud accounts or network code paths), while embedding `outbox_ops`, `sync_metadata`, UUIDs, soft-delete tombstones, monotonic revisions, and a pluggable `SyncEngine` protocol (`LocalOnlySyncEngine` in R1) into `LittleRhythmCore`. Never port the legacy Web App's PIN-based Neon Postgres routes.
- **Consequences:** Release 2 can adopt Supabase Frankfurt (`eu-central-1` with per-adult OTP + RLS + revocable 24h-lease invites) or Apple CloudKit without rewriting SwiftUI views or migrating local databases again.

### ADR-015: Dual Live Activities, Privacy-Safe Widget Projection & Production Engineering Suite
- **Status:** Accepted
- **Decision:** Mandate full production engineering infrastructure for Release 1:
  - Interactive Lock Screen Live Activities for **both** Sleep and Breastfeeding timers (neutral copy, `#121817`/`#9FD9C2` ink theme, `.requiresAuthentication`).
  - Opt-in Home Screen Widget (`WidgetKit`) powered exclusively by a sanitized 3-timestamp `WidgetProjection.json` in the App Group (zero baby name, zero notes, zero `Nega i terapija`, wiped when disabled/erased) so primary SQLite retains `FileProtectionType.complete`.
  - Three isolated Xcode build configurations (`Debug`, `BetaSynthetic`, `Release`) compiling synthetic fixtures completely out of `Release`.
  - Zero-PII observability (`MetricKit` + redacted `os.Logger` + non-personal Diagnostic Support Bundle).
  - GitHub Actions macOS CI/CD running Swift 6 tests, SQLite `v1 -> v2` migration tests, forbidden-copy audits, `XCUITest`, `performAccessibilityAudit()`, and an 11-scenario labeled synthetic visual QA screenshot harness.
  - Persistent `.agents/rules/little-rhythm-ios-guardrails.md` always-on agent rules.

### ADR-016: Phased Hybrid Monetization, Release 1.0 Hooks & Organic Competitor CSV Import
- **Status:** Accepted
- **Decision:** Adopt a three-stage ethical monetization path detailed in [docs/07-MONETIZATION-AND-GROWTH-PLAN.md](docs/07-MONETIZATION-AND-GROWTH-PLAN.md):
  1. **Release 1.0 (100% Free Local Core):** Ship zero IAPs, zero StoreKit UI, and zero unused entitlements while embedding lightweight hooks (`EntitlementProviding` protocol + `ProFeature` enum + `FreeCoreEntitlementService` stub, `origin_device_id` on events, explicit `babyId` on all drafts/intents/widgets, decoupled `ReportDataBuilder`), a **free Nara Baby / Huckleberry CSV importer** alongside the Legacy Web JSON importer, and a quiet external 2-question Caregiver-OS poll link in Settings (preserving `"Data Not Collected"`).
  2. **Release 1.1 (`Mali Ritam Pro` One-Time Non-Consumable):** Family-Shareable (`isFamilyShareable = true`) one-time unlock via 100% native on-device StoreKit 2 (no RevenueCat -> preserves `"Data Not Collected"`), localized by purchasing power (€12.99 RS & Balkans / €24.99 EU & DACH / £21.99 UK / ~CHF 24 CH / \$24.99 US), unlocking: 30–365d Rhythm archive + factual Pediatrician Checkup PDF (1 free sample PDF included), Multi-Baby/Twins + saved Shift Handoff layouts + calm palettes/icons, and native Apple Watch companion. Zero upgrade prompts between 21:00 and 07:00.
  3. **Release 2.0 (Conditional Cross-Platform Sync Pass):** Optional auto-renewable subscription (€1.49/mo or €9.99/yr RS; €1.99/mo or €14.99/yr EU/US) built ONLY if the external Settings poll validates mixed iOS/Android household demand (Supabase Frankfurt `eu-central-1` + lightweight caregiver PWA). Defer any iCloud/CloudKit storage of infant/therapy logs pending written Apple Guideline 5.1.3(ii) clarification.
- **Consequences:** Covers solo fixed costs (~€112/yr) at ~8–15 paying families/year, avoids Apple Guideline 3.1.2(a) ongoing-value subscription rejections, eliminates Year-2 renewal resentment, and protects the permanently free care & export guarantee.

### ADR-017: Phase 0 Governance, Legacy Web Quarantine, Strict Lock-Screen Protection & Export Compliance
- **Status:** Accepted (Active — 2026-11-23)
- **Context:** After completing Release 1.0 Simulator/QA milestones (`M0`–`M5`), the repository still carried an untouched Next.js prototype at root alongside 30,588 lines of Swift (including 21 files >400 lines), lacked root AI-agent governance/hooks/cross-account handoff checkpoints for solo 3-account Antigravity workflows, and omitted `ITSAppUsesNonExemptEncryption` in `ios/LittleRhythmApp/Info.plist`.
- **Considered Options:**
  - *Legacy Web:* (A) Relocate untouched web files into `legacy-web/` via `git mv` + ignore/hook enforcement vs. (B) Leave in root and rely solely on ignore patterns.
  - *Primary SQLite Protection:* (A) Keep `ADR-004` strictest `FileProtectionType.complete` + `PRAGMA synchronous = FULL` (with sanitized App Group `WidgetProjection.json` on `completeUntilFirstUserAuthentication` and `.requiresAuthentication` on Lock Screen intents) vs. (B) Relax primary DB protection to `completeUntilFirstUserAuthentication`.
  - *Documentation Layout:* (A) Keep `ios/GLAVNI_KOMPAS.md` as the Product Owner's single Serbian compass and add lean tactical `docs/PROJECT_STATE.md` + `docs/HANDOFF.md` for AI account rotations vs. (B) Duplicate/migrate all `ios/` documentation to root `docs/`.
- **Decision:**
  1. Quarantine all legacy Next.js prototype files cleanly into `legacy-web/` via `git mv` and block AI access via `.antigravityignore` and deterministic `.agents/hooks.json` (`scripts/hooks/guard-paths.py`).
  2. Retain `FileProtectionType.complete` and `PRAGMA synchronous = FULL` on the primary App Support SQLite database (`ADR-004`), validating real-world 3 a.m. Lock Screen behavior on physical iPhone hardware before considering any change.
  3. Keep `ios/GLAVNI_KOMPAS.md` as the single human-facing Serbian strategic compass (and `ios/DECISIONS.md`, `ios/ARCHITECTURE.md`, `ios/CHANGELOG.md` in place without duplication), while adding `AGENTS.md`, flat frontmatter-triggered `.agents/rules/*.md`, open-standard `.agents/skills/*`, `docs/PROJECT_STATE.md`, and `docs/HANDOFF.md`.
  4. Declare `ITSAppUsesNonExemptEncryption = false` in `ios/LittleRhythmApp/Info.plist` (relies exclusively on Apple OS `CryptoKit`/`CommonCrypto` with zero bundled third-party crypto).
- **Consequences:** Eliminates AI context pollution from legacy web files, prevents TestFlight `"Missing Compliance"` stalls, enables deterministic 60-second handoffs across rotating Google AI Pro accounts, and preserves maximum data protection on locked phones.

### ADR-018: Five-Target `LittleRhythmCore` Modularization, Linux ARM64 Core Testing & Compile-Locked Widget Boundary
- **Status:** Accepted (Active — 2026-11-23)
- **Context:** Keeping all core domain math, formatting, widget bridge, SQLite3 storage, and Apple CryptoKit/CommonCrypto backup code in one monolithic SwiftPM target meant (1) `LittleRhythmWidgets` linked against SQLite3/storage code transitively, and (2) `swift test` could only run on expensive macOS CI runners (`$0.062/min`) instead of cheap ARM Linux runners (`$0.005/min`).
- **Considered Options:**
  - *(A) Five narrowly scoped SwiftPM targets (`RhythmDomain`, `RhythmContent`, `RhythmSharedBridge`, `RhythmStorage` + Linux `CSQLite`, `RhythmBackup` on Apple platforms) behind a thin `LittleRhythmCore` umbrella product and standalone `RhythmSharedBridge` product for Widgets.*
  - *(B) Keep monolithic `LittleRhythmCore` and rely solely on code-review discipline and macOS-only testing.*
- **Decision:** Adopt Option A:
  1. `RhythmDomain` imports `Foundation` only; `RhythmContent` imports `Foundation` + `RhythmDomain`; `RhythmSharedBridge` imports `RhythmDomain` + `RhythmContent` (zero `SQLite3`, zero `CryptoKit`); `RhythmStorage` isolates `SQLite3` (and Linux `CSQLite` system library) + `EventService` + CSV file writing; `RhythmBackup` isolates Apple `CryptoKit`/`CommonCrypto` backup encryption and importers.
  2. `LittleRhythmWidgets` links exclusively to the `RhythmSharedBridge` product (`LR_WIDGET_EXTENSION` compile flag), making `import SQLite3` or `SQLiteEventStore` physically impossible inside the widget target at compile and link time.
  3. Tier 2 CI (`ubuntu-24.04-arm`, `$0.005/min`) compiles and executes `RhythmDomain`, `RhythmContent`, `RhythmSharedBridge`, and `RhythmStorage` (real SQLite + `v1 -> v2` frozen migration + DST) tests on every push, while Tier 3 (`macos-26`) executes full 5-module tests including `RhythmBackup` plus iOS Simulator builds and `Release ZERO_LEAKS`.
- **Consequences:** Architectural boundaries are enforced by the Swift 6 compiler rather than prose, `LittleRhythmWidgets` carries zero SQLite linkage (eliminating `0xdead10cc` extension-lock risk by construction), and continuous core+storage verification runs on cheap ARM Linux CI with zero breaking changes to `LittleRhythmApp` imports.

### ADR-019: XcodeGen Single Source of Truth (`ios/project.yml`) & Gitignored `.xcodeproj`
- **Status:** Accepted (Active — 2026-11-23)
- **Context:** Keeping a hand-maintained `ios/LittleRhythm.xcodeproj/project.pbxproj` committed in Git created fragile UUID churn and blocked AI coding agents from safely decomposing oversized `LittleRhythmApp/Views/` files (`UtilitySheets.swift`, `HistoryView.swift`, `HomeView.swift`, `CaptureSheets.swift`, etc.) without editing raw `.pbxproj` sections.
- **Considered Options:**
  - *(A) Make `ios/project.yml` the sole source of truth via XcodeGen (`./scripts/gen-xcodeproj.sh`), untrack and gitignore `ios/LittleRhythm.xcodeproj/`, and generate + verify 3-config build-setting isolation (`Debug`, `BetaSynthetic`, `Release`) directly in CI.*
  - *(B) Keep `project.pbxproj` committed alongside `project.yml` and manually maintain both on every UI file split.*
- **Decision:** Adopt Option A:
  1. Bring `ios/project.yml` to 1:1 parity with the original Xcode targets, build settings (`TARGETED_DEVICE_FAMILY = 1`, `SUPPORTS_MACCATALYST = NO`, `SWIFT_EMIT_LOC_STRINGS = YES`, `ENABLE_USER_SCRIPT_SANDBOXING = YES`, explicit `SWIFT_ACTIVE_COMPILATION_CONDITIONS = $(inherited)` so `Config/*.xcconfig` flags are never shadowed), explicit SwiftPM product bindings (`LittleRhythmApp -> LittleRhythmCore`, `LittleRhythmWidgets -> RhythmSharedBridge`), `PrivacyInfo.xcprivacy` bundling in both app and widget extension, and shared `LittleRhythmApp` scheme attaching `LittleRhythmUITests`.
  2. Move default `DEVELOPMENT_TEAM = T6C984AD64` into `ios/Config/{Debug,BetaSynthetic,Release}.xcconfig` right above `#include? "../Local.xcconfig"` so personal sideloading works out of the box while gitignored `Local.xcconfig` overrides cleanly.
  3. Untrack `ios/LittleRhythm.xcodeproj/` and add it to `.gitignore`; run `./scripts/gen-xcodeproj.sh` automatically in `.github/workflows/ios-ci.yml` (Tiers 3 & 4), `.github/workflows/xcode27-readiness.yml`, and `ios/scripts/audit_copy_and_release.sh`.
- **Consequences:** Adding or splitting Swift files under `LittleRhythmApp/`, `LittleRhythmWidgets/`, or `LittleRhythmUITests/` requires zero `.pbxproj` edits, pull requests show clean YAML diffs for every target/setting change, and Tier 3 CI mechanically enforces 3-config flag isolation and `PrivacyInfo.xcprivacy` bundling on every PR.

### ADR-020: Pre-Migration SQLite Snapshots, Untrusted Import Size Bounds & Non-Guilt Last-Backup Visibility
- **Status:** Accepted (Active — 2026-11-23)
- **Context:** Because primary SQLite storage intentionally enforces `isExcludedFromBackup = true` (`ADR-004`, `ADR-017`), parents face silent data loss if they swap iPhones without exporting a manual backup. Additionally, future schema upgrades need an on-disk rollback safety net beyond SQLite transaction rollback, and untrusted import files (`.json`, `.mrbak`, `.csv`) previously loaded unbounded bytes into memory via `Data(contentsOf:)` before validation.
- **Decision:**
  1. Before migrating any existing on-disk SQLite database (`version > 0 && version < currentSchemaVersion`), automatically create a WAL-safe snapshot using SQLite's Online Backup API (`sqlite3_backup_*`) in the same `0o700` private Application Support directory (`little-rhythm.sqlite.pre-v<N>.bak`) with identical `FileProtectionType.complete` and `isExcludedFromBackup = true` attributes, expose `restoreLatestPreMigrationSnapshot(for:)`, and purge all pre-migration snapshots inside `eraseAllData()`.
  2. Enforce a strict `25 MB` upper bound (`BackupCrypto.maxInputBytes`) on all untrusted backup/CSV imports — checked via `URLResourceValues.fileSizeKey` before `Data(contentsOf:)` in `BackupImportSheets.swift` and enforced inside `BackupCrypto`, `JSONBackupCodec`, `LegacyWebImporter`, and `NaraHuckleberryCSVImporter`.
  3. Add backwards-compatible optional `lastBackupExportedAtUtc: Date?` to `UserPreferences` (zero schema bump) and surface a calm, non-guilt last-backup indicator + device-transfer note in Settings and `BackupImportSheet`.
- **Consequences:** Protects parents from silent phone-swap loss without weakening `isExcludedFromBackup = true` or introducing guilt copy, guards against malicious/oversized backup DoS before KDF/parsing, and ensures full local erase leaves zero residual snapshot files.

### ADR-021: Sleep-Safe Monotonic Active Timers & Boot-Session Reboot Fallback (SQLite Schema v3)
- **Status:** Accepted (Active — 2026-11-24)
- **Context:** Active Sleep and dual-side Breastfeeding timers previously relied solely on wall-clock `Date()` deltas (`now - startedAtUtc` / `now - lastResumedAtUtc`). Overnight NTP adjustments, manual clock corrections, or timezone/DST transitions could clamp elapsed time to `00:00`, inflate committed sleep/feed durations, or trigger `ValidationError.futureTimestamp` / `feedEndBeforeStart` when tapping Stop at 3 a.m.
- **Decision:**
  1. Pair a sleep-safe monotonic clock (`CLOCK_MONOTONIC_RAW` on Darwin / `CLOCK_BOOTTIME` with `CLOCK_MONOTONIC_RAW` fallback on Linux) with the kernel's anonymous boot-session UUID (`kern.bootsessionuuid` / `/proc/sys/kernel/random/boot_id`) in `RhythmDomain/MonotonicClock.swift` and `Clock.monotonicSample()`.
  2. Persist nullable monotonic anchor columns (`boot_session_id TEXT`, `started_monotonic_sec REAL` on `active_sleep_draft`; `boot_session_id TEXT`, `last_resumed_monotonic_sec REAL` on `active_feed_draft`) via an atomic, idempotent SQLite `v2 -> v3` migration (`PRAGMA user_version = 3`), automatically protected on disk by `ADR-020`'s WAL-safe `pre-v2.bak` snapshot. JSON backup format remains `schemaVersion = 2` because active drafts are local-only and excluded from backups.
  3. Compute live elapsed time, rollback checks, Rhythm chart live sleep intervals, Lock Screen Live Activity anchors, and commit bounds from the monotonic delta whenever `bootSessionId` matches the current boot session, falling back cleanly to wall-clock `startedAtUtc` / `lastResumedAtUtc` across device reboots or for legacy/imported drafts.
- **Consequences:** 3 a.m. active timers survive NTP jumps, screen lock/sleep, and EU/US DST shifts without jumping backward or corrupting durations; device reboots degrade gracefully to wall-clock deltas; zero PII is logged or persisted in the boot-session UUID; and primary DB protection (`0o700`, WAL, `synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`) remains unchanged.

### ADR-022: Late-2026 Deep-Research Roadmap Lock — Persistent `.p12` Cloud Signing, Class C Intent Spool, App Review Armor, Routine-Only CloudKit `CKShare` (`v1.1.0`) & Hard-Gated `Stage D` (`v2.0`)
- **Status:** Accepted (Active — 2026-11-24; supplements `ADR-015` and `ADR-017`, amends `ADR-016` for `v1.1+`)
- **Context:** Triangulating three independent November 2026 adversarial audits (App Store & iOS 26/27 hardware due diligence, Serbian *fizičko lice* / EU DSA / ZZPL / EU PLD `2024/2853` legal roadmap, and indie baby-tracker unit economics) surfaced six concrete findings before Milestone 2 (`ci/testflight-cloud-upload`):
  1. On stateless `macos-26` runners without a MacBook, pure Cloud-Managed signing hits Xcode 26.6–27.1's non-ASCII certificate Common Name NFC/NFD bug (`ITMS-90035`, `FB25351765` — triggered by `Kljajić`), strips `CODE_SIGNING_ALLOWED=NO` entitlements, and cannot create App Groups via API key.
  2. Under `.requiresAuthentication`, tapping a mirrored Live Activity on an unlocked Apple Watch executes `LiveActivityIntent.perform()` against a still-locked nightstand iPhone whose Class A (`FileProtectionType.complete`) SQLite keys evicted 10 seconds after lock, and `openAppWhenRun = false` is deprecated in iOS 26.
  3. Targeting Age Rating `4+`, shipping into France (`FR`) without an ANSSI declaration, and displaying clinical nouns (`"Nega i terapija"`, `"lek"`, dosing-like 30-min warning) create avoidable `2.3.6`, `1.4.1`/`1.4.2`, `5.1.1(ix)`, and French export-compliance friction on an Individual account.
  4. Commercially, Serbia's App Store bills in USD (`21.6%` national iOS share), `watchOS` carries disproportionate QA drag vs. ~31% Watch ownership, offline-only `v1.1` leaves a Day-1–14 couple-churn gap, and `v2.0` hosted Postgres sync requires `13.2k–24.4k` MAU once GDPR Art. 9 (*Lindenapotheke* `C-21/23`) and losing `"Data Not Collected"` are priced in.
- **Decision:**
  1. **Mac-Free Milestone 2 Signing (`ci/testflight-cloud-upload`):** Register `group.com.kljaja.littlerhythm` + both explicit App IDs once in iPad Safari; sign on `macos-26` with **1 persistent `-legacy` OpenSSL Apple Distribution `.p12` + 2 explicit App Store `.mobileprovision` profiles** + **Admin** App Store Connect API key (`xcodebuild -exportArchive`, `method: app-store-connect`, `destination: upload`), verifying `codesign --verify --strict`, NFC/NFD `csreq` parity (`FB25351765`), and `sips -g hasAlpha` before upload.
  2. **Nightstand Lock-Screen Reliability (Pre-Stage B Code PR):** Keep primary SQLite strictly at `FileProtectionType.complete` (`ADR-004`), add an `isProtectedDataAvailable` guard + **Class C (`completeUntilFirstUserAuthentication`) append-only `PendingIntentOps.jsonl` atomic spool** in private Application Support (replayed on next unlock; never ending a Live Activity when unspooled/uncommitted), and adopt iOS 26 `supportedModes`.
  3. **App Review, Territory, Hosting & EU PLD Armor:** Lock Category `Lifestyle` / `Reference`, Regulated Medical Device = `No`, **Age Rating = `9+`**, and **France (`FR`) v1.0 exclusion** pending ANSSI filing; queue a pre-Stage B UI-copy scrub (`"Nega i terapija"` -> `"Dnevna nega"` / `"Daily care notes"`, `"lek"` -> `"Lična beleška"` / `"Custom note"`, neutral double-tap debounce, keeping SQLite enum `'medication'` unchanged); use `Non-Trader` + 30-seat Public Link for TestFlight and *Pošta Srbije Poštanski fah* (or private Belgrade mailbox) + eSIM for EU-27 Trader status; host static Privacy + **Custom Supplemental Terms of Use** (incorporating Apple Standard EULA) + cookie-free/IP-stripped 2-question poll on **Cloudflare Pages**; and maintain a versioned **EU PLD (`2024/2853`) Release QA Register**.
  4. **`v1.1.0` Pro Re-Scope & `v2.0` Hard Gate (Amending `ADR-016`):** Cap `€0` `v1.0` at `4–6 weeks`; enroll in 15% Small Business Program `>= 6 weeks` pre-`v1.1`; **cut `watchOS` from `v1.1.0`**; price at **`$9.99 USD` RS** (`€12.99` HR/ME, `€24.99` EU/DACH, `£21.99` UK, `CHF 24–25` CH, `$24.99` US); add **opt-in Routine-Only CloudKit `CKShare` iOS-to-iOS Sync** (Feed/Sleep/Diaper timestamps only, **`Dnevna nega` & clinical notes physically excluded** to honor Guideline `5.1.3(ii)` while preserving `"Data Not Collected"` and `€0` server cost) + **Pumping/Milk-Stash Countdown** + **Newborn Weight Log** + **daytime-only (`07:00–21:00`) Pro overview**; and gate `v2.0` (`Stage D` hosted sync) behind **`>= 12,000–15,000` sustained MAU + priced smoke test + Serbian `d.o.o.` incorporation** + EU/UK Art. 27 Representatives + Android PWA.
- **Consequences:** Milestone 2 (`ci/testflight-cloud-upload`) has a deterministic Mac-free spec immune to `ITMS-90035` and cert-ceiling dead-ends, 3 a.m. Lock Screen & Watch taps preserve Class A DB security with zero dropped records, Individual-account App Review and post-Dec-9-2026 EU PLD risks are neutralized, and `v1.1.0` gains Day-1–14 household retention without servers or losing `"Data Not Collected"`.

### ADR-023: Post-`v1.0` Global Maternal UX Rationing, 4-Wave Feature Specifications (`v1.1`–`v2.0`), Privacy Vault Extensions & Schema `v4`–`v6` Contract
- **Status:** Accepted (Active — 2026-11-24; extends `ADR-010`, `ADR-018`, `ADR-020`, and `ADR-022`; canonical spec in [docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md](docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md))
- **Context:** Auditing the 146-source Global Maternal UX research report (`P1`–`P10` pragmatic wins, `B1`–`B10` breakthrough concepts, Top-24 3 a.m. searches, CHI 2025 / JMIR 2025 trials, and Japanese *Piyolog* / Korean *BabyTime* / German *Wochenbett* patterns) against our live `v1.0.0` codebase revealed high-leverage post-launch differentiators alongside four hidden traps: (1) duplicate pitches for features already on `main` (8s global Undo, 6 `AppIntents`, `RhythmSharedBridge`), (2) bundled proposals pairing valuable UX with patronizing or unsafe mechanics (`B6b` counting 25+ app opens to prompt skipping logs, `P9` 7-day inactivity popups, `P6b` WCAG-failing pure dark red, standalone `B9` commute checklists), (3) `FileProtectionType.complete` locked-phone constraints on `P5` Control Center controls, and (4) Guideline `1.4.1` / `5.1.3(ii)` sensitivity around maternal recovery, allergen, and fever comfort logs.
- **Decision:**
  1. **Keep `v1.0.0` 100% Frozen & Permanently Ban 9 Anti-Features:** Freeze `v1.0.0` (`SQLite v3`, `Backup v2`) for TestFlight and pilot sign-offs. Permanently ban wake-window alarms, generative AI chatbots, social feeds, "stormy leap" countdowns, `"100 foods"` streaks, core-log paywalls, dosing calculators/alarms, mandatory forms/accounts, and algorithmic app-open compulsion popups (`B6b`) or inactivity nags (`P9` popup); cut standalone `B9` (folding 1 FIFO freezer cue into `P4`) and replace pure red (`P6b`) with a `>= 7:1` WCAG-verified *Warm Candlelight Amber* theme (`B1` StandBy provides hardware OLED Red Mode natively).
  2. **Lock the 4-Wave Rationed Post-`v1.0` Release Plan:**
     - **`v1.1.0` (*3 a.m. Bedside Mastery & `Mali Ritam Pro`*, `SQLite v3 -> v4`, `Backup v3`):** Free `B1` StandBy Nightstand widget, `P1` 1-tap + context-menu *Repeat Last Entry* (`AX5`-accessible), `P6a` *Forgotten Timer* in-app trim (zero push alarms), `P3` 3 a.m. *Ask Pediatrician / Patronažna* pad, `B6a` user-chosen *Rough Night Quiet Mode*, `P2` custom logical day-start (`06:00`/`07:00`) + partial-day average exclusion, `B5` *PURPLE Crying Grounding* (10-min bare-crib reset + haptics), `P9` quiet category toggles, `P8` free Expressed Milk Safety card in `Za smenu`, and `P5` `@available(iOS 18.0, *)` `ControlWidget` bridged via `ADR-022`'s Class C `PendingIntentOps.jsonl` spool — paired with StoreKit 2 `Mali Ritam Pro` (`ADR-022` Routine-Only `CKShare`, `P3` Checkup PDF section, `P6b` Warm Amber theme, `P8` multi-role handoff templates, and `P10a` Twin Split-Bar).
     - **`v1.2.0` (*Midnight Science Moat & Mother's Care*, `SQLite v4 -> v5`, 100% `FreeCore`):** `B2` 24-card offline *3 a.m. Panic Decoder* (batched for Pediatrician + *Patronažna* sign-off), `B3` shareable bilingual *Gentle Science Cards for Family* (`promaja`, water/tea `<6m`, `široki povoj`, safe sleep), `B4` *Mamin mirni kutak* (*Wochenbett* comfort chips + 1-tap partner signal), and `P7a` 1-tap Quick-Memo chips.
     - **`v1.3.0` (*Months 5–18 Lifecycle & Optional `watchOS`*, `SQLite v5 -> v6`, `Backup v4`):** `B8` `"Pojačano praćenje i udobnost"` 48–72h factual temp/hydration/comfort log (zero dosing/clinical nouns), `B7` Big-9 Allergen & custom food log with **Hard Reaction Exclusion Lock** (core free; 1-page `allergistPDF` in `Pro`), `P4` opt-in Chained Triple-Feed `episode_id` + FIFO stash batches, and optional `watchOS` Pro companion with `P10b` UUID-idempotent `WatchConnectivity` queue.
     - **`v1.4.0` -> Hard-Gated `v2.0.0`:** `B10` on-device printable *Boshi Techo* Year-One Keepsake PDF (`Pro`, transient `PhotosPicker` only — **zero photos stored in SQLite/backups**), followed by `P10c` `PiyoSup` zero-email scoped sync **only** if all `ADR-022` `Stage D` gates (`>= 12k–15k MAU` + priced smoke test + Serbian `d.o.o.`) pass.
  3. **Enforce 8-Surface Privacy Vault Isolation, Expand-Only Migrations & Zero-PII Logging:** Isolate `B4` (*Mamin mirni kutak*), `P3` questions, `B8` temperature logs, and `B7` reaction notes alongside `Dnevna nega` — **physically excluding all five from `v1.1` CloudKit `CKShare` (`Guideline 5.1.3(ii)`), `Za smenu`, `Razglednica`, Widgets, and Live Activities**; mandate `ADR-020` `pre-v<N>.bak` snapshots on every `v3 -> v6` bump; and forbid logging search queries, questions, comfort chips, allergens, temperatures, volumes, or notes in `DiagnosticsManager` (`OSLog`).
- **Consequences:** Gives Accounts A, B, and C a single unambiguous engineering blueprint (`ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`) from `v1.1` through `v2.0` without risking `v1.0.0` launch velocity, Quiet Bedside Notebook simplicity, WCAG contrast, or `"Data Not Collected"` compliance.

### ADR-024: Calm Premium Design Direction (v3 — Motion, Haptics, Rounded Type, Category Tints, Warmer Night & Animated Mascot)
- **Status:** Accepted (Active — 2026-11-25; builds on and supersedes the visual/motion/palette/illustration clauses of `ADR-008` and `ADR-009`; canonical design spec in [docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md](docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md); mascot spec in [../design/mascot/README.md](../design/mascot/README.md))
- **Context:** Mali Ritam's v2 "Quiet Bedside Notebook" UI is fast, legible, and calm at 3 a.m., but visually too plain to spark warmth and everyday delight for tired mothers. At the same time, prior repo rules explicitly banned bouncy springs (`<= 0.28 s` low-overshoot only, *"Never bounce, pulse, or flash"*), rounded display type, category tints on Home, and all illustrations — so implementing a richer feel without rewriting governance first would cause every UI agent to refuse or drift inconsistently. The Product Owner (Luka) therefore adopted **"Calm Premium"** (v3): preserve the quiet bedside notebook base (warm linen, botanical green, hairline ledgers, 2-tap logging, WCAG/AX5/Reduce Motion floor, zero third-party SDKs) while layering disciplined indie craft (playful spring motion, mapped CoreHaptics + sensory feedback, SF Pro Rounded titles & numbers, soft category tints, a warmer/dimmer 3 a.m. Night v3 palette, and an animated gender-neutral hedgehog mascot on empty/waiting/onboarding surfaces). **Build #1 (first TestFlight) includes the Calm Premium redesign** — there is no separate as-is Build #1 and no `release/build-1` freeze.
- **Recorded Founder Decisions (2026-11-25, verbatim from [`docs/FOUNDER_DECISIONS.md`](../docs/FOUNDER_DECISIONS.md) Row 7):**
  1. Scope: Build #1 (first TestFlight) includes the Calm Premium redesign; no separate as-is build.
  2. Direction: Calm Premium — keep the notebook base, add delight with motion, haptics, mascot and type.
  3. Mascot: AI-generated mascot with 30+ prompts and a style mix (Raroque method: many prompts, style mixing, curate; gender-neutral, not a baby). Chosen character: gouache hedgehog 02 (cream-faced sitting hedgehog, sage/slate spines, terracotta belly; sleeping is the signature pose). Animation is SwiftUI-layer only. Note: agents can't run image generation in-repo; Phase 0 must define a mascot spec + prompt pack + asset pipeline (vector/PDF or PNG frames in Assets.xcassets, SwiftUI-layer animation). Source JPEGs already exist off-repo at `/workspace/mascot-candidates/hedgehog02-states/`; do not commit them in Session 1. Session 11 converts founder deliveries from `design/mascot/incoming/` into Assets.xcassets.
  4. Motion: Playful, bouncy like Raroque's Luna (animated tabs, bouncy springs, symbol effects) — but MUST honor Reduce Motion, ADHD-calm/no flashing, a11y audit, and the 2-tap save rule. Define numbers (spring response/bounce per interaction class, durations, haptic map).
  5. Type: SF Pro Rounded for titles and numbers, SF Pro body (Dynamic Type only, monospacedDigit on numbers).
  6. Colors: Evolve current linen/green/terracotta with soft category tints (keep contrast verification).
  7. CI: $0, wait for quota reset (so apply the CI budget change: macOS tiers manual-only; Tier 4 should also produce a simulator screen recording for motion review). Visual checks are BLOCKED until reset/TestFlight.
  8. France: keep excluded as recorded.
  Defaults (not asked, use recommended): SF Symbols with one disciplined weight + filled-when-selected tabs on the native iOS 26 Liquid Glass tab bar; dark mode kept and tuned warmer/dimmer for 3am; no sounds; haptic map on existing NurseryHaptics + toggle; one session at a time, A-heavy, C reviews each A PR.
  9. Gate (adopted Recommended, 2026-11-25): Night calm window `21:00–07:00` (bounce × 0.5, no mascot idle) = Yes. Mascot save-moment peek = allowed but optional, decided in Session 11. Radii = 20 pt containers / 12 pt controls. Night v3 palette = slightly warmer/dimmer values with contrast proof.
  10. Tab bar (2026-11-25): Keep the native iOS 26 Liquid Glass tab bar; add the filled icon and a single bounce when switching tabs.
  11. Mascot placement (Luka, 2026-11-25): "I love the hedgehogs, especially the sleeping one. Use them as much as possible and animate them. Follow Raroque's guide: waiting screens and empty data must never be boring, use our animated mascot." Concretely: the mascot (gouache hedgehog 02) is a core brand element. Show it animated (SwiftUI-layer breathe, blink via eyelid overlay on idle, gentle wave, sleeping breathing with drifting dots) on EVERY empty state, loading/waiting state, onboarding, first-run, backup/export progress, the Ritam "not enough data yet" state, and Nauka empty states. Sleeping is its signature pose, used at night and on sleep-related empties. Keep the same a11y rules (accessibilityHidden, static under Reduce Motion, max one continuously animated element per screen, night-calm damping). Home: keep the mascot off the main logging surface so the 2-tap logging stays clean, but allow it on Home's empty/first-day state (no entries yet). Widgets, Live Activities, exports, and `Dnevna razglednica` stay mascot-free in this redesign. Future: the mascot should later appear in widgets (and possibly Live Activities) as a planned future item, with its own ADR when we get there; that work is not in this redesign's scope.
- **Decision (Normative Numeric Specification):**
  - **(a) Motion Tokens (SwiftUI iOS 17+ APIs):**

    | Token | Use | Curve / Parameters | Reduce Motion Fallback |
    |---|---|---|---|
    | `press` | Any button press | `spring(duration: 0.22, bounce: 0)`, scale `0.96` | opacity `0.85`, no scale |
    | `select` | Chips, segmented controls, nursing side switch, day strip, filters | `spring(duration: 0.32, bounce: 0.18)` | crossfade `0.15 s` |
    | `tab` | Luna-style tab page change | `spring(duration: 0.42, bounce: 0.22)`, content offset `28 pt` toward the new tab index + opacity `0 -> 1`; tab icon outline -> `.fill` + `.symbolEffect(.bounce, value:)` | crossfade `0.2 s`, no symbol bounce |
    | `appear` | Cards, list inserts, sheet content | `spring(duration: 0.45, bounce: 0.25)`, stagger `0.04 s`/item, max `5` staggered items, only on first appear per launch (never on every tab switch) | opacity only or none |
    | `celebrate` | Durable save signature moment | Keyframes, total `<= 0.7 s`: scale `1 -> 1.12 -> 0.98 -> 1`, `spring(duration: 0.5, bounce: 0.35)`; symbol replace (e.g., `plus` -> `checkmark`) via `.contentTransition(.symbolEffect(.replace))` | checkmark crossfade `0.2 s` |
    | `number` | Every changing number / timer | `.contentTransition(.numericText())` + `spring(duration: 0.35, bounce: 0.1)` + `.monospacedDigit()` | no transition |
    | `draw` | `Ritam` arcs & charts | `easeOut(duration: 0.7)`, stagger `0.03 s`/arc, once per day selection | instant |
    | `idle` | Mascot only (onboarding / empty / waiting states) | Breathe scale `1.0 <-> 1.02` over `3.2 s` `easeInOut` repeat; blink every `4–7 s` (eyelid overlay crossfade `0.12 s`) | static |
    | `timerActive` | Active timer indicator only | Opacity `1.0 <-> 0.75` over `2.4 s` | static |

    - **Global Motion Caps:** `bounce <= 0.35`; zero luminance change faster than `3x/s` (no flashing / strobe); zero repeating animations with period `< 2.0 s`; at most **one** continuously animated element visible on screen at any time; zero motion that delays or blocks the 2-tap save path (save never awaits an animation; input stays immediately responsive); explicit `.animation(_:value:)` only (never bare `.animation(_:)`).
    - **Night Calm Window (`21:00–07:00` local time — Adopted):** Multiply spring `bounce` by `0.5`, disable mascot `idle` breathe/drift loops (keep gentle `4–7 s` blink only), and disable `appear` stagger (`0 s`).
  - **(b) Haptic Map (`NurseryHaptics` + Single Settings-Gated Wrapper):**
    - Every haptic trigger — including SwiftUI `.sensoryFeedback(...)` — MUST pass through one wrapper modifier/helper gated by the existing `"Taktilni odziv"` / `"Tactile feedback"` Settings toggle (`hapticsEnabled`). When disabled, zero haptics fire.
    - **Mapping:** selection (chips, steppers, side switch, day strip, filters) -> `.sensoryFeedback(.selection)`; tab change -> `.impact(weight: .light)`; timer start/stop -> `NurseryHaptics.playSleepStarted` / `playSleepStopped` (and equivalent breastfeeding timer start/stop calls); durable save -> `NurseryHaptics.playFeedSaved` / `playDiaperSaved` fired **exclusively** after durable SQLite commit; undo -> `NurseryHaptics.playSoftTick`; destructive confirm -> `.sensoryFeedback(.warning)`; error -> `.sensoryFeedback(.error)`.
    - **Forbidden Haptics:** NEVER fire haptics on scroll, 1-second timer ticks, `appear` animations, or mascot `idle` loops.
  - **(c) Typography:**
    - Titles (`.largeTitle`, `.title2`, `.title3`, and `.headline` when used as a title) and **all numbers** use `.fontDesign(.rounded)` (SF Pro Rounded, `.semibold` / `.bold`).
    - Body copy, labels, and secondary metadata remain default SF Pro.
    - All numbers, timestamps, durations, volumes, and axis readouts MUST carry `.monospacedDigit()`.
    - Dynamic Type text styles only (zero fixed pixel font sizes); maximum `2` font weights per screen aside from `1` hero number; zero ALL CAPS badges or headings; verify Serbian diacritics `č ć š ž đ` at every weight through `AX5`.
  - **(d) Color Palette (Day Unchanged + Warmer/Dimmer Night v3 + Soft Category Tints with WCAG 2.1 Proofs):**
    - Keep Day (`Jutarnji lan`) base tokens unchanged (`background #F7F4EF`, `surface #FCFBF8`, `elevatedSurface #EFEAE1`, `border #DDD5C7`, `primaryText #212B2A`, `secondaryText #3B4D49`, `accent #216052`, `onAccentText #FFFFFF`, `warningAccent #9E3B2B`).
    - Adopt **Night v3 (`Noćni mir` — warmer/dimmer for 3 a.m.)** in Session 5 (and update `LatestLedgerWidget.swift` `WidgetNotebookPalette` in lockstep so `scripts/lint-copy.py` widget parity stays green):
      `background #101413`, `surface #161B1A`, `elevatedSurface #1D2422`, `border #2C3532`, `primaryText #E4E6E1`, `secondaryText #A3AEA7`, `accent #98D1BA`, `onAccentText #101413`, `warningAccent #E08A79`, `chartDaySleep / chartDiaperWet #98D1BA`, `chartNightSleep #8BA9BC`, `chartFeedMarker / chartDiaperDirty #E29E78`.
    - **Night v3 Base Contrast Proofs** (computed via WCAG 2.1 `_contrast_ratio` in `scripts/lint-copy.py`):
      - `primaryText` (`#E4E6E1`) on `background` (`#101413`) = **`14.76:1`**, on `surface` (`#161B1A`) = **`13.85:1`**, on `elevatedSurface` (`#1D2422`) = **`12.58:1`** (all `>= 4.5:1`).
      - `secondaryText` (`#A3AEA7`) on `background` = **`8.10:1`**, on `surface` = **`7.60:1`**, on `elevatedSurface` = **`6.91:1`** (all `>= 4.5:1`).
      - `accent` (`#98D1BA`) on `background` = **`10.75:1`**, on `surface` = **`10.09:1`**, on `elevatedSurface` = **`9.16:1`** (all `>= 4.5:1`); `onAccentText` (`#101413`) on `accent` = **`10.75:1`** (`>= 4.5:1`).
      - `warningAccent` (`#E08A79`) on `background` = **`7.14:1`**, on `surface` = **`6.70:1`**, on `elevatedSurface` = **`6.09:1`** (all `>= 4.5:1`).
      - Chart tones on Night v3 `surface`: `chartDaySleep`/`chartDiaperWet` = **`10.09:1`**, `chartNightSleep` = **`7.05:1`**, `chartFeedMarker`/`chartDiaperDirty` = **`7.79:1`** (all `>= 3.0:1`).
    - **Soft Category Tints (~12% solid hex blends derived from `chartFeedMarker`, `chartDaySleep`/`chartDiaperWet`, `chartNightSleep` toward `surface`):**

      | Category | Day `tint*` | Day `tint*Ink` | Day `primaryText` / `tint` (`>=4.5`) | Day `ink` / `tint` (`>=3.0`) | Day `ink` / `surface` (`>=3.0`) | Night v3 `tint*` | Night v3 `tint*Ink` | Night `primaryText` / `tint` (`>=4.5`) | Night `ink` / `tint` (`>=3.0`) | Night `ink` / `surface` (`>=3.0`) |
      |---|---|---|---|---|---|---|---|---|---|---|
      | Feed (`tintFeed`) | `#F2E7E0` | `#944926` | `11.97:1` | `5.33:1` | `6.26:1` | `#2E2B25` | `#E29E78` | `11.22:1` | `6.31:1` | `7.79:1` |
      | Diaper (`tintDiaper`) | `#E2ECE7` | `#216052` | `12.04:1` | `6.08:1` | `7.10:1` | `#26312D` | `#98D1BA` | `10.71:1` | `7.80:1` | `10.09:1` |
      | Sleep (`tintSleep`) | `#E4E9EE` | `#3B505C` | `11.91:1` | `6.91:1` | `8.16:1` | `#232B30` | `#8BA9BC` | `11.44:1` | `5.82:1` | `7.05:1` |

    - **Allowed Tint Surfaces:** Icon chips, quick-capture tiles, `Zapisi` row category icons, and `Ritam` summaries/charts. **Forbidden:** Full-screen tinted backgrounds, gradients, neon accents, or gendered pink/blue themes.
  - **(e) Shape & Layout:**
    - Exactly **two** corner radii: **`20 pt`** for containers (cards, ledger surfaces, summary blocks) and **`12 pt`** for controls (buttons, segmented controls, input fields); chips remain `.capsule`. Inner corner radius MUST always be strictly less than outer container radius.
    - Spacing scale unchanged: `4 / 8 / 12 / 16 / 20 (screenInset) / 24 / 32 pt`.
    - Shared surface + `1 pt` hairline dividers remains the default for ledgers; at most **one** elevated (shadowed) element per screen; **one** dominant focal element per screen.
  - **(f) Icons & Tab Bar:**
    - SF Symbols only; one disciplined weight per context (`.regular` in lists/rows, `.semibold` in primary actions); `.symbolRenderingMode(.hierarchical)` for category icons.
    - Keep the native **iOS 26 Liquid Glass tab bar** as-is (Founder Decision #10); render tab icons as outline when unselected -> `.fill` when selected, with a single `.symbolEffect(.bounce, value:)` on tab switch (suppressed under Reduce Motion).
  - **(g) Home (`Početna`) Amendment:**
    - **Allowed:** One observational `"Danas"` summary block whose dominant element is a large SF Pro Rounded relative time (e.g., `"Poslednji podoj · pre 1 h 20 min"`), secondary diaper/sleep observational lines, and `"—"` when sparse; category-tinted quick-capture tiles; motion per ADR-024 tokens; animated mascot ONLY on Home's empty/first-day state (zero entries yet).
    - **Still Banned on Home:** Mascot/illustrations on the main logging surface once entries exist, greetings or motivational hero banners, progress rings/gauges, gradients, confetti, streaks, daily targets, and grading badges.
  - **(h) Mascot Rules (`design/mascot/README.md`):**
    - Locked character: **gouache hedgehog 02** (gender-neutral, not a baby, sleeping is signature pose).
    - Core brand element shown animated (SwiftUI-layer breathe, eyelid-overlay blink on idle, gentle wave, sleeping breathe with drifting dots) on **every** empty state, loading/waiting state, onboarding, first-run, backup/export progress, `Ritam` "not enough data yet" state, `Nauka` empty states, and Home's empty/first-day state (no entries yet).
    - Keep off Home's main logging surface so 2-tap logging stays clean. Excluded from Widgets, Live Activities, exports, and `Dnevna razglednica` in this redesign (**Future:** widgets and possibly Live Activities are a planned later item with its own ADR, out of this redesign's scope).
    - Optional small "save-moment peek" inside capture sheets is allowed but deferred to Session 11.
    - Accessibility & hygiene: always `.accessibilityHidden(true)`, static under Reduce Motion, max `1` continuously animated element per screen, Night Calm (`21:00–07:00`) damping applied, day + night variants, Apple-native SwiftUI rendering only (zero Lottie/Rive/GIF decoders or third-party SDKs).
  - **(i) Sound:** Zero UI sounds in v1 (nothing that could wake a baby at 3 a.m.).
  - **(j) Unchanged Non-Negotiable Invariants:** 2-tap feed/diaper save, `>= 52 pt` primary action rows & `>= 44 × 44 pt` minimum hit targets, `AX5` Dynamic Type reflow, WCAG `>= 4.5:1` / `>= 3.0:1` contrast, `@Environment(\.accessibilityReduceMotion)` honoring, edit/delete never hidden solely behind swipe or long-press, zero third-party SDKs / zero outbound network calls, strict bilingual `sr-Latn` (Ekavica) + `en` parity, 3-layer pediatric trust separation (zero clinical verdicts/streaks/guilt), Class A primary SQLite (`ADR-004`/`ADR-017`/`ADR-021`), private `Dnevna nega` isolation, and `ITSAppUsesNonExemptEncryption = NO`.
- **Consequences:** Accounts A, B, and C have one unambiguous numeric contract for Sessions 2–14 before Build #1 ships to TestFlight; deterministic contrast enforcement (`scripts/lint-copy.py`) scales automatically to the new category tints and Night v3 palette in Session 5; and zero existing privacy, accessibility, or clinical invariants are weakened.

---

## ADR-025 — Tactile, Haptic & Canvas Craft v4 (Pre-Build-#1 ADA Polish)

- **Date:** `2026-11-26`
- **Status:** Accepted (supersedes selected `ADR-024` boxed-Home, `420 ms` modal save hold, point-only haptic, bouncy-chip/counter, and top Undo banner clauses; all other `ADR-024` palette, typography, mascot, contrast, and privacy invariants remain intact)
- **Context:** After landing `ADR-024` Sessions 1–14 (`#31–#47`) and simulator preview CI (`#48`), Product Owner review identified five remaining "AI-assembled" structural and tactile seams before TestFlight Build #1: (1) vertical "card soup" on `Početna` (6–7 stacked `1 pt`-bordered containers and concatenated prefix+time `.title2` hero text), (2) a `420 ms` post-commit modal freeze in `SaveMomentButton` paired with a layout-shifting top `VStack` `UndoBannerView` outside thumb reach, (3) `NurseryHaptics` missing `playsHapticsOnly = true` (risking nursery white-noise `AVAudioSession` conflicts), lacking `.hapticContinuous` envelopes, and lacking `21:00–07:00` sharpness clamping below the ~160 Hz wooden-nightstand resonance peak, (4) `HomeView` wrapping its entire `ScrollView` in a `1.0 s` `TimelineView` plus over-bouncy routine toggle/counter springs, and (5) zero `StoreKit` App Store review prompting or local UX friction telemetry for the closed TestFlight pilot.
- **Decision (`Founder Decision #9`, `2026-11-26`; detailed PR specs in `docs/design/TACTILE_CRAFT_V4_ROADMAP.md`):**
  1. **Canvas-First `Početna` & Tactile 3-Pad Bedside Instrument Deck (`CRAFT-004`):**
     - **Unbox Passive Telemetry:** Strip outer `1 pt` card boxes from `"Danas"` (`HomeDanasBlock`) and `"Poslednji zapisi"` (`HomeRecentEntriesSection`) so read-only telemetry sits directly on the raw `#F7F4EF` Day / `#101413` Night v3 canvas, separated by `24–32 pt` section rhythm and quiet `0.5 pt` (`1 / displayScale`) hairline dividers.
     - **`3:1` Hero Typographic Contrast:** Split `"Poslednji podoj"` / `"Last feed"` into a quiet `.subheadline` header stacked above a bold `.largeTitle` (`38–44 pt` Dynamic Type) SF Pro Rounded `.monospacedDigit()` hero elapsed readout (`pre 1 h 20 min`, `"—"` when empty).
     - **Tactile 3-Pad Deck:** Replace the 3 stacked settings-like rows in `HomeQuickCaptureActions` with a thumb-reachable **3-Pad Bedside Instrument Deck**: one prominent full-width `Hranjenje` pad (`68–72 pt` height) above a symmetrical 2-up `Pelena` | `Spavanje` row (`68–72 pt` height, `10–12 pt` gutter; automatically stacking vertically via `ViewThatFits` / `dynamicTypeSize.isAccessibilitySize` at `AX5`). Differentiate interactive pads from the borderless canvas via category-tinted tonal fill, an ultra-subtle `0.5 pt` top-edge specular rim in Night mode (`Color.white.opacity(0.08)` — zero full-surface gradient), concentric inner geometry (`12–16 pt` `< 20 pt`), and immediate `80 ms` (`scale 0.97`) touch-down compression.
  2. **`0 ms` Commit-First Save Choreography & Floating Thumb-Zone Undo Capsule (`CRAFT-001`, `CRAFT-003`):**
     - **Zero Modal Hold:** Remove the `420 ms` post-commit wait in modal `SaveMomentButton` flows: commit to SQLite WAL at `0 ms`, fire the post-commit `CoreHaptics` envelope immediately, and invoke `dismiss()` at `0 ms` so half-sheet clearance, Home `.numericText()` roll (`+60 ms`), and Undo pill arrival (`+110 ms`) read as one continuous gesture.
     - **Root Floating Undo Capsule (`UndoToastHost`):** Remove the layout-shifting top Undo bar in `RootView` and mount a single `.overlay(alignment: .bottom).zIndex(999)` capsule above the tab bar (never `.safeAreaInset`, `.tabViewBottomAccessory`, or `UIWindow` hit-test hacks). Use `#available(iOS 26, *)` `.glassEffect(.regular, in: .capsule)` matching the native Liquid Glass tab bar, with an opaque `palette.elevatedSurface` + `0.5 pt` `palette.border` `.capsule` fallback on iOS 17–25.
     - **Toast Physics, Coalescing & A11y:** Asymmetric transitions — enter `spring(duration: 0.35, bounce: 0.16)` (`offset y: 28 -> 0`, `scale 0.94 -> 1.0` anchored `.bottom`, `opacity 0 -> 1`) and exit `easeOut(duration: 0.18)` (`0` bounce); `160 ms` `.opacity` crossfade under `Reduce Motion`. Support upward rubber-banding (`c = 0.55, d = 60 pt`) and 1:1 downward flick/drag dismissal (`>= 24 pt` OR `velocity > 110 pt/s`; `spring(duration: 0.25, bounce: 0.15)` snap-back), `>= 56 × 44 pt` `"Poništi"`/`"Undo"` hit target inside a `42–44 pt` capsule, in-place rapid-fire coalescing (`1.035x` pulse + `.symbolEffect(.replace.downUp.byLayer)`), `4.5 s` timeout (`9.0 s` under VoiceOver / Accessibility sizes, paused during drag or background), `+150 ms` `.high` priority `AccessibilityNotification.Announcement`, and a Home `.accessibilityAction` rotor entry.
  3. **Audio-Safe Sculpted `CoreHaptics` & Nightstand Resonance Clamp (`CRAFT-001`, `CRAFT-002`):**
     - Set `engine.playsHapticsOnly = true` **before** `start()`, keep `isAutoShutdownEnabled = true`, and `prewarm()` on `scenePhase == .active` so nursery white-noise playback is never interrupted.
     - Implement **6 distinct tactile envelopes** (`<= 140 ms`, `>= 5 ms` transient/continuous clearance): *Feed Warm Cushioned Lock* (`55 ms` continuous swell + `60 ms` lock transient), *Diaper Cat-Paw Twin Detent* (`0 ms` + `72 ms` transients), *Sleep Start Exhale Settle* (`135 ms` downward-sharpness continuous), *Sleep Stop Gentle Wake Lift* (`70 ms` swell + `76 ms` release transient), *Undo Reverse Pull-Back* (`0 ms` catch + `24–112 ms` downward pitch-decay continuous), and *Daytime-Only Primary Pad Pre-Travel* (`I = 0.26, S = 0.18` on the 3 Home bedside pads only, suppressed `21:00–07:00`).
     - **Dual-Axis Night Calm (`21:00–07:00`) Haptic Transform:** Clamp `hapticSharpness <= 0.20–0.28` (~85–115 Hz, safely below the ~160 Hz LRA nightstand buzz peak) and scale `hapticIntensity * 0.60` (`0.24` floor), gated through the single `"Taktilni odziv"` Settings toggle; deduplicate `AppStore` nursing timer ticks.
  4. **Kowalski Frequency-Gated Motion & `120 Hz` Leaf Timer Isolation (`CRAFT-001`, `CRAFT-003`):**
     - Isolate `1.0 s` `TimelineView` updates into leaf `LiveElapsedText` views (`HomeView` outer relative-time cadence relaxes to `60.0 s`).
     - Update `MotionResolver`: `press` -> `easeOut(duration: 0.08)` (`scale 0.97`), `select` -> zero-bounce `spring(duration: 0.22, bounce: 0.0)`, `number` -> zero-bounce `spring(duration: 0.28, bounce: 0.0)` with `.contentTransition(.numericText(countsDown:))`, icon swaps -> `.symbolEffect(.replace.downUp.byLayer)`, and `Reduce Motion` -> `160 ms` `.easeOut` crossfades + static semantic active-timer indicator (keeping sculpted save haptics active).
  5. **Zero-SDK 14-Day Friction Detectors, Smart Bottle Default & Ethical `4.9★` Review Engine (`CRAFT-001`, `CRAFT-005`):**
     - Maintain rolling 14-day on-device aggregate UX friction counters (`rapid_undo < 8 s`, `sheet_abandonment > 2.5 s`, `immediate_post_save_edit < 60 s`, `double_tap_debounce < 1.2 s`, `night_friction` bucket — zero baby PII/notes/timestamps exfiltrated) to (a) suppress `requestReview()` for `48 h` after any friction/error and (b) append an opt-in, user-previewed UX Health line in `FeedbackSheet` during TestFlight; persist last-used bottle `mL` locally as smart default.
     - Comply strictly with App Review Guidelines `5.6.1`, `3.2.2`, and `5.6.3`: expose permanent un-gated Settings rows for `"Write to the maker"` (`FeedbackSheet`) and `"Rate on the App Store"` (`?action=write-review`), and trigger `@Environment(\.requestReview)` automatically only during calm daytime moments (`09:00–19:00`, `>= 7` active days, `>= 15` logged events, `0` active timers, `48 h` friction-free, `>= 90 d` version cooldown, `2.0 s` settle delay).
- **Consequences:** All 5 pre-Build-#1 PRs (`CRAFT-001` .. `CRAFT-005`) stay strictly lane-isolated (`Account B` Core/State -> `Account A` Haptics/Toast/Home/Review, `<= 400` net Swift LOC per PR), preserve `iOS 17.0+` compatibility, `"Data Not Collected"`, `54/54` WCAG contrast checks, and XCUITest selectors, and ship inside **TestFlight Build #1**.
