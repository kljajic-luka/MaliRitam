# 06 — Multi-Agent Execution Playbook & Coordinator Kickoff Prompt

> **Superseded.** Follow [`AGENTS.md`](../../AGENTS.md), the [account coordination rules](../../.agents/rules/multi-account-coordination.md), and the [Build #1 session plan](../../docs/plans/2026-11-29-build1-premium-redesign-sessions.md). The workstream assignments, local Mac commands, and coordinator prompt below are historical.

<details>
<summary>Historical v2 implementation plan</summary>

This playbook structures the complete implementation of **Mali Ritam / Little Rhythm iOS v2** for a coordinated team of autonomous AI engineering agents — defining clear workstreams, non-overlapping file ownership, milestone dependency gates, and a ready-to-paste Coordinator prompt.

---

## 1. Swarm Architecture & Strict File Ownership Matrix

To prevent merge conflicts and architectural drift when running agents in parallel, **each workstream owns a disjoint set of paths**. Shared contracts (`Models.swift`, `EventRepository.swift`, `NurseryTheme.swift`) are finalized in **Wave 1** before parallel UI & platform workstreams fan out in **Wave 2**.

| Workstream / Role | Primary Deliverable | Exclusive File Ownership | Depends On |
|---|---|---|---|
| **W1: Core Data, Migration & Security Engineer** | Expanded `Models.swift` (`BabyProfile`, `FeedDetails` v2, `SleepTag`, `StoolNote`, `TummyTimeDetails`, `ActiveFeedDraft`, `CareItem`/`CareEntry`, `originDeviceId`), `Entitlements.swift` (`EntitlementProviding` + `ProFeature` + `FreeCoreEntitlementService` stub), `SQLiteEventStore` atomic `v1 -> v2` migration + `outbox_ops`/`sync_metadata`, `EventService`, `CareTherapyService`, `WidgetProjectionStore`, `SyncEngine` protocol, `EventValidator`/`CareValidator` | `ios/LittleRhythmCore/Sources/LittleRhythmCore/Domain/{Models,Entitlements,EventService,CareTherapyService,Snapshots}.swift`, `.../Storage/**`, `.../Validation/**`, `.../Sync/**` | None (Wave 1) |
| **W2: Science, Rhythm, Portability & Formatting Engineer** | `RhythmEngine` (24h radial clipping & exact day/night split), `ScienceCatalog` (bilingual `sr-Latn`/`en` 5 articles + 5-item Blumberg decoder + Safe Sleep + contextual insights), `FamilyPostcardFormatter`, `BackupCrypto` (`CryptoKit` AES-GCM + PBKDF2), `JSONBackupCodec`, `LegacyWebImporter`, `NaraHuckleberryCSVImporter`, updated `SerbianFormatter` & `CSVExporter` | `ios/LittleRhythmCore/Sources/LittleRhythmCore/Domain/{RhythmEngine,ScienceCatalog}.swift`, `.../Formatting/**`, `.../Portability/**` | W1 `Models.swift` interface freeze (Wave 1B) |
| **W3: Design System & Core Logging UI Engineer** | `NurseryTheme` v2 (reconciled chart tokens + `L10n` / `Localizable.xcstrings` bilingual parity), 4-tab `RootView` + compact toolbar, Layered Bedside `HomeView` (active sleep + feed strips, ledger, 3 core actions, opt-in `Nega i terapija`/Tummy Time strip, collapsible Brain Insight), `FeedCaptureSheet` (2-tap + Live Dual-Side Timer), `DiaperCaptureSheet` (+ stool note), `SleepCaptureSheet` (+ tags/note), `AppStore` updates | `ios/LittleRhythmApp/Design/**`, `.../State/**`, `.../Resources/**`, `.../Views/{RootView,OnboardingView,HomeView,CaptureSheets}.swift` | W1 + W2 Core green (Wave 2) |
| **W4: Rhythm & Science UI Engineer** | Native SwiftUI `Canvas` 24-hour Concentric Radial Clock (`RhythmRadialClockView`), `RitamView` (clock + stage timeline + Swift `Charts` 7-day factual charts + VoiceOver summary), `NaukaView` (interactive Blumberg decoder + 5 expandable cards + deep-link scroll/expand + verified external links) | `ios/LittleRhythmApp/Views/{RitamView,RhythmRadialClockView,NaukaView}.swift` | W1 + W2 Core + W3 Theme tokens (Wave 2) |
| **W5: History, Care/Therapy & Utility UI Engineer** | Day-grouped `HistoryView` + `EventEditSheet` v2, `CareTherapyViews` (item add/edit/templates/pin/archive/duplicate guard), `SettingsSheet` v2 (Optional Baby Profile, toggles, JSON encrypted Backup/Restore UI, Legacy Web JSON + Nara/Huckleberry CSV Import preview UI, quiet external 2-question Release 2.0 Caregiver-OS poll link, Diagnostic Support Bundle), `FamilyPostcardSheet` (`Dnevna razglednica`), updated `ShiftHandoffSheet` & `CheckupSheet` | `ios/LittleRhythmApp/Views/{HistoryView,CareTherapyViews,UtilitySheets,FamilyPostcardSheet,BackupImportSheets}.swift` | W1 + W2 Core + W3 Theme tokens (Wave 2) |
| **W6: Apple Platform, Widgets, Live Activities & Observability Engineer** | `FeedActivityAttributes` + `FeedLiveActivityController` + interactive Feed Live Activity intents, `FeedLiveActivityWidget`, Privacy-Safe `LatestLedgerWidget` (WidgetKit reading sanitized App Group JSON), updated `LittleRhythmShortcuts`, `DiagnosticsManager` (`MetricKit` + redacted `os.Logger`), `Config/*.xcconfig` (`Debug`/`BetaSynthetic`/`Release`), `project.yml` + regenerated `LittleRhythm.xcodeproj`, updated `PrivacyInfo.xcprivacy` | `ios/LittleRhythmApp/{LiveActivity,Intents,Diagnostics}/**`, `ios/LittleRhythmWidgets/**`, `ios/Config/**`, `ios/project.yml`, `ios/PrivacyInfo.xcprivacy` | W1 + W3 `AppStore` hooks (Wave 2B) |
| **W7: Independent QA, Accessibility, CI/CD & Docs Verifier** | Core unit/migration/crypto/importer test expansion, `LittleRhythmCoreCLIHarness` expansion, `LittleRhythmUITests` (all 4 tabs + `performAccessibilityAudit()`), `LittleRhythmVisualQATests` (11-scenario synthetic screenshot matrix), forbidden-copy audit script, `.github/workflows/ios-ci.yml`, updated `THREAT_MODEL.md`, `QA_DEVICE_RUNBOOK.md`, `CLINICAL_AND_COPY_REVIEW_PACK.md`, `PRIVACY_AND_APP_STORE_PACK.md`, `CHANGELOG.md` | `ios/LittleRhythmCore/Tests/**`, `ios/LittleRhythmCore/Tools/**`, `ios/LittleRhythmUITests/**`, `.github/workflows/**`, `ios/scripts/**`, `ios/{THREAT_MODEL,QA_DEVICE_RUNBOOK,CLINICAL_AND_COPY_REVIEW_PACK,PRIVACY_AND_APP_STORE_PACK,CHANGELOG}.md` | Runs continuously alongside Waves 1–3; owns final release-candidate gate |

---

## 2. Milestone Execution DAG & Hard Gates

```mermaid
flowchart TD
    M0["M0: Spec Verification & Interface Freeze\n(Coordinator + W1/W2)\nConfirm Swift 6 & Xcode toolchain\nFreeze Models.swift & Repository protocols"] --> M1
    M1["M1: LittleRhythmCore v2 Green\n(W1 + W2 + W7)\nSQLite v1->v2 migration · CryptoKit backup\nWeb JSON importer · RhythmEngine · ScienceCatalog\n100% swift test & CLI harness pass"] --> M2
    M2["M2: Parallel UI Feature Build\n(W3 + W4 + W5)\n4-Tab Shell · Layered Home · Live Feed Timer\n24h Radial Clock · Nauka Decoder · Nega i terapija\nBackup/Import UI · Postcard"] --> M3
    M3["M3: Platform Extensions & Build Isolation\n(W6)\nDual Sleep & Feed Live Activities · WidgetKit\nMetricKit + Redacted Logging · 3 Build Configs\nXcodeGen Sync"] --> M4
    M4["M4: Full Automated QA, A11y & Visual Verification\n(W7 Independent Verifier)\nXCUITest + performAccessibilityAudit() on SE & 16\n11 Labeled Synthetic Screenshots\nForbidden-Copy & Release-Binary Audits"] --> M5
    M5["M5: Review-Ready Handoff & Human Gates\n(Coordinator + W7)\nUpdate Threat Model, Clinical Pack, Privacy Pack, Runbook\nGitHub Actions CI Green · STOP for Owner Review"]
```

### Mandatory Verification Commands Per Milestone
1. **Core Swift 6 Build & Tests (macOS CLI — fast inner loop):**
   ```bash
   cd /Users/kljaja01/Desktop/mali-ritam/ios/LittleRhythmCore
   swift build -c debug
   swift test
   swift run LittleRhythmCoreCLIHarness
   ```
2. **XcodeGen Project Regeneration & Drift Check:**
   ```bash
   cd /Users/kljaja01/Desktop/mali-ritam/ios
   xcodegen generate --spec project.yml
   ```
3. **Full iOS Simulator Build & Test (Debug + Release Isolation Check):**
   ```bash
   cd /Users/kljaja01/Desktop/mali-ritam/ios
   xcodebuild build -project LittleRhythm.xcodeproj -scheme LittleRhythmApp -configuration Release -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
   xcodebuild test -project LittleRhythm.xcodeproj -scheme LittleRhythmApp -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
   ```
4. **Forbidden-Copy Audit Script:**
   ```bash
   /Users/kljaja01/Desktop/mali-ritam/ios/scripts/audit_copy_and_release.sh
   ```

---

## 3. Ready-to-Paste Master Coordinator Kickoff Prompt

Copy and paste the entire block below into your next coding session (ideally using `/teamwork` or a multi-agent coordinator workflow) to launch the engineering team:

```text
You are the Principal Engineering Coordinator leading a multi-agent team to
implement Mali Ritam / Little Rhythm iOS v2 in /Users/kljaja01/Desktop/mali-ritam/ios/.

BEFORE WRITING ANY CODE, read the canonical blueprint and guardrails in full:
1. /Users/kljaja01/Desktop/mali-ritam/ios/docs/README.md
2. /Users/kljaja01/Desktop/mali-ritam/ios/docs/01-PRODUCT-REQUIREMENTS.md
3. /Users/kljaja01/Desktop/mali-ritam/ios/docs/02-ARCHITECTURE-AND-DATA-CONTRACT.md
4. /Users/kljaja01/Desktop/mali-ritam/ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md
5. /Users/kljaja01/Desktop/mali-ritam/ios/docs/04-CLINICAL-COPY-AND-COMPLIANCE.md
6. /Users/kljaja01/Desktop/mali-ritam/ios/docs/05-ENGINEERING-QA-CICD-AND-OPERATIONS.md
7. /Users/kljaja01/Desktop/mali-ritam/ios/docs/06-MULTI-AGENT-EXECUTION-PLAYBOOK.md
8. /Users/kljaja01/Desktop/mali-ritam/ios/docs/07-MONETIZATION-AND-GROWTH-PLAN.md
9. /Users/kljaja01/Desktop/mali-ritam/.agents/rules/little-rhythm-ios-guardrails.md

HARD OPERATIONAL BOUNDARIES:
- COMMUNICATION WITH OWNER: Whenever you ask the user questions, present options,
  or report milestone progress, write in plain, everyday Serbian (sr-Latn, Ekavica)
  without technical jargon — explain everything in simple product/user terms.
- Work ONLY inside /Users/kljaja01/Desktop/mali-ritam/ios/ and .github/workflows/.
  NEVER edit legacy web files under src/ or lib/, and NEVER open, read, or log .env.local.
- Keep iOS 17.0 deployment target, Swift 6 strict concurrency, and ZERO third-party
  Swift dependencies (Apple frameworks only: SwiftUI, Canvas, Charts, SQLite3,
  CryptoKit, ActivityKit, WidgetKit, AppIntents, CoreHaptics, MetricKit, OSLog).
- Do NOT deploy, enroll in paid services, upload to TestFlight, submit to App Store
  Connect, recruit testers, or access any real family data.
- Strictly enforce Quiet Bedside Notebook UI standards, gender-neutral Serbian
  (sr-Latn Ekavica) + full English (en) parity, and the 3-Layer Pediatric Trust
  Boundary (zero clinical verdicts, zero fake zeros, zero Netflix branding, zero
  wake-window countdowns, strict privacy isolation of Nega i terapija).

EXECUTION PLAN:
Orchestrate the 7 workstreams (W1–W7) defined in 06-MULTI-AGENT-EXECUTION-PLAYBOOK.md
respecting strict file ownership and milestone gates M0 through M5:
- M0/M1 (Wave 1): Freeze Swift 6 models & repository protocols -> build and fully test
  LittleRhythmCore v2 (atomic SQLite v1->v2 migration with babies table, origin_device_id
  & outbox_ops, EntitlementProviding free-core stub, active feed & sleep drafts,
  CareTherapyService, RhythmEngine, bilingual ScienceCatalog, CryptoKit AES-GCM JSON
  Backup/Restore, Legacy Web App JSON Importer, Free Nara Baby & Huckleberry CSV Importer,
  gender-neutral FamilyPostcardFormatter, sanitized WidgetProjectionStore, SyncEngine protocol).
  Do not link unused StoreKit/CloudKit entitlements in Release 1.0.
  Do not proceed to Wave 2 until swift build, swift test, and LittleRhythmCoreCLIHarness
  pass 100%.
- M2 (Wave 2 — parallel): Build W3 (4-tab shell, Layered Bedside Home, 2-tap + Live L/R
  Breastfeeding timer, enhanced Diaper & Sleep capture sheets), W4 (Canvas 24h Radial
  Rhythm Clock, Swift Charts 7-day views, Nauka tab & Blumberg sleep decoder), and W5
  (Day-grouped Zapisi, Nega i terapija management, Optional Baby Profile, Backup/Restore,
  Legacy Web JSON & Nara/Huckleberry CSV Import UI, quiet external 2-question Release 2.0
  Caregiver-OS poll link, Dnevna razglednica).
- M3 (Wave 2B): Build W6 (Dual Sleep & Feed Lock Screen Live Activities with unlock-gated
  intents, opt-in Privacy-Safe Home Screen Widget via App Group projection, MetricKit +
  redacted os.Logger + Zero-PII Diagnostic Bundle, Debug/BetaSynthetic/Release .xcconfig
  isolation, XcodeGen project sync, PrivacyInfo.xcprivacy).
- M4/M5 (Wave 3 — Independent Verifier W7): Run automated forbidden-copy & release-bundle
  audits, full XCUITest suite + performAccessibilityAudit() on both small (iPhone SE) and
  standard (iPhone 16) simulators, generate the 11-scenario labeled synthetic screenshot
  pack (Light, Dark, AX5, Empty, 3-Day Gap, Active Timers, Rhythm Clock, Science Decoder,
  Nega i terapija, Error/Undo), write .github/workflows/ios-ci.yml, and update
  THREAT_MODEL.md, QA_DEVICE_RUNBOOK.md, CLINICAL_AND_COPY_REVIEW_PACK.md,
  PRIVACY_AND_APP_STORE_PACK.md, and CHANGELOG.md.

REPORTING AT EACH MILESTONE GATE:
Report completed workstream IDs, changed file paths, exact commands run, real
pass/fail/not-run test counts, labeled synthetic simulator screenshot paths, and
explicitly flag any check requiring a physical iPhone or human clinical/legal sign-off
as NOT RUN. Stop cleanly at M5 with a review-ready local build and verification dossier.
```

</details>
