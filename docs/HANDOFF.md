# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md) · [Build #1 Release Runbook](../ios/QA_DEVICE_RUNBOOK.md)

- **2026-12-07 · Account C (Antigravity, local Mac) · Fix macOS Bash 3.2 `scripts/check.sh` Empty-Array Bug & Align Build #1 (`1.0.0-beta.1`) Release Gate (PR `#163`, `ci/fix-check-sh-beta1-changelog`, `0` Swift, `0` DDL):**
  - Branched cleanly from updated `origin/main` (`8b3b4cf`, where `#161` Zajedno PR C is merged) and reproduced the macOS `/bin/bash` (`3.2.57`) `set -u` failure on clean `main`: `./scripts/check.sh: line 54: CHANGED_SWIFT[@]: unbound variable`.
  - **`scripts/check.sh`:** Guarded the `[6/7]` changed-Swift loop with `[[ "$MODE" == "changed" && ${#CHANGED_SWIFT[@]} -gt 0 ]]` and `${CHANGED_SWIFT[@]+"${CHANGED_SWIFT[@]}"}` so empty `CHANGED_SWIFT` no longer aborts `./scripts/check.sh` or `./scripts/release.sh` under macOS Bash 3.2.
  - **`scripts/ci/test-release-tools.py`:** Added `test_check_sh_empty_swift_bash32()` executing real `scripts/check.sh` (default, `--quiet`, `--base HEAD`) and `scripts/release.sh v1.0.0-beta.1` under `/bin/bash` in a clean temp repo with 0 changed Swift files.
  - **`ios/CHANGELOG.md`:** Consolidated all Dec 1–7 Build #1 items from `## [Unreleased]` (plus the macOS `check.sh`/`release.sh` fix, merging the duplicate `### Changed` subsections) into `## [1.0.0-beta.1] - 2026-12-07`, keeping an empty `## [Unreleased]` heading at the top so `check-docs-drift.py` and `./scripts/release.sh v1.0.0-beta.1` pass cleanly.
  - **Docs Sync (`docs/pilot/READINESS.md`, `docs/PROJECT_STATE.md`, `docs/TASK_BOARD.md`, `docs/HANDOFF.md`):** Updated Build #1 readiness evidence from stale `c976d8b` (`Xcode 26.6`) to `main` (`8b3b4cf`, `Xcode 27.2`), recorded `#161` (`Zajedno PR C`) as merged, and unlocked stale Lane 2 rows.
  - **Verification on `ci/fix-check-sh-beta1-changelog` (with baseline `8b3b4cf` also verified before edits):**
    - `./scripts/check.sh` & `./scripts/check.sh --quiet` & `./scripts/check.sh --base origin/main --quiet` — **PASS** (`lint-copy`, `check-docs-drift`, `test-hooks`, `test-release-tools` incl. `test_check_sh_empty_swift_bash32()`, `check-site`, `swift-format`, and full 5-module `LittleRhythmCore` `swift test` green; `swiftlint` not installed locally → `BLOCKED (needs Mac/device)` in `check.sh`; `ffmpeg` skipped).
    - `./scripts/gen-xcodeproj.sh` & `./ios/scripts/audit_copy_and_release.sh` — **PASS** on `8b3b4cf` (`Localizable.xcstrings`, Plists/PrivacyInfo, `LittleRhythmCoreCLIHarness`, Release Simulator build & `ZERO_LEAKS` isolation).
    - Physical iPhone TestFlight verification (3 a.m. haptics, Lock Screen Live Activity, `.mrbak` restore round-trip, two-iPhone `Zajedno` CloudKit sync) — **`BLOCKED (needs TestFlight on iPhone)`**.

## Next

1. **TestFlight Build #1 (`v1.0.0-beta.1`, Founder iPad Safari + `Account C`):** Once Apple Developer approval & the 7 GitHub Secrets are configured ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1), run `./scripts/release.sh v1.0.0-beta.1` on clean `main`, push `v1.0.0-beta.1`, and dispatch `.github/workflows/testflight-upload.yml` (`release_tag: v1.0.0-beta.1`) for Build #1.
2. **Optional Parallel / Follow-Up Tracks (Post-Build-#1 or if pulling into beta.2):** Review/merge open PRs (`#162` Living hedgehog M1 Core, `#157` governance mechanics) or `ux/polish-pr2-escapes-filters-layout` (and PR 3 from [`plans/2026-12-06-twelve-ux-details-polish-plan.md`](plans/2026-12-06-twelve-ux-details-polish-plan.md)).

## Do Not Touch

- Never read, index, or edit `legacy-web/`, signing keys, or `main` directly.
- Keep `SQLite v3` zero-DDL intact, preserve `0 ms` modal save dismissal + single haptic per action (`ADR-025`, `ADR-037`), keep `WidgetProjection.json` strictly name-free / note-free / `Dnevna nega`-free, and keep `Zajedno` partner alerts `.passive` and off by default.
