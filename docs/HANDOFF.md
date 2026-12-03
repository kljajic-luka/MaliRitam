# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Tech debt](TECH_DEBT.md) · [Pilot readiness gate](pilot/READINESS.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-03 · Claude Code session (Account C) · `FD #25` part 2 (`ADR-038`): PR [#140](https://github.com/kljajic-luka/MaliRitam/pull/140) **merged** as `7234946` (squash by the Product Owner, required Codemagic check bypassed per the `FD #20` note).
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Docs-only commit (first on the branch):** PR `#139` admin-override merge recorded in `TECH_DEBT.md` and as a `FD #20` note. Codemagic `BILLING_NOT_ENABLED` meant there was no build for `adb117d`, and GitHub Tier 3 (`macos-26`, Xcode `26.6`) was green on `adb117d`, run `47121626998`, attempt 2. Also new P1 debt: the flaky Darwin `DeviceBackupPolicyAndRestoreTests` "Legacy pre-S4" test (attempt 1 red on the first-reopen `isExcludedFromBackup` reads; not root-caused; `ADR-032` risk until proven test-only).
2. **Xcode 27.2 everywhere:** GitHub Tier 3 (`ios-ci.yml`) and `testflight-upload.yml` now use `runs-on: xcode-27` with `XCODE_APP=/Applications/Xcode_27.2.app` and fail loudly if it is missing. `codemagic.yaml` pins `"27.2"`. New `test_xcode_pin_parity` in `scripts/ci/test-release-tools.py`, proven red on a deliberate `27.1` drift. Tier 3 now runs builds/audits even after a red Core-test step and fails at the end (one paid run = full evidence). The first `xcode-27` job was never acquired by a runner (0 min); the retry ran on Xcode 27.2 / Swift 6.4.2 and failed only on the flaky "Legacy pre-S4" test.
3. **iOS 27 Live Activity layouts:** new `LittleRhythmWidgets/LiveActivitySurfaceAdaptive.swift` (`DynamicIslandWidthAdaptive` gated `#available(iOS 27.0, *)` on `isDynamicIslandLimitedInWidth`, `LiveActivityHostReader` on `showsWidgetContainerBackground`, `LimitedWidthGlyph`). Sleep: limited-width trailing is a moon (live) or "8 h+" (calm final). Feed: leading is a drop; trailing is the side initial or a pause glyph. StandBy: no hedgehog, larger bold timers, Night-ink tint edge to edge. Core `LiveActivitySurfaceLayout` (28 pt circle) has a new test.
4. **Docs:** `ADR-038`, Spec §6.5 amendment, `CHANGELOG [Unreleased]`, research-note row, engineering doc 05, `PROJECT_STATE`, `TASK_BOARD`, `GLAVNI_KOMPAS`, `QA_DEVICE_RUNBOOK`, `app-store-pre-submit` rule, swiftui-pro Xcode floor.

## Verification

- **PASS (Linux):** `./scripts/check.sh --base origin/main` (all 7 stages; `LittleRhythmCore` Linux suite incl. the new limited-width test; swift-format + SwiftLint strict on changed files).
- **GitHub Tier 3 on `xcode-27` / Xcode 27.2:** run `47132842240` attempt 2 on `32ca64e`: XcodeGen 3-config isolation, Debug + BetaSynthetic simulator builds (app + widget extension with the new Live Activity layouts) and `audit_copy_and_release.sh` (`ZERO_LEAKS`) **green**; job red only because of the flaky "Legacy pre-S4" test (291/292 green). That run surfaced the `ActivityState.pending` warning, now handled in `f2e8f1f` (one `case` line in `SleepLiveActivityController`). **Final merge head `17c5a9c`:** run [`47151522055`](https://github.com/kljajic-luka/MaliRitam/actions/runs/47151522055): builds + Release audit green, Core 291/292 (only the flaky "Legacy pre-S4" test red), `.pending` warning gone. Today `xcode-27` got a runner on 3 of 8 tries (15 min queue each; 0 min billed when not acquired). See the P1 runner-availability debt.
- **Codemagic `ios-pr-check`:** cannot run (`BILLING_NOT_ENABLED`); the Product Owner merged `#140` on the GitHub Tier 3 evidence above (`FD #20` note). Product Owner confirmed: one manual GitHub macOS run per ready PR head while Codemagic is off; Build #1 stays on Xcode 27.2 and re-runs if no `xcode-27` runner picks it up.
- **BLOCKED (needs TestFlight on iPhone):** landscape Dynamic Island, two activities at once, StandBy (day + night red mode), and that the hedgehog still shows on the normal Lock Screen.

## Next Single Mission

- `Account C — Build #1: once Apple approval lands, run QA_DEVICE_RUNBOOK §1 setup, tag v1.0.0-beta.1 via ./scripts/release.sh and run testflight-upload.yml (xcode-27, Xcode 27.2).` In parallel, Account B: root-cause the flaky "Legacy pre-S4" Darwin test (data-layer PR, Data-safety checklist).

## Do not touch

`legacy-web/**`, signing secrets, raw art (`art/build1-raw` / iCloud only), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
