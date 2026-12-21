# 05 — End-to-End Engineering, Observability, QA, CI/CD & Operations Standards

This document establishes the production engineering standards that make **Mali Ritam / Little Rhythm** maintainable, testable, observable without PII leakage, and safe to scale across future releases and contributors.

---

## 1. Build Configurations & Environment Isolation

Configure **three explicit Xcode build configurations** in `ios/project.yml` backed by `.xcconfig` files under `ios/Config/`:

| Configuration | Bundle ID | Compiler Flags | Purpose & Hard Isolation Rules |
|---|---|---|---|
| **`Debug`** | `com.kljaja.littlerhythm.dev` | `DEBUG`, `LR_ALLOW_SYNTHETIC_FIXTURES` | Local Xcode development, previews, unit tests, simulator screenshot/UI testing (`-UITestResetLocalData`, `-UITestSeedScenario <name>`). |
| **`BetaSynthetic`** | `com.kljaja.littlerhythm.beta` | `LR_BETA_SYNTHETIC`, `LR_ALLOW_SYNTHETIC_FIXTURES` | Internal TestFlight visual/usability testing with synthetic data reset support. Visually distinct beta icon badge; separate Keychain/App Group suffix (`group.com.kljaja.littlerhythm.beta`). |
| **`Release`** | `com.kljaja.littlerhythm` | *(none — strict production)* | App Store & real-device production builds. **`LR_ALLOW_SYNTHETIC_FIXTURES` is undefined** — launch-argument seeders, fixture loaders, and demo data code paths are **completely compiled out**. |

### Mandatory Security Compilation Checks
- `SyntheticFixtures` lives inside `LittleRhythmCoreTests` (or `#if LR_ALLOW_SYNTHETIC_FIXTURES` for UI test harnesses) and is **never** reachable in `Release`.
- CI runs a post-archive binary/string audit verifying zero test secrets, zero URL debug flags, and zero forbidden clinical/gendered strings in the `Release` bundle.

---

## 2. Zero-PII Observability & Crash Diagnostics

To preserve Apple’s **`Data Not Collected`** privacy posture while maintaining production-grade diagnosability:

1. **Structured Redacted Logging (`OSLog.Logger`):**
   - Subsystem: `com.kljaja.littlerhythm`
   - Categories: `storage`, `migration`, `timers`, `backup`, `importer`, `widgets`, `liveActivity`, `lifecycle`.
   - **Hard Redaction Rule:** NEVER log event timestamps, volumes, baby nicknames, birth dates, notes, care item names, or file contents. Log ONLY structural event types, error codes, schema versions, and integer row counts (`logger.error("Migration v1->v2 failed code=\(code, privacy: .public)")`). Any contextual diagnostic identifier uses `privacy: .private`.
2. **Apple-Native Crash & Performance Telemetry (`MetricKit`):**
   - Implement a lightweight `MXMetricManagerSubscriber` in `LittleRhythmApp` (`DiagnosticsManager`) that logs anonymized OS-level crash/hang/launch-time summaries locally via `os.Logger` (and Apple App Store Connect Xcode Organizer automatically aggregates opt-in OS crash reports with zero third-party SDKs!).
3. **User-Initiated Zero-PII Diagnostic Support Bundle:**
   - In `Podešavanja -> Podrška i dijagnostika`, allow the user to copy a plain-text diagnostic summary containing **strictly non-personal technical facts**:
     - App marketing version & build number
     - iOS version & device model class (e.g., `iPhone`)
     - SQLite `PRAGMA user_version` & WAL status
     - Enabled feature toggles (`liveActivity`, `homeWidget`, `themePreference`, `locale`)
     - Explicit note: *"Ovaj izveštaj ne sadrži nikakve podatke o bebi ni zabeležene unose."*

---

## 3. Comprehensive Automated Testing Pyramid

### Layer 1: Core Unit, Property & Migration Tests (`LittleRhythmCoreTests` + `LittleRhythmCoreCLIHarness`)
Must run cleanly on macOS via **both** `swift test` / `swift run LittleRhythmCoreCLIHarness` AND `xcodebuild test`:
- **Schema & Migration Suite:**
  - `v0 -> v2` clean bootstrap.
  - `v1 -> v2` lossless upgrade using a real pre-populated v1 SQLite binary/SQL fixture (verifies events, soft-deleted tombstones, active sleep draft, preferences nickname -> `babies` table, foreign-key integrity, and `PRAGMA user_version == 2`).
  - Unsupported future schema (`user_version = 99`) rejection without corruption.
- **Timer & Clock Determinism Suite (`FixedClock`):**
  - Sleep & dual-side Breastfeeding timer start/switch/pause/resume/stop across force-quit reload.
  - Midnight-crossing sleep (1 record, clipped accurately across two days in `RhythmEngine`).
  - DST spring-forward (23h day) & fall-back (25h day) in `Europe/Belgrade` timezone.
  - Device clock rollback (no negative duration, warning flag raised).
  - Double-tap deduplication within 2.5s window vs legitimate distinct consecutive events.
- **Rhythm, Science & Formatting Suite:**
  - 24h radial clock exact day/night split math (`20:00–06:30` vs `06:30–20:00`) including multi-day sleep spanning midnight and morning boundary.
  - Sparse-day integrity (`hasAnyRecords == false` -> never emits fake zeros).
  - Serbian 3-form pluralization (`1 / 2-4 / 5+`) and `ml`/`oz` conversion rounding.
  - Gender-neutral `Dnevna razglednica` formatting across empty, partial (feed-only), and full 24h scenarios.
  - Complete bilingual parity test (`sr-Latn` & `en` non-empty for every `ScienceCatalog` article, decoder item, care template, and mom support note).
- **`Nega i terapija` Suite:**
  - Item CRUD, pin/unpin, archive/restore (entries preserved after archive), 30-minute duplicate detection, idempotency key uniqueness, and **strict exclusion** from `ShiftHandoffSnapshot`, `FamilyPostcardSnapshot`, and `WidgetProjection`.
- **Portability & Security Suite:**
  - JSON Backup v2 round-trip (unencrypted + `CryptoKit` AES-GCM encrypted -> decrypt -> bit-accurate compare; wrong passphrase error; tampered ciphertext tag rejection).
  - Legacy Mali Ritam Web App JSON (`BackupPayload` v1) importer: valid full import, sample-data exclusion, vitamin D deduplication, malformed-row rejection + atomic rollback, duplicate re-import idempotency.
  - CSV formula-injection sanitization (`=`, `+`, `-`, `@`, `\t`, `\r`) and `UTC+01:00` offset safety.
  - `eraseAllData()` verification (SQLite WAL checkpoint + `VACUUM`, `WidgetProjection.json` deletion, temp export purge).
- **Automated Forbidden-Copy Contract Test:**
  - Scans all `ScienceCatalog`, `MomSupportCatalog`, `L10n`, and `Localizable.xcstrings` strings against the forbidden lexicon regexes from [04-CLINICAL-COPY-AND-COMPLIANCE.md](04-CLINICAL-COPY-AND-COMPLIANCE.md).

### Layer 2: End-to-End XCUITest & Automated Accessibility Audits (`LittleRhythmUITests`)
Run on iPhone SE (3rd gen / 375 pt small screen) AND iPhone 16 / 16 Pro simulator targets:
- Cold launch onboarding (`1 tap` to Home) -> 2-tap Feed save -> 1-tap `Poništi` undo.
- 2-tap Diaper save + optional stool appearance selection -> History verification.
- Live dual-side Breastfeeding timer (Start Left -> Switch Right -> Pause -> Save) -> verify duration persisted in `Zapisi`.
- Live Sleep timer with tag -> Stop -> verify appears on `Ritam` radial clock & `Za smenu`.
- `Nega i terapija` create item -> pin to Home -> 1-tap log -> verify NOT present in `Za smenu` or `Dnevna razglednica`.
- `Nauka` interactive Blumberg decoder tap-through + deep link from Home Brain Micro-Insight to `Nauka` card.
- **`app.performAccessibilityAudit()`** executed on: Onboarding, `Početna` (empty, populated, active timers), `FeedCaptureSheet`, `DiaperCaptureSheet`, `SleepCaptureSheet`, `Ritam`, `Nauka`, `Zapisi`, `Za smenu`, `Za pregled`, `Dnevna razglednica`, `Podešavanja`.

### Layer 3: Automated Visual & Screenshot QA Harness
A dedicated UI test target class (`LittleRhythmVisualQATests`, compiled only under `Debug`/`BetaSynthetic`) that launches the app with deterministic `-UITestSeedScenario <name>` synthetic states and saves labeled PNG artifacts to `ios/qa-artifacts/screenshots/`:
1. `01-onboarding-light.png` / `01-onboarding-dark.png`
2. `02-home-empty-light.png` / `02-home-3day-gap-light.png`
3. `03-home-populated-light.png` / `03-home-populated-dark.png`
4. `04-home-active-sleep-and-feed-dark.png`
5. `05-home-ax5-accessibility-light.png` (Dynamic Type `UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge`)
6. `06-feed-sheet-quick-and-timer-dark.png`
7. `07-home-saved-undo-and-error-states.png`
8. `08-ritam-clock-and-charts-light.png` / `08-ritam-clock-dark.png`
9. `09-nauka-decoder-and-cards-light.png`
10. `10-zapisi-day-grouped-and-care-light.png`
11. `11-handoff-checkup-postcard-light.png`

Every visual QA artifact is clearly labeled **`SYNTHETIC SIMULATOR CAPTURE`** — never conflated with real-device hardware verification.

---

## 4. CI/CD Pipeline Specification (`codemagic.yaml` + `.github/workflows/ios-ci.yml`)

```mermaid
flowchart LR
    PR["Pull Request -> main"] --> MG["GitHub Actions: Mac gate (self-hosted Mac runner, $0)\nAuto on every PR (docs-only passes in seconds on Linux)\nPinned Xcode + swift test --parallel (5 modules incl. RhythmBackup)\nXcodeGen + Debug, BetaSynthetic & Release builds\nSwiftLint strict + audit_copy_and_release.sh"]
    PR --> FastCore["GitHub Actions Tier 1 & 2 (Linux)\nCopy, Docs, Privacy, Hooks, Gitleaks\nLinux Core Swift 6 tests"]
    MG -. "Manual" .-> SimQA["Codemagic ios-screenshots\nVisual QA + MotionTour + performAccessibilityAudit()\nLabeled screenshots + per-journey recordings + frame strips"]
    Main["main"] -. "Manual workflow_dispatch" .-> TF["GitHub testflight-upload.yml (xcode-27, Xcode 27.3)\nSigned archive + binary audit + TestFlight upload"]
```

### Mac gate: the required per-PR macOS check (`.github/workflows/ios-ci.yml` · `scripts/ci/mac_gate.sh`)
Per **`Founder Decision #20`** as amended by the Fast lane plan D1 (`2026-12-21`, [`docs/plans/2026-12-21-fast-lane-sessions.md`](../../docs/plans/2026-12-21-fast-lane-sessions.md)), every PR targeting `main` that touches `*.swift`, `ios/project.yml`, `ios/Config/`, or `Package.swift` MUST pass the **`Mac gate`** check with zero bypass. It runs on a GitHub Actions self-hosted runner on the Product Owner's Mac at `$0` (if the Mac is off or asleep, Swift PRs wait in the queue).
- **Trigger:** every `pull_request` targeting `main`. The job runs on the Mac (labels `self-hosted`, `macOS`, `maliritam`) when `ios_changed` is true and the branch lives in this repository.
- **Docs-only fast-pass:** when `ios_changed` is false the same check runs on `ubuntu-slim` and reports success in seconds, so the required check never hangs and never reports "skipped". An iOS change from a fork never reaches the Mac: it fails on `ubuntu-slim`.
- **Full iOS verification steps (`scripts/ci/mac_gate.sh`, also runnable locally on a Mac before pushing):**
  1. Pinned Xcode check: the Mac's `xcodebuild -version` must equal `XCODE_PIN`, or the run stops at once.
  2. `swift test --package-path ios/LittleRhythmCore --parallel` (all 5 modules including `RhythmBackup`).
  3. Strict SwiftLint on changed Swift files (`.swiftlint.yml` for new files; `.swiftlint-safety.yml` for modified or moved files).
  4. `./scripts/gen-xcodeproj.sh` (XcodeGen from `ios/project.yml`) and the 3-config build-settings isolation check.
  5. Unsigned `Debug` and `BetaSynthetic` iOS Simulator compiles (`generic/platform=iOS Simulator`, `CODE_SIGNING_ALLOWED=NO`).
  6. `./ios/scripts/audit_copy_and_release.sh` (bilingual copy/privacy lint, `plutil -lint`, `LittleRhythmCoreCLIHarness`, unsigned `Release` iOS Simulator compile, and `ZERO_LEAKS` + `PrivacyInfo.xcprivacy` binary audit).
  Every step runs even after a failure, so one run shows every result; the job summary lists each step with its time.
- **Runner (`scripts/ci/mac-runner.sh install | status | remove`):** GitHub's official runner in `~/actions-runner-maliritam`, started at login by a LaunchAgent (no sudo). Runner hooks hold a `caffeinate` assertion only while a job runs. Jobs get a fixed `PATH`.
- **Pinned Xcode (`ADR-035`, `ADR-038`):** the Mac gate (`XCODE_PIN`), GitHub Tier 3, `testflight-upload.yml`, `simulator-recording.yml` and `codemagic.yaml` pin one Xcode (currently `27.3`), so the gate compiles exactly what ships; `scripts/ci/test-release-tools.py` fails on drift. Each move of the pin is one coordinated CI PR.
- **Manual fallbacks:** GitHub Tier 3 (hosted `xcode-27`, `workflow_dispatch`) runs the same checks when the Mac runner is down and proves the pin on the image the TestFlight lane uses. Every Codemagic workflow (`ios-pr-check`, `ios-screenshots`, `ios-xcode-latest-probe`) is manual-only and cannot run while Codemagic reports `BILLING_NOT_ENABLED`.
- **Manual visual QA:** `ios-screenshots` in `codemagic.yaml` remains strictly manual (no `triggering:` block) to preserve macOS build minutes. It builds once, then runs 9 visual-QA, motion-tour, flow, AX5, and mascot-memory journeys, each with its own Simulator screen recording and test-results JSON (`logs/journeys.tsv` lists pass/fail per journey); `scripts/ci/frame_strips.py` turns every recording into time-stamped frame strips (`strips/`).
- **Hedgehog rig RAM CI gate (Audit v2 row 8, spec §7):** Journey `09-mascot-memory` runs `MascotMemoryUITests` (`XCTMemoryMetric` on steady-state Home with the animated hedgehog rig vs. `-UIAccessibilityReduceMotionEnabled 1`), and `scripts/ci/check_mascot_memory.py` enforces `animated_peak_mb - reduce_motion_peak_mb <= 12.0` (saving `qa-artifacts/logs/mascot-memory.json`). This is the founder-accepted CI substitute for the Mac Instruments rig RAM check while no MacBook is available.

### Minute Budget Split (`ADR-035`)
- **GitHub Actions (3,000 included min/month, macOS billed 10×):** Linux Tier 1–2 on PRs (no `push: main` runs; `cancel-in-progress: true`) plus the manual TestFlight release lane. Tier 3 (`xcode-27`, Xcode `27.2`) is manual-only and skipped on PRs.
- **Codemagic:** the per-PR macOS gate plus manual simulator QA. No macOS check runs on both services.

### CI Gate Rules (Mandatory for Merge)
1. **Zero Swift 6 concurrency warnings/errors** (`SWIFT_STRICT_CONCURRENCY = complete`).
2. **XcodeGen project generation:** `ios/project.yml` generates `LittleRhythm.xcodeproj` cleanly with 3-config isolation (`Debug`, `BetaSynthetic`, `Release`).
3. **100% Core unit + migration + CLI harness tests passing** (all 5 modules including `RhythmBackup`).
4. **Forbidden-copy & privacy audit script exits 0.**
5. **Release-config build succeeds** with zero references to `SyntheticFixtures` or `-UITestSeedScenario`, and both app + widget bundles ship `PrivacyInfo.xcprivacy`.
6. **XCUITest + `performAccessibilityAudit()` + `XCTMemoryMetric` mascot budget** run manually before pilot/release milestones via Codemagic `ios-screenshots`, attaching visual QA screenshots, per-journey recordings, frame strips, and `mascot-memory.json` (`<= 12 MB` rig RAM delta).

---

## 5. Versioning, Release Governance, Backup & Incident Operations

### 5.1 Semantic Versioning & Schema Discipline
- App versions follow `MAJOR.MINOR.PATCH` (`MARKETING_VERSION` in `project.yml`) + monotonic integer `CURRENT_PROJECT_VERSION`.
- Every SQLite schema change increments `PRAGMA user_version` monotonically, preserves backward upgrade paths from all shipped versions (`v1 -> v2 -> ...`), and adds a golden frozen DB fixture to `LittleRhythmCoreTests/Fixtures/`.
- Every milestone appends a dated entry to [../CHANGELOG.md](../CHANGELOG.md).

### 5.2 Physical Hardware & Pre-Submission Gate
Before any external TestFlight or App Store upload (all require explicit human owner approval):
1. Complete [../QA_DEVICE_RUNBOOK.md](../QA_DEVICE_RUNBOOK.md) on at least one physical iPhone (including dark-room `#121817` night legibility, one-handed left/right thumb reach, hardware `CoreHaptics`, real Lock Screen Sleep & Feed Live Activities, real Home Screen Widget toggle & wipe, real VoiceOver Serbian/English speech check, and physical force-quit durability).
2. Complete [../CLINICAL_AND_COPY_REVIEW_PACK.md](../CLINICAL_AND_COPY_REVIEW_PACK.md) sign-offs (Pediatrician, Patronažna sestra, Serbian editor).
3. Publish updated static Privacy Policy & Support page (from [../PRIVACY_AND_APP_STORE_PACK.md](../PRIVACY_AND_APP_STORE_PACK.md)) over HTTPS and verify `200 OK`.
4. Submit to App Store Connect with **Manually release this version** enabled; release publicly only after Apple approval AND separate explicit owner authorization.

### 5.3 Incident Continuity & Rollback Strategy
- **Local-First Resilience:** Because Release 1 has no backend dependency, there is zero server outage blast radius.
- **Binary Regression Handling:** iOS App Store does not support instant binary rollback; mitigate via phased release (7-day App Store Phased Release when publicly launched) + hotfix branch from release tag + non-destructive SQLite expand/contract migrations (never drop user columns in hotfixes).
- **Maintenance Cadence:** Monthly dependency-free health check (Xcode SDK deprecation scan, iOS beta compatibility test, MetricKit crash review) and annual Apple Developer Program / Xcode SDK requirement compliance audit.
