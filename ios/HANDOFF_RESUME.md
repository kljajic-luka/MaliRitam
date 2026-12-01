# Mali Ritam / Little Rhythm iOS v2 (Release 1.0) — Final Completion Dossier (`M0`–`M5` Complete)

> **ARHIVA (Završni tehnički zapis talasa M0–M5):** Svi inženjerski talasi (`M0`–`M5`) su u potpunosti završeni i provereni. **Jedino živo mesto istine za vođenje projekta sada je [`GLAVNI_KOMPAS.md`](GLAVNI_KOMPAS.md).**

**Status:** `M0`, `M1`, `M2`, `M3`, `M4`, and `M5` COMPLETE & VERIFIED (`Release 1.0` Simulator Build, Tests, Visual QA, & Compliance Docs Ready)  
**UTC Timestamp:** `2026-11-22T18:10:00Z`  
**Working Directory:** `/Users/kljaja01/Desktop/mali-ritam`  
**Historical Specs:** [iOS v2 blueprint](docs/README.md). For active engineering sessions, start with [`AGENTS.md`](../AGENTS.md).

---

## 1. Completed Milestones Summary (`M0`–`M5`)

| Milestone | Status | Verification Evidence |
|---|---|---|
| **M0 — Toolchain, Simulators & Freeze** | **COMPLETE** | `Xcode 27.2` (`27B52`), `Swift 6.0`, `iOS 18.1` Simulator runtime.<br>Simulators:<br>- `MaliRitam-SE3` (`iPhone SE (3rd gen)`, 375 pt): **`C89D9122-7851-4973-8E37-EB1AAE96BB26`**<br>- `MaliRitam-iPhone16` (`iPhone 16`): **`02030D7D-DDD9-4749-A3C6-1BF2782139BF`** |
| **M1 — `LittleRhythmCore` v2 (W1 + W2 + W7 Core)** | **COMPLETE** | `swift test` **`73/73`** across `10` suites (`0` failures). |
| **M2 — `LittleRhythmApp` v2 UI (W3 + W4 + W5)** | **COMPLETE** | 12 SwiftUI views (`HomeView`, `RitamView`, `RhythmRadialClockView`, `NaukaView`, `HistoryView`, `CaptureSheets`, `UtilitySheets`, `CareTherapyViews`, `BackupImportSheets`, `FamilyPostcardSheet`, `OnboardingView`, `RootView`) + **`278/278`** bilingual `Localizable.xcstrings` (`sr-Latn` Ekavica & `en`). |
| **M3 — Platform Extensions, Build Isolation & Xcode Sync (W6)** | **COMPLETE** | Dual Sleep & Breastfeeding Live Activities (`.requiresAuthentication` on all write intents), `LatestLedgerWidget` (3-timestamp opt-in projection only), 6 App Intents, `DiagnosticsManager` (8 redacted `os.Logger` categories + MetricKit subscriber + zero-PII diagnostic bundle), `UITestScenarioSeeder` (`#if DEBUG \|\| LR_ALLOW_SYNTHETIC_FIXTURES`), `Config/{Debug,BetaSynthetic,Release}.xcconfig`, entitlements, `Info.plist`, manual `project.yml` + `project.pbxproj` sync, `ZERO_LEAKS` in `Release` binaries. |
| **M4 — W7 QA, Accessibility & Visual Verification** | **COMPLETE** | - `swift run LittleRhythmCoreCLIHarness`: **`41/41`** PASS<br>- `ios/scripts/audit_copy_and_release.sh`: **PASS (exit `0`)**<br>- `LittleRhythmAppUITests` (13-step end-to-end v2 flow + `performAccessibilityAudit()`): **PASS** on both `MaliRitam-iPhone16` and `MaliRitam-SE3`<br>- `LittleRhythmVisualQATests` (11 scenarios / 15 labeled PNGs exported to `ios/qa-artifacts/screenshots/` and visually inspected via `read_file`): **PASS** on both `MaliRitam-iPhone16` and `MaliRitam-SE3` |
| **M5 — W7 CI & Compliance Docs** | **COMPLETE** | - `.github/workflows/ios-ci.yml` (3-job GitHub Actions pipeline)<br>- Updated `ios/THREAT_MODEL.md`, `ios/QA_DEVICE_RUNBOOK.md`, `ios/CLINICAL_AND_COPY_REVIEW_PACK.md`, `ios/PRIVACY_AND_APP_STORE_PACK.md`, and `ios/CHANGELOG.md` |

---

## 2. Visual QA Screenshot Artifact Inventory (`ios/qa-artifacts/screenshots/`)

All 15 canonical `SYNTHETIC SIMULATOR CAPTURE` PNGs are stored in `ios/qa-artifacts/screenshots/`:
1. `01-onboarding-light.png`
2. `01-onboarding-dark.png`
3. `02-home-empty-light.png`
4. `02-home-3day-gap-light.png`
5. `03-home-populated-light.png`
6. `03-home-populated-dark.png`
7. `04-home-active-sleep-and-feed-dark.png`
8. `05-home-ax5-accessibility-light.png`
9. `06-feed-sheet-quick-and-timer-dark.png`
10. `07-home-saved-undo-and-error-states.png`
11. `08-ritam-clock-and-charts-light.png`
12. `08-ritam-clock-dark.png`
13. `09-nauka-decoder-and-cards-light.png`
14. `10-zapisi-day-grouped-and-care-light.png`
15. `11-handoff-checkup-postcard-light.png`

---

## 3. Honesty Gate — Pending Physical Hardware & Human Sign-Offs (`NOT RUN`)

- **Physical iPhone Hardware Verification (`NOT RUN`):** Lock Screen Passcode/Face ID prompt on Live Activity write intents, OLED true-black & dark-room comfort, physical CoreHaptics transients, and physical WidgetKit refresh cadence must be executed by the Product Owner on physical iPhone hardware per `ios/QA_DEVICE_RUNBOOK.md`.
- **External Human Clinical, Native Serbian Language & Legal Sign-Off (`NOT RUN`):** Pediatric advisor (`Nauka` & `Nega i terapija` boundaries), native Serbian editor (`sr-Latn` Ekavica tone), and legal counsel (`PrivacyInfo.xcprivacy` & health disclaimers) remain `NOT RUN` pending human sign-off per `ios/CLINICAL_AND_COPY_REVIEW_PACK.md` and `ios/PRIVACY_AND_APP_STORE_PACK.md`.
