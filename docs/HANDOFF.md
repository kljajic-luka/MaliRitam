# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **`ADR-027` WOW Spec:** [`docs/design/2026-11-27-wow-effect-and-versioning-spec.md`](design/2026-11-27-wow-effect-and-versioning-spec.md) | **`ADR-028` AI Spec:** [`docs/design/2026-11-27-calm-ai-companion-v120.md`](design/2026-11-27-calm-ai-companion-v120.md)

- **Handoff Timestamp (UTC):** `2026-11-27T19:50:00Z`
- **Outgoing Account / Environment:** `Account: A` · Branch `feat/swift-playgrounds-ipad-export` (ready for PR / merge to `main`) · Windows + WSL2 Ubuntu Swift `6.3.2` + SwiftLint `0.65.1`
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Verified `main` Baseline (`#63` `a2a41f7` + PR #64–#66):** `WOW-001`..`004` (`ADR-027`, `SQLite v3` zero-DDL) + Xcode 26 / Swift 6.0 compile & XCUITest / a11y audit hardening — `148/148` Linux `@Test` cases across `27` suites, `419/419` bilingual keys, `54/54` WCAG pairs, `63/63` hook tests, `check-site.py` PASS, strict `swift-format` & `swiftlint` clean.

## Completed in Current Session (`feat/swift-playgrounds-ipad-export` — Standalone iPad Swift Playgrounds 4.7 Bundle + Codemagic Workflow)

1. **Swift Playgrounds 4.7 Compatibility Guards (Zero Impact on Xcode / TestFlight Builds):**
   - Added [`ios/LittleRhythmApp/Design/AppAssetLookup.swift`](../ios/LittleRhythmApp/Design/AppAssetLookup.swift) and updated [`MascotView.swift`](../ios/LittleRhythmApp/Views/Components/MascotView.swift) & [`RitamExportCanvasViews.swift`](../ios/LittleRhythmApp/Views/Ritam/RitamExportCanvasViews.swift) so bundled mascot images resolve cleanly across both `Bundle.main` (Xcode) and `Bundle.module` (Swift Playgrounds `.swiftpm`).
   - Added `#if compiler(>=6.2)` fallback guards around iOS 26 `.glassEffect` in [`UndoBannerView.swift`](../ios/LittleRhythmApp/Views/Components/UndoBannerView.swift).
   - Isolated `WidgetKit` & `ActivityKit` calls in [`AppStore.swift`](../ios/LittleRhythmApp/State/AppStore.swift), [`SleepLiveActivityController.swift`](../ios/LittleRhythmApp/LiveActivity/SleepLiveActivityController.swift), and [`FeedLiveActivityController.swift`](../ios/LittleRhythmApp/LiveActivity/FeedLiveActivityController.swift) with `&& !SWIFT_PLAYGROUNDS`.
2. **Self-Contained `.swiftpm` Generator (`scripts/export-swiftpm.py`):**
   - Generates `dist/MaliRitam.swiftpm` (Swift 6, `AppleProductTypes` `.iOSApplication`, internal `LittleRhythmCore` targets excluding Linux-only `CSQLite`, `AppModule` with `Assets.xcassets`, `PrivacyInfo.xcprivacy`, `AppInfo.plist` with `ITSAppUsesNonExemptEncryption = false`, and `supportedDeviceFamilies: [.pad, .phone]`, excluding App Extensions, App Groups, `AppIntents`, and `Localizable.xcstrings`) and `dist/MaliRitam.swiftpm.zip` (`gitignored` under `/dist/`).
3. **Codemagic Cloud iOS SDK Compile + Download Artifact Workflow (`codemagic.yaml` & `ios/QA_DEVICE_RUNBOOK.md`):**
   - Added `ipad-playgrounds` workflow to [`codemagic.yaml`](../codemagic.yaml) (`mac_mini_m2` + Xcode `latest`) to export `MaliRitam.swiftpm`, verify `xcodebuild build` against both `generic/platform=iOS` and an available iPad/iPhone Simulator (`CODE_SIGNING_ALLOWED=NO`), and publish `dist/MaliRitam.swiftpm.zip` as a 1-tap iPad Safari download.
   - Documented standalone Swift Playgrounds 4.7 usage and scope limits (no Widgets, Live Activities, App Groups, or Siri Shortcuts) in [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1.6.

## Latest Verification Evidence

- **Local `scripts/export-swiftpm.py --output dist` + WSL2 `./scripts/check.sh --base origin/main`:** Executed after final edits (see session final check output: `419/419` bilingual keys, `check-docs-drift.py`, `63/63` hook tests, `check-site.py`, strict `swift-format` & `swiftlint`, and `148/148` Linux `LittleRhythmCore` `@Test` cases).
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Apple iOS 26 SDK compilation of `MaliRitam.swiftpm` (`xcodebuild build`) and `RhythmBackup` compilation cannot run on Windows/WSL2 Linux; run Codemagic `ipad-playgrounds` (and `ios-screenshots`) on `mac_mini_m2` before opening on iPad Swift Playgrounds 4.7.
- **`BLOCKED (needs TestFlight on iPhone)`:** Physical iPhone 3–5 night validation (Build #1 target ~8 December 2026).

## Single Recommended Next Mission

- **Push & Merge `feat/swift-playgrounds-ipad-export` -> Run Codemagic `ipad-playgrounds` & `ios-screenshots` -> Open `MaliRitam.swiftpm.zip` on iPad & Cut TestFlight Build #1:** Run Codemagic `ipad-playgrounds` to verify iOS SDK compilation and download `MaliRitam.swiftpm.zip` on iPad, review `ios-screenshots` simulator video on iPad, complete iPad Safari App Store Connect / Cloudflare setup (`ios/QA_DEVICE_RUNBOOK.md` §1), and trigger `.github/workflows/testflight-upload.yml` **Build #1**.

## Do-Not-Touch / Warnings for Next Agent

- **Zero SQLite DDL Changes:** `PRAGMA user_version = 3` and `JSONBackupCodec.schemaVersion = 2` remain untouched through TestFlight Build #1 (`ADR-028` is strictly `v1.2.0`).
- **No MacBook Available & Quarantine Intact:** Never ask the Product Owner for local Mac/Xcode commands, never touch `legacy-web/`, and never re-ask decided rows `1`–`12` in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md).
