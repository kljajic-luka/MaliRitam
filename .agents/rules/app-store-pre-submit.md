---
trigger: manual
description: "Pre-TestFlight and App Store v1.0 submission compliance rubric. Mention explicitly with @app-store-pre-submit.md before tagging a release candidate."
---

# App Store v1.0 Pre-Submission Audit Rubric

Audit every item below and output a `PASS` / `FAIL` / `MANUAL-DEVICE-REQUIRED` / `MANUAL-HUMAN-REQUIRED` table (summarized in plain everyday Serbian `sr-Latn`, Ekavica for the Product Owner):

1. **Privacy Manifest & Privacy Report:** `ios/PrivacyInfo.xcprivacy` declares `NSPrivacyTracking = false`, `NSPrivacyTrackingDomains = []`, `NSPrivacyCollectedDataTypes = []`, and only active Required Reason API codes (`CA92.1`, `C617.1`; `1C8F.1` only if App Group `UserDefaults` is used; `E174.1` only if visibly handling low disk space). Confirm Xcode's generated Privacy Report matches `"Data Not Collected"`.
2. **Export Compliance & SDK / Lifecycle Floor:** `ios/LittleRhythmApp/Info.plist` sets `ITSAppUsesNonExemptEncryption = NO`. Confirm v1.0 builds with Xcode 26.6+ (iOS 26 SDK — mandatory since April 28, 2026) and verify one clean build under Xcode 27 (iOS 27 SDK, pure SwiftUI scene-based lifecycle) ahead of Apple's April 2027 mandate.
3. **Zero Third-Party SDKs, Release Isolation & Zero-PII Logging:** Zero external SPM packages, zero outbound network requests, `ZERO_LEAKS` of `SyntheticFixtures`/test launch flags in `Release` binaries (`ios/scripts/audit_copy_and_release.sh`), zero `print`/`debugPrint`/`dump`, and all dynamic numeric `os.Logger` values tagged `privacy: .private`.
4. **Guideline 1.4.1 & Regulated Medical Device Status:** Zero diagnostic/prescriptive/gendered copy across `278+` `Localizable.xcstrings` keys and Swift catalogs; inline clickable peer-reviewed citations + non-medical disclaimer directly beside every developmental card in `Nauka`; App Store Connect **Regulated Medical Device Status** set to **No** (mandatory for Health & Fitness / Medical apps in EEA, UK, and US by early 2027).
5. **Backup Integrity, Accessibility & Dead-Code Gates:** `BackupCrypto` (PBKDF2-HMAC-SHA256 600,000 iterations + AES-GCM AAD tamper & wrong-passphrase rejection + atomic restore rollback) passes; `XCUITest` `performAccessibilityAudit()` passes in Light & Dark Mode; `swiftlint --strict`, `swift format lint --strict`, and `outskirts scan --strict` pass cleanly.
6. **Physical iPhone Hardware Verification (`MANUAL-DEVICE-REQUIRED`):** Detached from Xcode debugger per `ios/QA_DEVICE_RUNBOOK.md`: 3 a.m. dark-room OLED comfort, 1-handed `<= 2` tap logging, `200%+` Dynamic Type (`AX5`), CoreHaptics, Face ID / passcode prompt on Lock Screen Live Activity intents, WidgetKit refresh cadence, and zero `0xdead10cc` background kills in macOS Console.app.
7. **External Human Sign-Offs (`MANUAL-HUMAN-REQUIRED`):** Pediatrician, visiting nurse (*patronažna sestra*), and native Serbian editor sign-offs recorded per `ios/CLINICAL_AND_COPY_REVIEW_PACK.md`, plus public Support & Privacy Policy URLs live per `ios/PRIVACY_AND_APP_STORE_PACK.md`.
