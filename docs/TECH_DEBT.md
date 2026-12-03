# Mali Ritam / Little Rhythm — Technical Debt & Modularization Tracker

> Ranked tracker of structural debt, CI optimization milestones, and deferred v1.1/v2.0 hooks. Updated whenever debt is discovered or retired.

## High Priority (Phase 2 — Compiler Boundaries & Cheap Linux Core Tests)

- **[DONE · Phase 2B · Architecture] Modularize `LittleRhythmCore` into 5 scoped SPM targets (`ADR-018`):**
  - Split into `RhythmDomain` (Foundation only), `RhythmContent` (Foundation + `RhythmDomain`), `RhythmSharedBridge` (Foundation + `RhythmDomain` + `RhythmContent`, zero SQLite3), `RhythmStorage` (`SQLite3`/`CSQLite` + `#if canImport(Darwin)` guards), and `RhythmBackup` (`CryptoKit`/`CommonCrypto`).
  - `LittleRhythmWidgets` now links exclusively to `RhythmSharedBridge`, and Tier 2 Linux ARM64 CI (`$0.005/min`) runs core + SQLite + `v1 -> v3` migration tests on every push.
- **[DONE · Phase 2A · Safety] Eliminate `try!` fallback in `AppStore.swift:197` and 5 `UUID(...)!` literals:**
  - Resolved via non-throwing `InMemoryFallbackRepository` and 16-byte tuple `UUID(uuid:)` initializers (`0` production force unwraps / `try!` remaining across `ios/`).
- **[DONE · Phase 2A · Test Net] Expand DST (23h/25h) and Backup Restore Rollback characterization tests:**
  - Added `DSTTransitionTests.swift` (`Europe/Belgrade` & `America/New_York` 23h/25h DST, leap day `2028-02-29`, timezone travel) and `BackupRestoreRollbackTests.swift` (AAD header tampering, future schema rejection, on-disk SQLite atomic rollback, widget projection purge), plus fixed the `'Pregledi'` toolbar race in `LittleRhythmAppUITests.swift`.

## Pre-Public-Launch Hardening Gates (`ADR-022` — All Completed on `main`)

- **[DONE · PR #21 (`e129c14`) · 3 a.m. Lock-Screen Safety] Class C `PendingIntentOps.jsonl` Atomic Spool + `isProtectedDataAvailable` Guard (`fix/live-activity-locked-spool`, Account B):**
  - Kept primary SQLite strictly at `FileProtectionType.complete` (Class A). Added `fsync` + POSIX `flock`-serialized Class C `PendingIntentOps.jsonl` inside `0o700` private App Support, pure `FeedLiveActivityTimerState` math, iOS 26 `supportedModes = .background`, monotonic unlock replay (`protectedDataDidBecomeAvailableNotification`), `eraseAllData()` purge, and `+8` `@Test` cases (`89/89`).
- **[DONE · PR #22 (`b3a9320`) · App Review Lexical Scrub] Rename `"Nega i terapija"` -> `"Dnevna nega"` / `"Daily care notes"` (`copy/daily-care-lexical-scrub`, Account A):**
  - Replaced all user-facing `"Nega i terapija"` / `"Care & therapy"` with `"Dnevna nega"` / `"Daily care notes"`, replaced category label `"Lek"` / `"Medication"` with `"Lična beleška"` / `"Custom note"` while keeping internal SQLite raw enum `'medication'` 100% compatible, reframed the 30-minute duplicate prompt into calm accidental double-tap debounce copy, synced clinical/glossary/runbook/harness files, tightened `scripts/lint-copy.py` & `audit_copy_and_release.sh`, and added `medicationRawEnumCompatibilityAndLexicalScrubLock` (`90/90`).
- **[DONE · PR #23 (`3d01e0b`) · Milestone 2 Mac-Free Pipeline] 1-Click iPad -> TestFlight Cloud Upload + Opaque App Icons (`ci/testflight-cloud-upload`, Account C):**
  - Built manual `.github/workflows/testflight-upload.yml` (`macos-26`, Xcode `26.6`, dual Xcode 26 + legacy profile dirs, `plistlib` profile validation, `sips -g hasAlpha`, `ZERO_LEAKS`, strict `codesign` + hex/quoted `ITMS-90035`/`FB25351765` NFC `csreq` guard, Admin ASC API Key upload — downgraded to least-privilege `App Manager` in Session S7 per `ADR-022` D5 alongside `v*` tag support & `build/<N>` traceability — with `xcrun altool` fallback), added opaque `1024×1024` RGB Day/Dark App Icons in `Assets.xcassets`, and rewrote `ios/QA_DEVICE_RUNBOOK.md` Section 1 for 100% Mac-free iPad Safari + offline `a-Shell`.
- **[DONE · Phase 4 Audit] Redact Remaining 5 Dynamic Numeric `os.Logger` Counts:**
  - Updated `AppStore.swift` (restore/import counts) and `DiagnosticsManager.swift` (MetricKit payload counts) from `privacy: .public` to `privacy: .private` (`0` unredacted numeric `os.Logger` interpolations remaining).

## Medium Priority (Phase 3 — Split Oversized Swift Files + Dead-Code Sweep)

- **[IN PROGRESS · Phase 3 · Maintainability] Split the remaining Swift files over 400 lines (internal hygiene only; does not block TestFlight; parked until after the pilot per `Founder Decision #13`):**
  - Live list and line counts: `python3 .agents/skills/audit-module/scripts/scan_swift_metrics.py ios` (never copy counts into this file — they go stale).
  - Already split: `SQLiteEventStore`, `NurseryTheme`, `CaptureSheets`, `HistoryView`, `HomeView`, `RitamView`, `RhythmRadialClockView`, `NaukaView` (see `ios/CHANGELOG.md` and git history).
  - Next priority after the pilot: `AppStore.swift` (central `@Observable` store; split into per-feature stores or use cases: feed, sleep, backup/import, care), then `UtilitySheets.swift`, `Models.swift`, `CareTherapyViews.swift`, `BackupImportSheets.swift`.
- **[DONE · CI honesty] `scripts/ci/cm_pr_failure_comment.sh` pre-step false-pass fixed:** `codemagic.yaml` (`ios-pr-check`) now clears stale `FAILED`/`PASSED` markers in Step 1 and writes a positive `PASSED` marker (`${CM_COMMIT:-passed}`) at the end of the final step (for both full runs and docs/site fast-pass runs). `scripts/ci/cm_pr_failure_comment.sh` posts `"passed"` only when `!FAILED` and `PASSED` matches `CM_COMMIT`, otherwise `"did not finish"`; covered by `scripts/ci/test-release-tools.py` (wired into `scripts/check.sh`).
- **[P1 · Before Wave 1 · CI flake / `ADR-032`] `DeviceBackupPolicyAndRestoreTests` "Legacy pre-S4 excluded install clears isExcludedFromBackup…" is flaky on Darwin:**
  - Seen on PR `#139` head `adb117d`: GitHub Tier 3 (`macos-26`, Xcode `26.6`) run [`47121626998`](https://github.com/kljajic-luka/MaliRitam/actions/runs/47121626998) attempt 1 failed with 4 issues, all on the **first** reopen after the simulated pre-S4 install (`DeviceBackupPolicyAndRestoreTests.swift` lines 87–88 + the two sidecar checks at 294: directory, DB, `-wal` and `-shm` still read `isExcludedFromBackup == true`); attempt 2 on the same SHA passed all tests. Linux skips these `#if canImport(Darwin)` checks, so only macOS runs can show it.
  - Not yet root-caused. Leads: (a) stale `URL` resource-value cache in the test helper under `swift test --parallel`; (b) the directory clear in `SQLiteEventStore+Connection.swift` uses `try?`, so a failed clear is silent. The second-launch checks passed in the failing run, which points to (a), but (b) would mean a restored family database stays out of device backup, so treat it as data-safety until proven test-only.
  - Fix in its own data-layer PR (Data-safety checklist + Product Owner approval; SQLite v3 / zero DDL unchanged). Until then, a Tier 3 re-run for this test is the Product Owner's call, and the PR must say which attempt was green.
- **[DONE · Recorded · Merge-gate exception] PR `#139` (Night Polish, `FD #25`) merged with an admin override:** Codemagic `ios-pr-check` never started (Codemagic `BILLING_NOT_ENABLED`, no build for `adb117d`), so the required check could not report. Substitute evidence: GitHub Tier 3 (`macos-26`, Xcode `26.6`, core tests + SwiftLint + Debug/BetaSynthetic simulator builds + `audit_copy_and_release.sh`) green on exact head `adb117d`, run `47121626998` **attempt 2** (attempt 1 red only on the flaky test above). Squash commit `65992f6`. See `Founder Decision #20` note.
- **[P2 · Post-pilot · R10 / Audit v3] Remaining post-pilot design & Mac-only items** (details: [`audits/2026-12-02-premium-audit-v3.md`](audits/2026-12-02-premium-audit-v3.md)):
  - `Localizable.xcstrings` mirrors copy that `L10n` mostly picks inline; prune legacy keys (`home.danas.feedCount.*`, `onboarding.bullet.*`) and decide one source of truth before adding languages.
  - Hedgehog moments V1 wave / V2 witness / V5 reader / V6 shelter run on the SwiftUI rig instead of AI clips; swap in clips if the art arrives and stays inside the 10 MB budget.
  - Layered Icon Composer icon waits for a Mac; rig RAM `<= 12 MB` is now guarded in CI by `09-mascot-memory` (`XCTMemoryMetric` + `scripts/ci/check_mascot_memory.py`, founder-accepted substitute for Mac Instruments).
- **[DONE · Build #1 · Premium Audit v2 -> v3] All 10 code-fixable polish items closed:** `#1` Night stays Night (`PR #133`, `FD #23`), `#2` one word/case + `lint-copy.py` guard, `#3` compact dual-timer card, `#4` synchronized Save/Undo motion, `#5` calm first-run empty Home, `#6` 8-journey UI test stability, `#7` one Home header row, `#8` asymmetric tab switch fade (Spec §4 amendment), `#9` Zapisi day summary on its own row, and `#10` hedgehog memory CI (`<= 12 MB`). See [`audits/2026-12-02-premium-audit-v3.md`](audits/2026-12-02-premium-audit-v3.md).
- **[P2 · Dead Code] Run `outskirts scan --strict --config ios/.outskirts.yml` after each module split:**
  - Prune unreachable helpers and stale view code left behind during refactoring.
- **[DONE · Phase 3B · Project Generation (`ADR-019`)] Transition `ios/LittleRhythm.xcodeproj` to gitignored XcodeGen output:**
  - `ios/project.yml` is now the single source of truth; `ios/LittleRhythm.xcodeproj/` is untracked & gitignored; Tier 3/4 CI, `testflight-upload.yml`, `xcode27-readiness.yml`, and `audit_copy_and_release.sh` run `./scripts/gen-xcodeproj.sh` and enforce 3-config build-setting & `PrivacyInfo.xcprivacy` parity.

## Low Priority / Release Gates (Phase 4 & Post-v1.0 Parking)

- **[DONE · S2 · PR #90] Automatic iOS app compile & core tests on PRs (`codemagic.yaml` `ios-pr-check`):** Added automatic `Mali Ritam — iOS PR Check` workflow (XcodeGen, Debug + Release compile, full 5-module `swift test`, diff-scoped strict SwiftLint, `audit_copy_and_release.sh`, docs/site fast-pass, SwiftPM cache, `cancel_previous_builds: true`) per `Founder Decision #20`, verified green on `#90` and red on throwaway broken-Swift `#91`, and enforced as a required check in `Protect main` (`id: 27902161`).
- **[P3 · Phase 4 Gate] Promote full-tree `--strict` lint & format (`./scripts/check.sh --all`):**
  - Flip CI from changed-file strict checking to entire `ios/` tree strict checking once Phase 3 reaches 0 files >400 lines.
- **[P3 · Platform Deadline] Verify Xcode 27.1+ / iOS 27 SDK & automate `iPhone Duo` screenshots (`1398 × 2034`, `2007 × 2853`) before April 2027:**
  - Run manual `workflow_dispatch` on GitHub's `xcode-27` image well ahead of Apple's April 2027 upload & screenshot mandate.
- **[P3 · App Store Connect] Configure `Lifestyle` + `9+` Age Rating + France (`FR`) exclusion + Accessibility Nutrition Labels (`ADR-022`):**
  - Set Regulated Medical Device Status = `No` if prompted; uncheck France (`FR`) at v1.0 launch pending ANSSI encryption declaration.
- **[Parked · v1.1.0 / v2.0 (`ADR-022`, `ADR-023`)]** `Mali Ritam Pro` StoreKit 2 one-time Family-Shareable unlock (`$9.99 USD` RS / `€24.99` EU / `$24.99` US, `watchOS` cut from `v1.1.0`, adding Routine-Only CloudKit `CKShare` with `Dnevna nega` physically excluded + Pumping/Milk-Stash Countdown + Newborn Weight Log + daytime `07:00–21:00` Pro overview), 4-wave maternal UX specs in `ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`, and hard-gated `Stage D` cross-platform sync (`>= 12,000–15,000` sustained MAU + priced smoke test + Serbian `d.o.o.` + EU/UK Art. 27 Reps + Android PWA).
