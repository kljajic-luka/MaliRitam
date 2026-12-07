# Build #1 (`v1.0.0-beta.1`) Multi-Agent Full-Surface Verification & Hardening Spec

- **Date:** `2026-12-07`
- **Status:** Approved by Product Owner (`2026-12-07`)
- **Baseline Target:** `main` (`3a83943` after `#164` docs-only; Build #1 `1.0.0-beta.1` code baseline `8b3b4cf` / `#163`)
- **Execution Architecture:** **Approach A** — 4-Agent Verification + Host-Backed `LittleRhythmAppTests` + Visual Pixel Audit
- **Governing Constraints:** [`AGENTS.md`](../../AGENTS.md), [`docs/FOUNDER_DECISIONS.md`](../FOUNDER_DECISIONS.md), [`ios/DECISIONS.md`](../../ios/DECISIONS.md) (`ADR-001`–`ADR-040`), [`docs/pilot/READINESS.md`](../pilot/READINESS.md)

---

## 1. Intent & 3 a.m. Caregiver Why

On `main`, `LittleRhythmCore` (all 5 modules), bilingual copy/privacy lint (`scripts/lint-copy.py`), static site checks (`scripts/check-site.py`), and Release symbol isolation (`ios/scripts/audit_copy_and_release.sh`) pass, while Codemagic billing has been paused (`BILLING_NOT_ENABLED`) since `2026-12-03`. Before TestFlight **Build #1 (`v1.0.0-beta.1`)** reaches a sleep-deprived parent at 3 a.m. — or syncs across two phones via `Zajedno` — every layer that actually exists on `main` must be verified end-to-end on the local Mac (`Xcode 27.2`, iOS 27.2 Simulators), blind spots must be guarded by automated tests, and every uncovered defect must be fixed without breaking the Build #1 `SQLite v3` zero-DDL freeze.

---

## 2. Goals, Non-Goals & Anti-Goals

### Goals
1. **Verify every existing surface on `main`** across Core (`LittleRhythmCore` 5 modules + CLI harness), App glue (`AppStore`, `IntentExecutionBridge`, `DiagnosticsManager`, `Zajedno` sync/codec/coordinator, Live Activity controllers), Widgets/Intents (`LittleRhythmWidgets`), the full `LittleRhythmUITests` suite, rendered Day/Night/AX5 pixels, `site/`, and CI/Release tooling.
2. **Close the `LittleRhythmApp` / `LittleRhythmWidgets` unit-test blind spot** by adding a host-backed, `Debug`-only `LittleRhythmAppTests` target in [`ios/project.yml`](../../ios/project.yml) (promoting the test-harness part of post-Wave-1 `L2` forward strictly as non-invasive test safety, backed by minimal `#if DEBUG` boot guards and DI seams).
3. **Inspect rendered UI pixels directly** across Day, Night v3 (`#101413`), `AX5` Dynamic Type, empty states, active dual timers, `Ritam` Concept C, `Nauka`, `Zapisi`, `FamilyPostcardSheet`, and `Zajedno`, catching bright Night flashes, truncation, clipping, or overlap that XCUITest assertions or broad exemptions can miss.
4. **Tighten `AccessibilityAuditSupport` exemptions** by removing blanket `isInsideScrollView` waivers (`.dynamicType`, `.textClipped`) and label-string `.contrast` waivers, fixing every real `AX5`/clipping/contrast defect exposed.
5. **Fix every reproducible defect found** in atomic, independently reviewed PRs (`<= 450` net Swift LOC each) while preserving `SQLite v3` zero-DDL.
6. **Produce one honest, SHA-pinned Build #1 verification scorecard** distinguishing `PASS` (with exact command/artifact), `FIXED` (with red-to-green proof), and hardware-only `BLOCKED (needs TestFlight on iPhone)` / `BLOCKED (requires human/external check)`.

### Non-Goals
- **No unmerged feature branches:** Exclude `#162` (`feat/hedgehog-m1-core`), `#157` (`chore/gstack-governance-mechanics`), `ux/polish-pr2-escapes-filters-layout`, and `ADR-041` Rive evaluation.
- **No SQLite DDL/schema evolution:** `SQLite v3` stays frozen (`0` `CREATE TABLE` / `ALTER TABLE` / `PRAGMA user_version` changes).
- **No `AppStore.swift` architectural split (`L2` refactor):** Keep `LittleRhythmApp/State/` refactored splits parked post-Wave-1; limit production edits strictly to minimal DI/isolation seams and verified defect fixes.
- **No unfolded tablet layout rewrite (`iPhone Duo` `2007 × 2853`):** Pre-Build-#1 phone scope covers `iPhone Duo` folded outer layout (`1398 × 2034`); any unfolded inner-screen quirk is logged for the April 2027 milestone in [`docs/TECH_DEBT.md`](../TECH_DEBT.md).
- **No opportunistic `check.sh --all` formatting churn on unrelated legacy files:** Inspect `--all` findings and resolve only real bugs or files already touched by our PRs so diffs stay minimal and reviewable.
- **No physical-device fabrication:** Real hardware `CoreHaptics` feel, real Apple ID two-iPhone CloudKit `CKShare` push delivery, live `maliritam.com` DNS/mailbox checks, and human clinical/proofreader sign-offs remain explicitly `BLOCKED`.

### Anti-Goals (per [`premium-ui`](../../.agents/skills/premium-ui/SKILL.md) & `AGENTS.md`)
- Never soften or exempt a real contrast, clipping, or Night-flash defect inside `AccessibilityAuditSupport` or tests just to turn CI green.
- Never leak `LR_ALLOW_SYNTHETIC_FIXTURES`, `UITestScenarioSeeder`, `SyntheticFixtures`, or `SKProduct` into `Release` binaries (or `CKContainer` into `LittleRhythmWidgets`).
- Never introduce force unwraps (`!`), `try!`, `print()`, `// swiftlint:disable`, third-party SDKs, or unredacted numeric `os.Logger` values.
- Never touch `legacy-web/`, signing secrets, or real family data.

---

## 3. Invariants & Constraints Under Protection

1. **Class A Primary SQLite (`ADR-004`, `ADR-017`, `ADR-032`, `ADR-039`):** Primary DB in private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, verified `isExcludedFromBackup = false` on primary files; snapshots, spool, widget projections, diagnostics excluded). All `LittleRhythmAppTests` must use isolated temporary directories and test-only clocks — never touching the Simulator's live `DatabaseLocator` store or live App Group `WidgetProjection.json`.
2. **Sanitized Widget & Authenticated Lock Screen Boundary (`ADR-036`, `ADR-038`):** `WidgetProjection.json` contains zero baby name, zero notes, zero `Dnevna nega`; all Lock Screen / widget write intents keep `.requiresAuthentication`.
3. **Private `Dnevna nega` Isolation:** Excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, Live Activities, `Zajedno` CloudKit records, and `HomeMorningBubble`.
4. **Zero-PII Logging & Copy Parity:** `privacy: .private` on all dynamic numbers/dates/IDs in `os.Logger`; strict `sr-Latn` (Ekavica) + `en` parity and non-clinical neutral copy checked by `scripts/lint-copy.py`.
5. **Export Compliance & Manifests:** `ITSAppUsesNonExemptEncryption = NO`, valid `PrivacyInfo.xcprivacy` in both `LittleRhythmApp.app` and `LittleRhythmWidgets.appex`.
6. **PR Budget, CI Split & `1 Goal = Hard Stop`:** Each code PR stays `<= 450` net Swift LOC, runs `./scripts/check.sh --base origin/main`, passes a fresh `independent-review` subagent pass (plus the 5-item D4 Data-safety checklist when touching storage/sync/backup/intents/DI seams), follows `FD #20` (`1` manual GitHub Tier 3 run per ready Swift PR head while Codemagic billing is off), and merges only after Product Owner approval.

---

## 4. Approaches Considered

| Approach | Summary | Why Chosen / Rejected |
|---|---|---|
| **Approach A *(Selected)*** | **4-Agent Verification + Host-Backed `LittleRhythmAppTests` + Visual Pixel Audit** | Only approach that tests `AppStore`, `Zajedno` codec/coordinator, `IntentExecutionBridge`, `DiagnosticsManager`, and `LiveActivity` controllers directly in-process alongside all `10` XCUITest suites and pixel-level PNG review. |
| **Approach B** | 4-Agent Verification on Existing Targets Only (`ios/project.yml` frozen) | Leaves `LittleRhythmApp` and `LittleRhythmWidgets` glue reliant on indirect, slower UI tests or premature Core extractions before Build #1. |
| **Approach C** | Fast Automated Gate + Existing `10` XCUITests + Fix Failures Only | Fails to test currently unguarded `AppStore`/`Zajedno`/Widget/Diagnostics seams. |

---

## 5. Locked Design Contract: 4-Agent Verification System

### 5.1 Agent Roster & Execution Topology

When executing across verification PRs, the orchestrator dispatches **4 specialized agents** with non-overlapping verification responsibilities and strict write fences:

| Agent | Account Lane | Owns / Executes | Write Authority |
|---|---|---|---|
| **Agent 1 · Core, Storage, Sync & App-Glue Verifier** | `Account B` | Full `LittleRhythmCore` suite, `LittleRhythmCoreCLIHarness`, `DeviceBackupPolicyAndRestoreTests` (3× Darwin repeatability check for `ADR-039`), `#if DEBUG` test-host guard + minimal DI seams, `LittleRhythmAppTests` (`AppStore`, `IntentExecutionBridge`, `DiagnosticsManager`, `ZajednoCloudKitCodec`/`Coordinator`, `LiveActivity` controllers) | Core / `State/` / `Sync/` / `LiveActivity/` / `Intents/` / `Diagnostics/` / `LittleRhythmAppTests/` + `ios/project.yml` (test target only) + `lint-copy.py` test CloudKit allowlist |
| **Agent 2 · Simulator E2E, Widgets & A11y Verifier** | `Account A` | All `10` XCUITest suites on Xcode 27.2 iOS 27.2 Simulators (`iPhone 17` full suite; `iPhone 18 Pro` + folded `iPhone Duo` `1398 × 2034` smoke checks), `MascotMemoryUITests` + `check_mascot_memory.py` (`<= 12.0 MB`), narrowed `AccessibilityAuditSupport`, missing UI journey tests | `LittleRhythmApp/Views/` / `Design/` / `LittleRhythmWidgets/` / `LittleRhythmUITests/` |
| **Agent 3 · Independent Visual & 3 a.m. UX Craft Reviewer** | Fresh Reviewer (`research`) | Reads every PNG generated by `LittleRhythmVisualQATests`, `FullAppTourUITests`, `MotionTourUITests`, `R9AccessibilityUITests`, and `ZajednoAccessibilityUITests`; evaluates against `ADR-024`..`ADR-040` and [`premium-ui`](../../.agents/skills/premium-ui/SKILL.md) 1–5 rubric; flags bright Night surfaces, clipping, overlap, low contrast, truncation, wrong copy/hedgehog states | **Strictly Read-Only** (outputs visual findings + Hub Outputs contact pack) |
| **Agent 4 · Copy, Privacy, Site, Release & CI Gatekeeper** | `Account C` | `./scripts/check.sh`, `lint-copy.py`, `check-docs-drift.py`, `test-hooks.py`, `test-release-tools.py`, `check-site.py`, `ios/scripts/audit_copy_and_release.sh` (3-config build-setting isolation + `Debug`/`BetaSynthetic`/`Release` builds + `ZERO_LEAKS` binary symbol check), `swiftlint` availability check, local `--all-suites` orchestration in `record_tour.sh`, final scorecard & docs sync | `scripts/` / `.github/` / `codemagic.yaml` / `docs/` / `site/` / `ios/CHANGELOG.md` |

---

### 5.2 Host-Backed `LittleRhythmAppTests` Target & Isolation Contract

Approved Product Owner design calls for **PR 1** (`pr1_di_seams`):

1. **Target Type & Linking (`ios/project.yml`):**
   - Add `LittleRhythmAppTests` (`type: bundle.unit-test`, `platform: iOS`, `sources: [{ path: LittleRhythmAppTests }]`, `dependencies: [{ target: LittleRhythmApp }]`).
   - Add `LR_APPTESTS_BUNDLE_ID` across `Debug.xcconfig` (`com.kljaja.littlerhythm.dev.tests`), `BetaSynthetic.xcconfig` (`com.kljaja.littlerhythm.beta.tests`), and `Release.xcconfig` (`com.kljaja.littlerhythm.tests`), with `PRODUCT_BUNDLE_IDENTIFIER: "$(LR_APPTESTS_BUNDLE_ID)"`.
   - Set `TEST_HOST: "$(BUILT_PRODUCTS_DIR)/LittleRhythmApp.app/LittleRhythmApp"` and `BUNDLE_LOADER: "$(TEST_HOST)"`, keeping `SWIFT_STRICT_CONCURRENCY: complete`.
   - Add `LittleRhythmAppTests: [test]` under `schemes.LittleRhythmApp.build.targets` and `LittleRhythmAppTests` under `schemes.LittleRhythmApp.test.targets` (`config: Debug`), so `xcodebuild build -configuration Release` and `archive` never build or embed `LittleRhythmAppTests`.
2. **`#if DEBUG` Host-Boot Guard (`LittleRhythmApp.swift` + `RootView.swift`):**
   - When `LittleRhythmAppTests` hosts inside `LittleRhythmApp`, `LittleRhythmApp.init()` and `RootView.task` currently auto-start `DiagnosticsManager.shared.start()`, `AppStore.makePersistentStore()`, `store.bootstrap()`, and `store.startZajednoObservation()`, touching the Simulator's live SQLite DB and shared App Group `WidgetProjection.json`.
   - Guard both entry points with `#if DEBUG` checking `ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil && NSClassFromString("XCTestCase") != nil` (returning a disconnected `InMemoryFallbackRepository`-backed `AppStore` and skipping `bootstrap()`/`start()`). Out-of-process `LittleRhythmUITests` do not inject `XCTestConfigurationFilePath` or load `XCTestCase` into the app process, so UI tests run untouched; `BetaSynthetic` and `Release` compile the guard out (`DEBUG` is defined only in `Debug.xcconfig`).
3. **Minimal Production DI Seams & Test Clock:**
   - Keep external behavior unchanged while adding internal/default-parameter or protocol seams for deterministic temp-directory isolation in all five subsystems:
     1. **`IntentExecutionBridge`:** Injectable storage/spool/projection/protected-data providers (defaulting to production `DatabaseLocator`, `PendingIntentSpool.defaultShared()`, `WidgetProjectionStore()`, and `UIApplication.shared.isProtectedDataAvailable`).
     2. **`DiagnosticsManager`:** Testable instance/override accepting an isolated `diagnosticsDirectoryURL` (defaulting to `DatabaseLocator.defaultDiagnosticsDirectoryURL()` on `.shared`).
     3. **`AppStore.restoreJSONBackup`:** Injectable `widgetProjectionStore` defaulting to `WidgetProjectionStore()`.
     4. **`ZajednoSyncCoordinator`:** Minimal `ZajednoShareSyncing` protocol (conformed to by `ZajednoSyncEngineAdapter`), internal testable init, and a testable share-acceptance seam so cold-launch buffering/replay runs without relying on private `CKShare.Metadata` initializers.
     5. **`SleepLiveActivityController` & `FeedLiveActivityController`:** Lightweight ActivityKit authorization/session protocol seam (defaulting to production `ActivityKit`) enabling deterministic testing of `.active` / `.stale` / `.pending` / `.ended`, `syncGeneration` race cancellation, and `endAll()`.
   - **Test-only `MutableTestClock`:** Define `MutableTestClock: Clock` directly inside `LittleRhythmAppTests/` (zero test clock code compiled into `LittleRhythmCore` or `Release`).
4. **Lint & CI Split (`ADR-035` + `scripts/lint-copy.py`):**
   - Allowlist `ios/LittleRhythmAppTests/` alongside `ios/LittleRhythmApp/Sync/` in `scripts/lint-copy.py` (`check_cloudkit_v1_source`) so `LittleRhythmAppTests` can test `ZajednoCloudKitCodec` with real `CKRecord` / `CKShare` objects; add a regression check in `scripts/hooks/test-hooks.py` proving `LittleRhythmApp/Views/`, `LittleRhythmWidgets/`, and `LittleRhythmCore/` remain strictly forbidden from importing `CloudKit`.
   - Wire `LittleRhythmAppTests` path triggers into `.github/workflows/ios-ci.yml` and `codemagic.yaml`, and execute `xcodebuild test -only-testing:LittleRhythmAppTests` on **local Mac (`Xcode 27.2`)** and **`codemagic.yaml` (`ios-pr-check`)**. Per `ADR-035` (`ios-ci.yml:203-207`), GitHub Tier 3 (`xcode-27`) stays simulator-boot-free.
   - All `LittleRhythmAppTests` files must satisfy `ios/.swiftlint.yml` (`<= 300` lines soft / `<= 400` hard, zero `!`, `try!`, `print`, or `// swiftlint:disable`).

---

### 5.3 Tightened `AccessibilityAuditSupport` Boundary Contract (PR 2)

Approved Product Owner design call for **PR 2** (`a11y_tightening`):
1. **Remove blanket exemptions in `AccessibilityAuditSupport.swift`:**
   - Remove `isInsideScrollView(...)` fallback from `shouldExemptDynamicType` and `shouldExemptTextClipped`.
   - Remove label-string `.contrast` waivers (`"Pelena"`, `"Hranjenje"`, `"Spavanje"`, `"—"`, `"Danas"`, `"mali ritam"`).
2. **Retain strictly narrow platform & fixed-canvas waivers:**
   - Keep `shouldExemptChromeContrast` strictly scoped to translucent bar/dock scroll-edge overlap (`UIScrollEdgeEffect` `<= 44 pt` margin or offscreen clipped scroll rows, never exempting visible navigation/tab/dock chrome).
   - Keep narrow `.textClipped` / `.dynamicType` waivers only for fixed-aspect visual export canvases (`"mali ritam"` / `Ritam Sticker` / `Razglednica` preview card) and `RhythmRadialClockView`'s `.accessibility1`-capped scrub center readout (`ADR-034`).
3. **Fix real defects surfaced:** Any `.dynamicType`, `.textClipped`, or `.contrast` failure exposed inside `ScrollView` screens (`Home`, `Zapisi`, `Nauka`, `Settings`, `Zajedno`, capture sheets) or on log pads must be fixed in SwiftUI/palette tokens rather than re-exempted.

---

### 5.4 Full Surface Verification Matrix (Must All Be Proven)

| Surface | Existing Coverage | Gap Closed by Multi-Agent Run | Exact Verification Gate |
|---|---|---|---|
| **Core Domain, Content, Bridge, Storage, Backup** | Full `LittleRhythmCore` suite + `CoreTestRunner` CLI contract checks | Repeatability run (3×) on Darwin `DeviceBackupPolicyAndRestoreTests` (`ADR-039`); check zero skipped `#if` anomalies | `swift test --package-path ios/LittleRhythmCore --parallel` + `swift run --package-path ios/LittleRhythmCore LittleRhythmCoreCLIHarness` |
| **App State (`AppStore` + 10 extensions)** | Indirect UI tests only | `LittleRhythmAppTests`: bootstrap empty/populated, feed/sleep/diaper/tummy/care save, active timer start/pause/side-switch/stop/discard, Undo coalescing + restore, `restoreJSONBackup` projection sync, daytime backup reminder eligibility, storage unavailable / deferred unlock write gates | `xcodebuild test -scheme LittleRhythmApp -configuration Debug -only-testing:LittleRhythmAppTests` |
| **Lock Screen / Widget Intents & Live Activities** | Pure `LiveActivityPhaseTests` / `WidgetQuickLogTests` in Core | `LittleRhythmAppTests`: `IntentExecutionBridge` lock-spool fallback & replay, `WidgetQuickLogGate` concurrency, `SleepLiveActivityController` & `FeedLiveActivityController` via ActivityKit protocol seam; Widget extension build & `WidgetNotebookPalette` token drift | `LittleRhythmAppTests` + `lint-copy.py` + `audit_copy_and_release.sh` |
| **Diagnostics & MetricKit Archive** | Core `DiagnosticsArchiveAndLoggingTests` | `LittleRhythmAppTests`: `DiagnosticsManager.persistMetricKitDiagnosticData`, `loadPersistedMetricKitSummaries`, path/PII redaction, `10 files / 2 MB` cap | `LittleRhythmAppTests` + `lint-copy.py` |
| **`Zajedno` Two-Phone Sync & Codec** | Core allow-list/merge/store tests + `ZajednoExperienceUITests` | `LittleRhythmAppTests`: `ZajednoCloudKitCodec` `CKRecord` & `CKShare` round-trip, `Dnevna nega` / Privacy-Vault allow-list enforcement at codec boundary, `ZajednoSyncCoordinator` cold-launch metadata buffering & replay | `LittleRhythmAppTests` + `ZajednoExperienceUITests` + `ZajednoAccessibilityUITests` |
| **End-to-End UI Journeys & Accessibility (`10` Suites)** | `record_tour.sh` skips 5 suites by default; `AccessibilityAuditSupport` exempts `ScrollView` & labels | Run **all `10` XCUITest suites** on `iPhone 17` (`27.2`) + `iPhone 18 Pro` & folded `iPhone Duo` (`1398 × 2034`) smoke; enforce narrowed `AccessibilityAuditSupport`; test missing UI paths (backup/restore sheet validation, diagnostics opt-in preview, overnight `Noćas` scrub) | `xcodebuild test -scheme LittleRhythmApp -configuration Debug -only-testing:LittleRhythmUITests` + `scripts/ci/record_tour.sh --all-suites` |
| **Mascot Rig Memory (`<= 12 MB`)** | `MascotMemoryUITests` + `check_mascot_memory.py` | Execute locally on Xcode 27.2 Simulator and enforce `animated_peak_mb - reduce_motion_peak_mb <= 12.0` | `xcodebuild test -only-testing:LittleRhythmUITests/MascotMemoryUITests` + `python3 scripts/ci/check_mascot_memory.py` |
| **Visual Pixel & 3 a.m. Craft Audit** | Automated PNG capture in `LittleRhythmVisualQATests` + `FullAppTourUITests` + `MotionTourUITests` | Fresh-context visual inspection of **every** captured PNG across Day, Night v3, AX5 `sr-Latn`/`en`, Empty, Populated, Dual Timers, `Ritam`, `Nauka`, `Zapisi`, `Postcard`, `Zajedno` | Visual review rubric in `docs/audits/2026-12-07-build1-full-verification.md` + Hub Outputs contact gallery |
| **Bilingual Copy, Privacy, Site & Release Isolation** | `./scripts/check.sh` + `./ios/scripts/audit_copy_and_release.sh` | Run full local checks incl. `Debug` / `BetaSynthetic` / `Release` builds, 3-config XcodeGen settings audit, `ZERO_LEAKS` binary symbol scan, `check-site.py`, `test-release-tools.py`, `test-hooks.py`, and verify local `swiftlint` check status | `./scripts/check.sh --base origin/main` + `./ios/scripts/audit_copy_and_release.sh` + `xcodebuild -showBuildSettings` parity check |
| **Hardware / External Gates** | Documented in `docs/pilot/READINESS.md` | Explicitly preserved as `BLOCKED` (never fabricated) | `BLOCKED (needs TestFlight on iPhone)` / `BLOCKED (requires human/external check)` |

---

### 5.5 Minor Builder Calls (Explicitly Recorded — Founder Can Override)

1. **Local `swiftlint` Execution:** `swiftlint` is missing locally while CI (`ios-ci.yml`, `codemagic.yaml`) installs it via Homebrew. Agent 4 checks whether Homebrew `swiftlint` is installable/runnable locally or flags it honestly as `BLOCKED` without weakening `ios/.swiftlint.yml`.
2. **`record_tour.sh` Unification:** Add an opt-in `--all-suites` / `INCLUDE_ALL_UISUITES=1` mode to `scripts/ci/record_tour.sh` for full 10-suite local Mac sweeps without expanding default Codemagic `ios-screenshots` runtime budgets.
3. **`iPhone Duo` Smoke Scope:** Verify folded phone layout (`1398 × 2034`) in PR 2; log unfolded `2007 × 2853` container stretching as observations for the April 2027 `TECH_DEBT.md` milestone rather than rewriting tablet-width layouts pre-Build-#1.
4. **Live Two-Phone CloudKit Boundary:** Live iCloud push delivery across two Apple IDs remains `BLOCKED (needs TestFlight on iPhone)`; Simulator/unit verification stops at real `CKRecord`/`CKShare` serialization + `ZajednoSyncCoordinator` + `ZajednoFakeSync` UI suites.
5. **`<= 450` Net Swift LOC Pre-Split Rule:** Because PR 1 touches both DI/isolation seams and 5 test suites (and PR 2 tightens a11y + fixes any exposed UI bugs), split cleanly into `PR 1a / PR 1b` or `PR 2a / PR 2b` before opening the PR whenever net Swift LOC approaches `450`.

---

## 6. Atomic PR Wave Breakdown (`<= 450` Net Swift LOC / PR)

1. **PR 0 · Spec PR (`Account C`, `0` Swift / `0` DDL):**
   - Lands this approved spec [`docs/design/2026-12-07-build1-multi-agent-verification.md`](2026-12-07-build1-multi-agent-verification.md) + updates [`docs/TASK_BOARD.md`](../TASK_BOARD.md) and [`docs/HANDOFF.md`](../HANDOFF.md).
2. **PR 1 (`1a` + `1b` if `> 450` LOC) · Core Sweep + `LittleRhythmAppTests` Harness & App-Glue Verification (`Account B`, `<= 450` net Swift LOC/PR, `0` DDL):**
   - Wires `LittleRhythmAppTests` in [`ios/project.yml`](../../ios/project.yml) + xcconfigs + CI triggers (`codemagic.yaml` / `ios-ci.yml` paths), adds `#if DEBUG` test-host boot guards + DI seams + `lint-copy.py` test CloudKit allowlist (`test-hooks.py` guard), runs full `LittleRhythmCore` + `CoreTestRunner` + 3× Darwin backup-flag repeatability, implements `LittleRhythmAppTests` across `AppStore`, `IntentExecutionBridge`, `DiagnosticsManager`, `ZajednoCloudKitCodec`/`Coordinator`, and Live Activity controllers, fixes any Core/State/Sync bugs discovered, and passes the 5-item D4 Data-safety independent review + `audit_copy_and_release.sh`.
3. **PR 2 (`2a` + `2b` if `> 450` LOC) · Full 10-Suite XCUITest Sweep, Tightened A11y, Visual Pixel Audit & UI Fixes (`Account A` + Fresh Agent 3 Visual Reviewer, `<= 450` net Swift LOC/PR, `0` DDL):**
   - Runs all `10` XCUITest suites (`iPhone 17` full + `iPhone 18 Pro` / folded `iPhone Duo` smoke), verifies `MascotMemoryUITests <= 12 MB`, removes blanket `ScrollView` & label-string `AccessibilityAuditSupport` waivers, inspects every rendered Day/Night/AX5 PNG, adds missing UI coverage (backup/diagnostics/overnight scrub/widget projection sanity), and fixes every UI/layout/a11y/visual defect surfaced.
4. **PR 3 · End-to-End Release/Copy/Site/CI Verification & Build #1 Scorecard (`Account C`, `0` or minimal `<= 450` Swift LOC, `0` DDL):**
   - Runs full `./scripts/check.sh --base origin/main`, `./ios/scripts/audit_copy_and_release.sh` (Debug/BetaSynthetic/Release builds + 3-config settings + `ZERO_LEAKS`), `check-site.py`, `test-release-tools.py`, `test-hooks.py`, `record_tour.sh --all-suites`, resolves any remaining copy/CI/script defects, commits the final Build #1 Verification Scorecard (`docs/audits/2026-12-07-build1-full-verification.md`), and syncs `docs/pilot/READINESS.md`, `docs/TASK_BOARD.md`, and `docs/HANDOFF.md`.
