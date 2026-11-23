# Session Handoff (3-Account Rotation Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Baseline:** [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md) | **Debt:** [`docs/TECH_DEBT.md`](TECH_DEBT.md)

- **Handoff Timestamp (UTC):** `2026-11-23T15:37:00Z`
- **Outgoing Environment:** Linux Devbox (Antigravity)
- **Active Git Branch:** `chore/phase-3b-xcodegen-single-source-of-truth` (branched from `main` at `32431db`)
- **Merged Milestones on `main`:** PR #1 (`bc143df` — Phase 0), PR #2 (`ba705e6` — Phase 1 + Ruleset), PR #3 (`1ab9520` — Phase 2A), PR #4 (`da68123` — Phase 2B: 5-target `LittleRhythmCore` + Linux ARM64 tests), PR #5 (`32431db` — Phase 3A: `SQLiteEventStore.swift` split into 17 `<= 268`-line files)

## Completed in This Session (Phase 3B)

1. **XcodeGen 1:1 Parity & Single Source of Truth (`ADR-019`):**
   - Updated `ios/project.yml` with explicit `LittleRhythmApp` scheme (`LittleRhythmUITests` attached, `parallelizable: false`), `SWIFT_ACTIVE_COMPILATION_CONDITIONS: "$(inherited)"` across `Debug`/`BetaSynthetic`/`Release` so `.xcconfig` flags are never shadowed, explicit SwiftPM product bindings (`LittleRhythmApp -> LittleRhythmCore`, `LittleRhythmWidgets -> RhythmSharedBridge`), `TARGETED_DEVICE_FAMILY: "1"`, `SUPPORTS_MACCATALYST: false`, `SWIFT_EMIT_LOC_STRINGS: true`, `ENABLE_USER_SCRIPT_SANDBOXING: true`, and extension `LD_RUNPATH_SEARCH_PATHS`.
   - Moved default `DEVELOPMENT_TEAM = T6C984AD64` into `ios/Config/{Debug,BetaSynthetic,Release}.xcconfig` right above `#include? "../Local.xcconfig"` so personal sideloading works out of the box while gitignored `Local.xcconfig` overrides cleanly.
   - Untracked and gitignored `ios/LittleRhythm.xcodeproj/`.
2. **CI & Release Verification Wiring:**
   - Added `./scripts/gen-xcodeproj.sh` (`brew install xcodegen`) + deterministic `xcodebuild -showBuildSettings` 3-config isolation checks in `.github/workflows/ios-ci.yml` (Tiers 3 & 4) and `.github/workflows/xcode27-readiness.yml`.
   - Updated `ios/scripts/audit_copy_and_release.sh` to auto-generate `LittleRhythm.xcodeproj` when absent and verify `PrivacyInfo.xcprivacy` is bundled inside both Release `.app` and `.appex`.
   - Updated `ios/QA_DEVICE_RUNBOOK.md` with `./scripts/gen-xcodeproj.sh` and non-iCloud `~/Code/mali-ritam` clone instructions, recorded `ADR-019`, and updated `CHANGELOG.md`, `TECH_DEBT.md`, `PROJECT_STATE.md`, and `HANDOFF.md`.

## Latest Verification Evidence

- `./scripts/check.sh --base main`: **PASS** on Linux (`278/278` bilingual keys, copy/privacy/plist compliance, docs & quarantine drift, path-guard hook).
- GitHub PR #6 Tier 1 (`ubuntu-slim`) + Tier 2 (`ubuntu-24.04-arm` Gitleaks v3 + Linux `swift test`) + Tier 3 (`macos-26` `xcodegen` generation + 3-config `-showBuildSettings` isolation + `Debug`/`BetaSynthetic`/`Release` unsigned builds + `PrivacyInfo.xcprivacy` bundle check + `ZERO_LEAKS` audit): **PENDING** live run upon PR creation.
- Local Mac `./scripts/gen-xcodeproj.sh` + physical iPhone 3 a.m. validation & detached Console.app `0xdead10cc` check: **BLOCKED (needs Mac/device)**.

## Exact Next Actions for Incoming Account (Execute in Order)

1. **Task 1 (Phase 3C — First UI or Core Oversized File Split, 1 Feature per PR):** Now that `.xcodeproj` is generated automatically from `ios/project.yml`, split oversized Swift files cleanly one module per PR (`20` remaining in `docs/AUDIT_BASELINE.md`): e.g. `UtilitySheets.swift` (1,501), `CaptureSheets.swift` (1,386), `HomeView.swift` (1,443), `HistoryView.swift` (1,484), or `Models.swift` (1,146).
2. **Task 2 (Simulator & Xcode 27 Verification):** Trigger one manual Tier 4 Simulator run (`ios-ci.yml` `workflow_dispatch`) to confirm XcodeGen-generated `LittleRhythmApp` scheme runs the fixed `'Pregledi'` XCUITest + 11 screenshots end-to-end on `macos-26`, and one manual `.github/workflows/xcode27-readiness.yml` check ahead of April 2027.
3. **Task 3 (Product Owner — Hardware & Billing):** Confirm `$0.00` overage GitHub Billing cap and run physical iPhone 3 a.m. validation per `ios/QA_DEVICE_RUNBOOK.md`.

## Do-Not-Touch / Warnings for Next Agent

- **Do NOT** read, index, or modify `legacy-web/`.
- **Do NOT** re-commit `ios/LittleRhythm.xcodeproj/` — always edit `ios/project.yml` (`ADR-019`).
- **Do NOT** weaken `FileProtectionType.complete` or `PRAGMA synchronous = FULL` on the primary App Support SQLite database (`ADR-004`, `ADR-017`).
- **Do NOT** add `RhythmStorage` or `SQLite3` back into `LittleRhythmWidgets` (`ADR-018`).
- **Always** match the Product Owner's language (English or Serbian `sr-Latn`, Ekavica), keep explanations clear and jargon-light, and end every stop/checkpoint with interactive questions including a `(Recommended)` option.
