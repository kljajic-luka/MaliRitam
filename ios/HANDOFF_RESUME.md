# Mali Ritam / Little Rhythm iOS v2 (Release 1.0) — Resume Handoff (M3 Boundary)

> **ARHIVA (Istorijski zapis iz faze M3):** Ovaj dokument je zastareo — talas M4 i M5 su završeni naknadno (vidi `CHANGELOG.md`). **Jedino živo mesto istine za vođenje projekta sada je [`GLAVNI_KOMPAS.md`](GLAVNI_KOMPAS.md).**

**Stopped cleanly at:** M3 Complete / Early M4 (Quota-conservation graceful stop; `M0`, `M1`, `M2`, and `M3` Wave 2B `W6` are COMPLETE & VERIFIED)  
**UTC Timestamp:** `2026-11-22T16:15:00Z`  
**Working Directory:** `/Users/kljaja01/Desktop/mali-ritam`  
**Canonical Specs:** `ios/docs/README.md` (`01`–`07`) + `.agents/rules/little-rhythm-ios-guardrails.md`

---

## 1. Completed Milestones, Workstreams & Simulator Setup

| Scope | Status | Summary |
|---|---|---|
| **M0 — Toolchain, Simulators & Freeze** | **COMPLETE** | `Xcode 27.2` (`27B52`), `Swift 6.0`, `iOS 18.1` runtime (`xcodegen` is **NOT installed** — sync `project.yml` & `project.pbxproj` manually).<br>Simulators:<br>- `MaliRitam-SE3` (`iPhone SE (3rd gen)`, 375 pt): **`C89D9122-7851-4973-8E37-EB1AAE96BB26`**<br>- `MaliRitam-iPhone16` (`iPhone 16`): **`02030D7D-DDD9-4749-A3C6-1BF2782139BF`** |
| **M1 — `LittleRhythmCore` v2 (W1 + W2 + W7 Core)** | **CLOSED (Gate PASS)** | Frozen & untouched during M3. `swift test` **`73/73`** across `10` suites. **Do NOT redo M0/M1.** |
| **M2 — `LittleRhythmApp` v2 UI (W3 + W4 + W5)** | **COMPLETE & INTEGRATED** | All 12 `LittleRhythmApp/Views/*.swift` files (`HomeView`, `RitamView`, `RhythmRadialClockView`, `NaukaView`, `HistoryView`, `CaptureSheets`, `UtilitySheets`, `CareTherapyViews`, `BackupImportSheets`, `FamilyPostcardSheet`, `OnboardingView`, `RootView`) are now registered in `LittleRhythm.xcodeproj/project.pbxproj` and compile cleanly under `Debug`, `BetaSynthetic`, and `Release` (`0` errors, `0` warnings). **Do NOT redo M2 implementation.** |
| **M3 — Platform Extensions, Build Isolation & Xcode Sync (Wave 2B — W6)** | **COMPLETE & VERIFIED** | Implemented and verified all W6 deliverables:<br>- **Dual Live Activities:** `FeedActivityAttributes.swift`, `FeedLiveActivityController.swift`, `FeedLiveActivityIntents.swift` (`SwitchBreastSideLiveActivityIntent`, `PauseResumeFeedLiveActivityIntent`, `StopFeedLiveActivityIntent` with `.requiresAuthentication`, `openAppWhenRun = false`), `FeedLiveActivityWidget.swift` (`#121817`/`#E6EEE9`/`#9FD9C2`/`#2B3835`, `>= 44×44` buttons), plus updated `StopSleepLiveActivityIntent.swift` (`WidgetProjectionStore()` + `WidgetCenter.shared.reloadAllTimelines()`).<br>- **Privacy-Safe Home Screen Widget:** `LatestLedgerWidget.swift` (`StaticConfiguration` kind `"LatestLedgerWidget"`, `.systemSmall` + `.systemMedium`, reads ONLY `WidgetProjectionStore().read()`, shows neutral `"Uključi vidžet u Podešavanjima"` when nil), registered alongside both Live Activity widgets in `LittleRhythmWidgetsBundle.swift`.<br>- **App Intents:** Updated `LittleRhythmShortcuts.swift` (`IntentStorageBridge` with `WidgetProjectionStore()`, dual Live Activity sync, `BreastSideAppEnum`, `StartFeedTimerIntent`, `StopFeedTimerIntent` — 6 shortcuts total).<br>- **Zero-PII Observability & Seeding:** `DiagnosticsManager.swift` (8 redacted `os.Logger` categories under `com.kljaja.littlerhythm`, `MXMetricManagerSubscriber`, zero-PII diagnostic bundle with `device_model_class`, `schema_version`, `wal_mode`, feature toggles, integer counts, and non-PII note), wired into `LittleRhythmApp.swift` and `AppStore.swift`. Added `UITestScenarioSeeder.swift` (`#if DEBUG \|\| LR_ALLOW_SYNTHETIC_FIXTURES`, 12 synthetic scenarios via `-UITestSeedScenario <name>`).<br>- **Configs, Entitlements, Plists & Xcode Sync:** Created `Config/{Debug,BetaSynthetic,Release}.xcconfig`, `LittleRhythmApp.entitlements`, `LittleRhythmWidgets.entitlements` (App Group `$(LR_APP_GROUP_ID)` only), `LittleRhythmApp/Info.plist`, updated `LittleRhythmWidgets/Info.plist`, updated `Localizable.xcstrings` (**`278/278`** keys, `0` missing parity), and manually synced `project.yml` + `project.pbxproj`. |
| **M4 — W7 QA, A11y & Visual Verification** | **PARTIAL (Early Start)** | - `CoreTestRunner/main.swift` updated so `"terapija"` is scoped strictly to `Nega i terapija` / `CareCategory` (`40/41` passing; remaining `1` fail is `m2_swift_sources_zero_forbidden_copy: forbidden word 'lek' in CareTherapyViews.swift` at line `724`: `case .medication: return pick("Lek", "Medication")`).<br>- `LittleRhythmUITests/LittleRhythmVisualQATests.swift` created as a placeholder `testProbeDump()` stub and registered in `project.pbxproj` (must be replaced with the full 11-scenario matrix in M4).<br>- `audit_copy_and_release.sh`, updated `LittleRhythmAppUITests.swift`, dual-simulator `xcodebuild test`, and `ios/qa-artifacts/screenshots/*.png` are **NOT YET DONE**. |
| **M5 — W7 CI & Compliance Docs** | **NOT STARTED** | `.github/workflows/ios-ci.yml` and updates to the 5 root `ios/` docs (`THREAT_MODEL.md`, `QA_DEVICE_RUNBOOK.md`, `CLINICAL_AND_COPY_REVIEW_PACK.md`, `PRIVACY_AND_APP_STORE_PACK.md`, `CHANGELOG.md`) remain to be written. |

---

## 2. Complete File Inventory in `ios/`

All edits remain strictly confined to `/Users/kljaja01/Desktop/mali-ritam/ios/` (`src/`, `lib/`, `public/`, `tests/`, `.env.local` untouched by iOS M1–M3 work).

### A. Root `ios/` & Configs
- `ios/project.yml` *(W6 synced)*
- `ios/LittleRhythm.xcodeproj/project.pbxproj` *(W6 + `LittleRhythmVisualQATests.swift` synced)*
- `ios/PrivacyInfo.xcprivacy` *(validated `OK` via `plutil -lint`)*
- `ios/Config/Debug.xcconfig` *(W6 new)*
- `ios/Config/BetaSynthetic.xcconfig` *(W6 new)*
- `ios/Config/Release.xcconfig` *(W6 new)*
- `ios/THREAT_MODEL.md`, `ios/QA_DEVICE_RUNBOOK.md`, `ios/CLINICAL_AND_COPY_REVIEW_PACK.md`, `ios/PRIVACY_AND_APP_STORE_PACK.md`, `ios/CHANGELOG.md` *(still v1.0 — M5 must update all 5)*

### B. `ios/LittleRhythmApp/` (`26` `.swift` + `Localizable.xcstrings` + `Info.plist` + `.entitlements`)
- `LittleRhythmApp.swift` *(W6 modified)*, `Info.plist` *(W6 new)*, `LittleRhythmApp.entitlements` *(W6 new)*
- `Design/`: `NurseryHaptics.swift`, `NurseryTheme.swift`
- `Diagnostics/`: `DiagnosticsManager.swift` *(W6 new)*
- `Intents/`: `LittleRhythmShortcuts.swift` *(W6 modified)*
- `LiveActivity/`: `SleepActivityAttributes.swift`, `SleepLiveActivityController.swift`, `StopSleepLiveActivityIntent.swift` *(W6 modified)*, `FeedActivityAttributes.swift` *(W6 new)*, `FeedLiveActivityController.swift` *(W6 new)*, `FeedLiveActivityIntents.swift` *(W6 new)*
- `Resources/`: `Localizable.xcstrings` *(W6 modified — **`278/278`** `sr-Latn`+`en` keys)*
- `State/`: `AppStore.swift` *(W6 modified)*, `DatabaseLocator.swift`, `UITestScenarioSeeder.swift` *(W6 new — `#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES`)*
- `Views/`: `BackupImportSheets.swift`, `CaptureSheets.swift`, `CareTherapyViews.swift`, `FamilyPostcardSheet.swift`, `HistoryView.swift`, `HomeView.swift`, `NaukaView.swift`, `OnboardingView.swift`, `RhythmRadialClockView.swift`, `RitamView.swift`, `RootView.swift`, `UtilitySheets.swift` *(all 12 registered in `project.pbxproj`)*

### C. `ios/LittleRhythmWidgets/` (`4` `.swift` + `Info.plist` + `.entitlements`)
- `LittleRhythmWidgetsBundle.swift` *(W6 modified)*
- `SleepLiveActivityWidget.swift`
- `FeedLiveActivityWidget.swift` *(W6 new)*
- `LatestLedgerWidget.swift` *(W6 new)*
- `Info.plist` *(W6 modified)*, `LittleRhythmWidgets.entitlements` *(W6 new)*

### D. `ios/LittleRhythmUITests/` (`2` `.swift` — both registered in `project.pbxproj`)
- `LittleRhythmAppUITests.swift` *(still v1 assertions — M4 must update for 4-tab v2 UI + `performAccessibilityAudit()`)*
- `LittleRhythmVisualQATests.swift` *(currently a 24-line `testProbeDump()` stub — M4 must replace with full 11-scenario matrix)*

### E. `ios/LittleRhythmCore/` (Sources Frozen; `CoreTestRunner/main.swift` partially updated for M4)
- `Sources/**` & `Tests/**`: Frozen & closed from M1.
- `Tools/CoreTestRunner/main.swift`: Updated `terapija` scoping (currently `40/41`; needs `CareCategory.medication` `"lek"` scoping + v2 M3 token checks in M4).

---

## 3. Exact Verification Commands Run & Real Counts (at M3 Boundary)

- `cd /Users/kljaja01/Desktop/mali-ritam/ios/LittleRhythmCore && swift test` -> **PASS** (**`73/73`** tests in `10` suites, `0.376s`)
- `cd /Users/kljaja01/Desktop/mali-ritam/ios/LittleRhythmCore && swift run LittleRhythmCoreCLIHarness` -> **`40/41`** (`1` fail: `m2_swift_sources_zero_forbidden_copy: forbidden word 'lek' in CareTherapyViews.swift` line `724`)
- `xcodebuild build -project LittleRhythm.xcodeproj -scheme LittleRhythmApp -configuration {Debug,BetaSynthetic,Release} -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO` -> **PASS** across ALL 3 configs (`** BUILD SUCCEEDED **`, `0` errors, `0` warnings)
- `plutil -lint` on `PrivacyInfo.xcprivacy`, `LittleRhythmApp/Info.plist`, `LittleRhythmWidgets/Info.plist`, `LittleRhythmApp.entitlements`, `LittleRhythmWidgets.entitlements` -> **PASS** (`OK` on all 5)
- `plutil -p` on built `Release` `.app/Info.plist` & `.appex/Info.plist`:
  - `CFBundleIdentifier`: `com.kljaja.littlerhythm` / `com.kljaja.littlerhythm.widgets`
  - `LittleRhythmAppGroupIdentifier`: `group.com.kljaja.littlerhythm`
  - `LittleRhythmCaregiverPollURL`: `""`
  - `NSSupportsLiveActivities`: `true`
- `strings` on compiled `Release` binaries (`LittleRhythmApp` + `LittleRhythmWidgets`) -> **`ZERO_LEAKS`** (0 hits for `UITestResetLocalData`, `UITestSeedScenario`, `UITestScenarioSeeder`, `SyntheticFixtures`, `SKProduct`, `CKContainer`)
- `Localizable.xcstrings` Python parity check -> **PASS** (**`278/278`** keys, `0` missing)

---

## 4. Remaining Work Checklist (M4 -> M5)

- [ ] **M4 (Wave 3 — W7 Core CLI, Audit Script, XCUITest + `performAccessibilityAudit()`, 11 Screenshots):**
  1. Update `LittleRhythmCore/Tools/CoreTestRunner/main.swift`: scope `"lek"` strictly to `case .medication: return pick("Lek", "Medication")` inside `CareTherapyViews.swift` (keeping `"lek"` strictly forbidden everywhere else, including `MomSupportCatalog`, `ScienceCatalog`, and `Localizable.xcstrings` per `04-CLINICAL-COPY-AND-COMPLIANCE.md`) + add v2 M3 tokens (`FeedLiveActivityWidget`, `LatestLedgerWidget`, `DiagnosticsManager`, `RhythmRadialClockView`, `NaukaView`, `CareTherapyViews`, `BackupImportSheets`, `FamilyPostcardSheet`) -> **`41/41`** `LittleRhythmCoreCLIHarness`.
  2. Write & run `/Users/kljaja01/Desktop/mali-ritam/ios/scripts/audit_copy_and_release.sh` (exit `0`).
  3. Update `ios/LittleRhythmUITests/LittleRhythmAppUITests.swift` for v2 4-tab layout (`Početna`, `Ritam`, `Nauka`, `Zapisi`, `Pregledi` menu -> `Za pregled` / `Dnevna razglednica`, `Za smenu`, `Podešavanja`, `Nega i terapija`) + `performAccessibilityAudit()`.
  4. Replace `ios/LittleRhythmUITests/LittleRhythmVisualQATests.swift` stub with the 11 labeled screenshot scenarios (`01-onboarding-{light,dark}.png`, `02-home-{empty,3day-gap}-light.png`, `03-home-populated-{light,dark}.png`, `04-home-active-sleep-and-feed-dark.png`, `05-home-ax5-accessibility-light.png`, `06-feed-sheet-quick-and-timer-dark.png`, `07-home-saved-undo-and-error-states.png`, `08-ritam-clock-and-charts-light.png` + `08-ritam-clock-dark.png`, `09-nauka-decoder-and-cards-light.png`, `10-zapisi-day-grouped-and-care-light.png`, `11-handoff-checkup-postcard-light.png`), export PNGs from `.xcresult` into `ios/qa-artifacts/screenshots/`, run `xcodebuild test` on **BOTH** `MaliRitam-SE3` (`C89D9122-7851-4973-8E37-EB1AAE96BB26`) and `MaliRitam-iPhone16` (`02030D7D-DDD9-4749-A3C6-1BF2782139BF`), visually inspect **every PNG** with `read_file`, and fix any clipping/overlap/contrast/diacritic issue.
- [ ] **M5 (Wave 3 Final — W7 CI & Compliance Docs):**
  1. Write `/Users/kljaja01/Desktop/mali-ritam/.github/workflows/ios-ci.yml` (3-job pipeline per `05-ENGINEERING-QA-CICD-AND-OPERATIONS.md` §4).
  2. Update `ios/THREAT_MODEL.md`, `ios/QA_DEVICE_RUNBOOK.md` (use `#F7F4EF`/`#121817` palette), `ios/CLINICAL_AND_COPY_REVIEW_PACK.md`, `ios/PRIVACY_AND_APP_STORE_PACK.md`, `ios/CHANGELOG.md` (and `ios/HANDOFF_RESUME.md`).
  3. Run final verification wave (`swift test`, `swift run LittleRhythmCoreCLIHarness`, `audit_copy_and_release.sh`, `xcodebuild` Debug/BetaSynthetic/Release, `xcodebuild test` on SE3 & iPhone 16).
  4. Deliver final plain everyday Serbian (`sr-Latn`, Ekavica) dossier marking physical iPhone hardware checks and human clinical/language/legal sign-offs as `NOT RUN`.

---

## 5. Ready-to-Paste Resume Prompt

```text
/teamwork [skip-interview] Resume Mali Ritam / Little Rhythm iOS v2 (Release 1.0) in /Users/kljaja01/Desktop/mali-ritam from /Users/kljaja01/Desktop/mali-ritam/ios/HANDOFF_RESUME.md.

M0, M1 (LittleRhythmCore v2: 73/73 swift test), M2 (12 Views, 278/278 Localizable.xcstrings parity), and M3 (Wave 2B W6: Feed & Sleep Live Activities, LatestLedgerWidget, AppIntents, DiagnosticsManager, UITestScenarioSeeder, Config/{Debug,BetaSynthetic,Release}.xcconfig, entitlements, Info.plist, manual project.yml + project.pbxproj sync, Debug/BetaSynthetic/Release xcodebuild exit 0, Release binary ZERO_LEAKS) are COMPLETE — DO NOT redo M0, M1, M2, or M3.

Execute Wave 3 (M4 + M5) cleanly:
1. Finish M4 W7:
   - Update LittleRhythmCore/Tools/CoreTestRunner/main.swift to scope CareCategory.medication ("lek") strictly inside CareTherapyViews.swift line 724 + add v2 M3 tokens so LittleRhythmCoreCLIHarness passes 41/41.
   - Write & run ios/scripts/audit_copy_and_release.sh (exit 0).
   - Update LittleRhythmUITests/LittleRhythmAppUITests.swift for the 4-tab v2 UI + performAccessibilityAudit(), replace the probe stub in LittleRhythmVisualQATests.swift with the full 11-scenario matrix, and extract labeled PNGs to ios/qa-artifacts/screenshots/.
   - Run xcodebuild test on BOTH MaliRitam-SE3 [C89D9122-7851-4973-8E37-EB1AAE96BB26] and MaliRitam-iPhone16 [02030D7D-DDD9-4749-A3C6-1BF2782139BF], visually inspect every PNG via read_file, and fix any UI/a11y defects.
2. Complete M5 W7:
   - Write .github/workflows/ios-ci.yml.
   - Update ios/THREAT_MODEL.md, ios/QA_DEVICE_RUNBOOK.md, ios/CLINICAL_AND_COPY_REVIEW_PACK.md, ios/PRIVACY_AND_APP_STORE_PACK.md, and ios/CHANGELOG.md.
   - Run final verification wave across all builds/tests and report all updates in plain everyday Serbian (sr-Latn Ekavica), marking physical-device and human clinical/legal sign-offs as NOT RUN.
```
