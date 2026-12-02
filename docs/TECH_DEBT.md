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
- **[P2 · Post-pilot · R10 premium audit] Design gaps bigger than R10's one-PR budget** (details: [`audits/2026-12-01-r10-premium-audit.md`](audits/2026-12-01-r10-premium-audit.md)):
  - `Localizable.xcstrings` mirrors copy that `L10n` mostly picks inline; prune legacy keys (`home.danas.feedCount.*`, `onboarding.bullet.*`) and decide one source of truth before adding languages.
  - Hedgehog moments V1 wave / V2 witness / V5 reader / V6 shelter run on the SwiftUI rig instead of AI clips; swap in clips if the art arrives and stays inside the 10 MB budget.
  - Rig RAM ≤ 12 MB and hitch-free motion need an Instruments pass once a Mac exists; the layered Icon Composer icon waits for the same Mac.
  - Zapisi's day summary line wraps right-aligned into two ragged lines at default text size; give it its own row under the date.
  - Manual `ios-screenshots` journeys `02-home-motion-tour` and `06-bedside-flows` are still red (test-only): the Nauka audit runs right after the tab fade and flags the citation line (7.08:1 when settled), and the bedside flow taps navigation button 0, now `Za smenu`, instead of Back. `03-onboarding-empty-mascot` intermittently hits the same audit flag on the `Zapisi` tab label. The rest pass. Fix = [Audit v2](audits/2026-12-02-premium-audit-v2.md) PR #6.
- **[P2 · Pre-Build #1 · Premium audit v2 (`Founder Decision #24`)] Ranked one-PR-each polish backlog to reach 5/5 on every spec §9 row:** see [`audits/2026-12-02-premium-audit-v2.md`](audits/2026-12-02-premium-audit-v2.md). Founder locked the pre-Build-#1 execution order (`2026-12-02`): **#1 Night stays Night** (`FD #23` / `ADR-037`, implemented) → **#2 one word, one case** → **#6 all 8 journeys green** → **#4 save/Undo move as one** → **#3 two timers at night** → **canvas mockups for #5 calm first-run Home + #7 one header row approved before code** → **#8 tab fade** → **#9 Zapisi summary**; founder runs the existing R10 iPhone checklist once TestFlight works.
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
