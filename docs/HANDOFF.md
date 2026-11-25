# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Debt:** [`docs/TECH_DEBT.md`](TECH_DEBT.md)

- **Handoff Timestamp (UTC):** `2026-11-25T17:22:00Z`
- **Outgoing Account / Environment:** `Account: A` (Settings UI, Config, Core Links & Docs) · PR `#30` (`feat/domain-maliritam-com-and-settings-links`) · Linux Devbox (Antigravity)
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Latest Verified `main` Baseline:** `PR #30` (`feat/domain-maliritam-com-and-settings-links` — `maliritam.com` domain migration + Settings Privacy/Terms links, `100/100` tests, `309/309` bilingual keys, `57/57` hook & sensor tests)

## Completed in Current Session (`PR #30`, `Account: A`)

1. **Canonical Domain Switch (`littlerhythm.app` -> `maliritam.com`):**
   - Set `LR_FEEDBACK_BOARD_URL = https:/$()/maliritam.com/feedback` in [`Release.xcconfig`](../ios/Config/Release.xcconfig).
   - Added [`PublicSiteLinks.swift`](../ios/LittleRhythmCore/Sources/RhythmContent/PublicSiteLinks.swift) (`LittleRhythmPublicLinks`) with canonical `https://maliritam.com/privacy`, `https://maliritam.com/terms`, `https://maliritam.com/feedback`, and HTTPS Info.plist resolver.
   - Updated [`AppStore+Feedback.swift`](../ios/LittleRhythmApp/State/AppStore+Feedback.swift) fallback URL from `https://littlerhythm.app/feedback` to `https://maliritam.com/feedback`.
   - Replaced `littlerhythm.app` and `support@littlerhythm.app` with `maliritam.com` and `support@maliritam.com` in [`PRIVACY_AND_APP_STORE_PACK.md`](../ios/PRIVACY_AND_APP_STORE_PACK.md), [`FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md), and [`GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md).
2. **Bilingual Settings Privacy & Terms Links (`maliritam.com/privacy` & `maliritam.com/terms`):**
   - Added `settingsLegalSection` (`"Privatnost i uslovi"` / `"Privacy & terms"`), `settingsPrivacyPolicyLink` (`"Politika privatnosti"` / `"Privacy Policy"`), and `settingsTermsOfUseLink` (`"Uslovi korišćenja"` / `"Terms of Use"`) in [`L10n+SheetsAndSettings.swift`](../ios/LittleRhythmApp/Design/L10n+SheetsAndSettings.swift) and [`Localizable.xcstrings`](../ios/LittleRhythmApp/Resources/Localizable.xcstrings) (`309/309` keys with 100% `sr-Latn` + `en` parity).
   - Added [`SettingsLegalLinksSection.swift`](../ios/LittleRhythmApp/Views/SettingsLegalLinksSection.swift) (`54` lines, Quiet Bedside Notebook `notebookLedgerSurface` + `NotebookHairlineDivider`, `>= 44 pt` hit targets, AX5-safe wrapping, decorative arrow `.accessibilityHidden(true)`) and wired it cleanly in [`UtilitySheets.swift`](../ios/LittleRhythmApp/Views/UtilitySheets.swift) right above `eraseSection`.
   - Added [`PublicSiteLinksTests.swift`](../ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/PublicSiteLinksTests.swift) (`+2` `@Test` cases covering HTTPS URLs, invalid/placeholder fallback rejection, `Release.xcconfig`, `AppStore+Feedback.swift`, `SettingsLegalLinksSection.swift`, and `Localizable.xcstrings`).

## Latest Verification Evidence

- **Local Linux `./scripts/check.sh --base origin/main`:** **PASS (exit `0`)** — Swift `6.3.2` + SwiftLint `0.65.1` (`0` violations across all new/compact Swift files), `swift format lint --strict` clean, `100/100` `LittleRhythmCore` Swift Testing `@Test` cases across `18` suites, `309/309` bilingual keys (`sr-Latn` Ekavica + `en`), `153` 5.1.3(ii) Swift files, `122` test functions, `36/36` WCAG Day/Night contrast pairs, `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption=NO`, `check-docs-drift.py` clean, and `57/57` hook & static-sensor tests.
- **`swiftc -parse -swift-version 6` + `check_copy_and_privacy.py` + Independent Review (`/independent-review`):** **PASS** on `AppStore+Feedback.swift`, `L10n+SheetsAndSettings.swift`, `SettingsLegalLinksSection.swift`, and `UtilitySheets.swift`; fresh read-only `/independent-review` verdict **`APPROVE WITH MINOR NOTES`** (Red-to-Green confirmed in `PublicSiteLinksTests`; reminded to ensure Cloudflare Pages routes `/privacy`, `/terms`, `/feedback` and `support@maliritam.com` before App Review / Stage B).
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Local `xcodegen`, `xcodebuild`, `RhythmBackup` (CryptoKit/CommonCrypto), `LittleRhythmCoreCLIHarness`, `sips`, and `codesign` — execute inside `.github/workflows/testflight-upload.yml` on `macos-26`.
- **`BLOCKED (needs TestFlight on iPhone)`:** Physical iPhone Safari link launch check for `maliritam.com/privacy`, `maliritam.com/terms`, and `maliritam.com/feedback` inside Settings / FeedbackSheet, AX5 layout check on `SettingsSheet`, and 3–5 nights QA (`ios/QA_DEVICE_RUNBOOK.md` §§2–5).

## Single Recommended Next Action

- **Stage 1 — Founder Action (Ship TestFlight Build #1 From `main`):** Ensure Cloudflare Pages serves `https://maliritam.com/privacy`, `https://maliritam.com/terms`, and `https://maliritam.com/feedback` (and activate `support@maliritam.com` before public Stage B), then follow [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) Section 1 from iPad Safari + offline `a-Shell` to register `group.com.kljaja.littlerhythm` + both explicit App IDs, generate the persistent `-legacy` `.p12`, save the 7 GitHub Secrets, set a modest Actions cap (`~$5/mo`), and tap **Run workflow** on **`TestFlight Cloud Upload (Mac-Free iPad Pipeline)`** for Build #1.

## Do-Not-Touch / Warnings for Next Agent

- **Do NOT** run `refactor/split-utility-sheets` (Phase 3F) ahead of Build #1 physical iPhone testing and Serbia pilot validation — it is intentionally parked.
- **Do NOT** start coding `v1.1`–`v2.0` features from `ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md` until `v1.0.0` completes TestFlight validation.
- **Do NOT** add telemetry, popups on `HomeView`, email collection, streaks, or paywalls on core logging.
- **Do NOT** ask the Product Owner to use a Mac or repeat decided items in `docs/FOUNDER_DECISIONS.md`.
- **Do NOT** read, index, or modify `legacy-web/` or re-commit `ios/LittleRhythm.xcodeproj/` (`ADR-019`).
