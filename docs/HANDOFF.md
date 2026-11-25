# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Debt:** [`docs/TECH_DEBT.md`](TECH_DEBT.md)

- **Handoff Timestamp (UTC):** `2026-11-25T09:14:00Z`
- **Outgoing Account / Environment:** `Account: C` (Governance / Skills) · Linux Devbox (Antigravity)
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Latest Verified `main` Baseline:** `PRs #21`–`#25` merged on `main` (**`0` open PRs remaining**; `.agents/skills/swiftui-pro/` active, `ios/` 100% Pre-TestFlight Ready)

## Completed in Recent Sessions (Pre-TestFlight Baseline + `swiftui-pro` Skill)

1. **PR #25 (`Account: C`) — `docs/add-swiftui-pro-skill` (Install `twostraws/SwiftUI-Agent-Skill` + Mali Ritam Overrides):**
   - Vendored Paul Hudson's MIT-licensed `swiftui-pro` skill (`twostraws/SwiftUI-Agent-Skill` @ `f2920b63995263f57b3e198674e89a602efba6d2`) with full `LICENSE` and all 12 reference guides under `.agents/skills/swiftui-pro/`.
   - Added `.agents/skills/swiftui-pro/references/mali-ritam-overrides.md` (loaded first from `SKILL.md`) locking Mali Ritam's `iOS 17.0+` / `Swift 6.0` / `Xcode 26.6` floor, Quiet Bedside Notebook tokens (`NurseryTheme.swift`, `NotebookSpacing`), calm 3 a.m. micro-animation guardrails, bilingual `L10n` contract, and privacy/storage invariants (independently reviewed -> `APPROVE`).
2. **PR #21 (`e129c14`, `Account: B`) — `fix/live-activity-locked-spool` (3 a.m. Lock-Screen & Watch Smart Stack Durability):**
   - Built atomic, `fsync` + POSIX `flock`-serialized Class C (`FileProtectionType.completeUntilFirstUserAuthentication`, `isExcludedFromBackup = true`) `PendingIntentOps.jsonl` spool (`PendingIntentSpool`, `PendingIntentDispatcher`, `EventService+IntentSpool`) inside private `0o700` App Support while keeping primary SQLite strictly Class A (`ADR-004`).
   - Added pure `FeedLiveActivityTimerState` math in `RhythmSharedBridge`; updated `StopSleepLiveActivityIntent`, `FeedLiveActivityIntents`, and `LittleRhythmShortcuts` to adopt iOS 26 `supportedModes = .background` and only end/update Live Activities after durable SQLite commit OR durable spool `fsync`.
   - Wired crash-idempotent monotonic unlock replay (`UIApplication.protectedDataDidBecomeAvailableNotification`) into `AppStore`, purged `PendingIntentOps.jsonl` on `eraseAllData()`, and added `+8` `@Test` cases (`89/89` green; independently reviewed -> `APPROVE`).
3. **PR #22 (`b3a9320`, `Account: A`) — `copy/daily-care-lexical-scrub` (App Review Guideline `1.4.1` & Clinical Pack Lock):**
   - Renamed all user-facing `"Nega i terapija"` / `"Care & therapy"` -> **`"Dnevna nega"` / `"Daily care notes"`** and category label `"Lek"` / `"Medication"` -> **`"Lična beleška"` / `"Custom note"`** while preserving internal SQLite/JSON raw enum `CareCategory.medication` (`"medication"`) and `LegacyWebImporter` compatibility 100% intact.
   - Reframed the 30-minute duplicate care-entry prompt into calm, gender-neutral accidental double-tap debounce copy (`Već zabeleženo nedavno` / `Already recorded recently`, `Dodaj još jedan unos` / `Add another entry`) in `sr-Latn` (Ekavica) and `en`.
   - Synced `COPY_GLOSSARY_SR.md`, `CLINICAL_AND_COPY_REVIEW_PACK.md`, `THREAT_MODEL.md`, `QA_DEVICE_RUNBOOK.md`, and `CoreTestRunner/main.swift`, hardened `scripts/lint-copy.py` & `ios/scripts/audit_copy_and_release.sh` against multiline/interpolated clinical regressions, and added `medicationRawEnumCompatibilityAndLexicalScrubLock` (`90/90` green; independently reviewed -> `APPROVE`).
4. **PR #23 (`3d01e0b`, `Account: C`) — `ci/testflight-cloud-upload` (Milestone 2 Mac-Free iPad -> TestFlight Pipeline):**
   - Created manual `workflow_dispatch`-only `.github/workflows/testflight-upload.yml` on `macos-26` (Xcode `26.6`, optional `build_number` defaulting to `github.run_number`, optional `run_ui_smoke` defaulting to `false`, isolated ephemeral keychain with `always()` cleanup, persistent `-legacy` OpenSSL `.p12`, 2 explicit App Store profiles installed/cleaned in both Xcode 26 `UserData/Provisioning Profiles` and legacy `MobileDevice/Provisioning Profiles` with `plistlib` exact App Group & expiry validation, `sips -g hasAlpha` icon check, `ZERO_LEAKS` & `PrivacyInfo.xcprivacy` archive audit, strict `codesign --verify` + hex/quoted `ITMS-90035`/`FB25351765` NFC `csreq` diacritic guard, and Admin ASC API Key upload with `xcrun altool` fallback).
   - Generated opaque `1024×1024` 8-bit RGB (zero alpha) Day & Dark Quiet Bedside Notebook App Icons (`ios/LittleRhythmApp/Resources/Assets.xcassets/AppIcon.appiconset/`) wired into `ios/project.yml` with unconditional target-scoped Release signing variables and safe `Automatic` / `Apple Development` defaults in `ios/Config/Release.xcconfig`.
   - Rewrote `ios/QA_DEVICE_RUNBOOK.md` Section 1 as a 100% Mac-free iPad Safari + offline iPad `a-Shell` guide (moving legacy Mac USB instructions into a collapsed `<details>` appendix; independently reviewed -> `APPROVE`).
5. **PR #24 (`52ee6d3`, `Account: C`) — Phase 4 Pre-TestFlight Readiness Audit & Docs Sync:**
   - Audited all `139` tracked Swift files, `ios/project.yml`, `ios/Config/*.xcconfig`, `Info.plist`s, entitlements, `PrivacyInfo.xcprivacy`, `LittleRhythmWidgets`, and `48/48` `LittleRhythmUITests` selectors (`63/63` app/widget/UI-test/harness files parsed cleanly under `swiftc -parse -swift-version 6`).
   - Redacted the last 5 dynamic numeric `os.Logger` counts (`AppStore.swift` backup/import counts & `DiagnosticsManager.swift` MetricKit counts) from `privacy: .public` to `privacy: .private`, and synced all living docs.

## Latest Verification Evidence

- **Local Linux `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main`:** **PASS (exit `0`)**
  - `lint-copy.py` / `copy-compliance-check`: `282/282` bilingual keys, `62` Swift files, `36/36` Day & Night WCAG contrast pairs, `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption=NO`, secret hygiene clean.
  - `check-docs-drift.py`: **PASS** (`AGENTS.md` budget, links, rules, `legacy-web/` untouched).
  - `scripts/hooks/test-hooks.py`: **PASS** (`33/33`).
  - `swift format lint --strict`: **PASS**.
  - `swift test --package-path ios/LittleRhythmCore --parallel`: **`90/90` tests in `15` suites PASS**.
- **`audit-module` (`scan_swift_metrics.py`) + Phase 4 Plist/Entitlements/Selector Audit:** **PASS** (`0` production `print`, `0` production force unwraps/`try!`, `0` `swiftlint:disable`, `0` unredacted numeric `os.Logger` counts, `48/48` XCUITest selectors intact, `2/2` opaque `1024×1024` RGB AppIcons).
- **Independent Reviews (`/independent-review` fresh read-only subagents):** **PASS (`APPROVE`)** on PR #21, PR #22, PR #23, and Phase 4 readiness sync.
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Local `xcodegen`, `xcodebuild`, `swiftlint`, `RhythmBackup` (CryptoKit/CommonCrypto), `LittleRhythmCoreCLIHarness` execution, `sips`, and `codesign` — all execute automatically inside `.github/workflows/testflight-upload.yml` on `macos-26`.
- **`BLOCKED (needs TestFlight on iPhone)`:** Physical iPhone 3 a.m. QA (`ios/QA_DEVICE_RUNBOOK.md` §§2–5), real Lock Screen / Watch Smart Stack verification, and human Pediatrician / *Patronažna sestra* / Serbian Language Editor sign-offs.

## Single Recommended Next Action

- **Founder Action (from iPad Safari + offline `a-Shell`, once Apple Developer Program enrollment clears):** Follow [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) Section 1 to register `group.com.kljaja.littlerhythm` + both explicit App IDs, generate the persistent `-legacy` `.p12`, save the 7 GitHub Repository Secrets, set a modest Actions spending cap (`~$5/mo`), and tap **Run workflow** on **`TestFlight Cloud Upload (Mac-Free iPad Pipeline)`** to ship **Build #1** to your iPhone.
- *(Optional `$0` Linux AI session while awaiting Apple enrollment)*: **Account A** — `refactor/split-utility-sheets` (split `ios/LittleRhythmApp/Views/UtilitySheets.swift`, `1,521` lines -> `<= 300`-line files).

## Do-Not-Touch / Warnings for Next Agent

- **Do NOT** start coding `v1.1`–`v2.0` features from `ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md` until `v1.0.0` completes TestFlight validation.
- **Do NOT** ask the Product Owner to use a Mac or repeat decided items in `docs/FOUNDER_DECISIONS.md`.
- **Do NOT** read, index, or modify `legacy-web/` or re-commit `ios/LittleRhythm.xcodeproj/` (`ADR-019`).
- **Do NOT** pass literal restricted secret extensions on `run_command` CLI (`scripts/hooks/guard-paths.py`).
