# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Build #1 redesign plan](plans/2026-11-29-build1-premium-redesign-sessions.md) · [Five-of-Five Roadmap](plans/2026-11-29-five-of-five-roadmap.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-01 · Account A · `main` `fbe9c79` (**Session R6 open as PR #110**; waiting for Codemagic `ios-pr-check` + fresh-context sub-agent review)
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Session R6 (`#110`, open) — Hedgehog engine (`ADR-034`, Spec §7).**
   - Core (`RhythmDomain`): `MascotDirector` (moods, Spec §7 policy table, pause rules, witness/curl/morning-wave eligibility), `MascotRigSchedule` (blink, ears, tap, witness; injected `SplitMix64`), `MascotClip` / `MascotClipPlayhead` (R4b clip contract: 12 fps, 160 ms end crossfades with `*_match_to_still` easing, night rules). Tests: `MascotDirectorTests`.
   - App: `MascotBellyBreath.metal` (stitchable `.distortionEffect`, feet planted), `MascotRigView` (base → ears on manifest pivots → one eye patch, tilt + blush), `MascotClipPlayer`, `MascotView` rewritten on the Build #1 rig/sleep/pose stills (same call-site API), Home wiring (tap, witness after feed/diaper, wake after sleep stop, curl on sleep start, once-per-morning wave).
   - Deviations recorded in `#110`: about 600 net Swift + about 200 test lines (over the 450 soft budget; not split, because half an engine is not reviewable); V4 at night is a 160 ms fade (README) instead of "instant".
2. **Session R4b (`#107`, `18b6645`) merged**; CI budget split `ADR-035` (`#108`) and `#109` merged by the founder.

## Open follow-ups (not blocking)

- **R10 device pass (mascot):** Instruments rig RAM ≤ 12 MB and no hitches; belly warp region and blush cheek placement (measured by eye from the art); curl/wake crossfade size match; Low Power pause.
- **Mascot budget is nearly full** (~9.8 MB / 10 MB): the legacy `mascot_<state>_<day|night>` stills are now only used by the Ritam export sticker (`mascot_resting_*`); removing the rest would free budget (a later cleanup).
- **S5 (REQUIRED before TestFlight Build #1 / App Store submission — Guideline 5.1.1 parity):** Update the 3 remaining in-app UI strings that still state iCloud/desktop backup exclusion (`L10n.swift` `onboardingBulletLocalBody`, `L10n+SheetsAndSettings.swift` `settingsCsvWarning` and `backupTransferReminder`, plus `Localizable.xcstrings`) alongside S5's calm welcome line and daytime export reminder.
- **R7 must consume:** `keepsakeBloom`.
- **R9 proofreader sweep:** include the 4 flagged R3 Lock Screen strings (`liveActivity.sleep.{started,calmFinalHeadline,calmFinalFootnote,stop}`) and Serbian feed noun consistency (`"podoj"` vs `"Hranjenja"` for bottle-fed families).
- **R10 visual & tactile spot-check:** Dynamic Island Expanded `.leading` `"Spavanje"` at `.xxLarge` + Bold Text on 393 pt iPhone, Lock Screen `.live` English `"Sleeping since 21:15"` at `.xLarge` on 375 pt width, R2 scrubber detent feel, Day paper grain, iOS 26 Liquid Glass floating chrome + Reduce Transparency fallback, and AX1/AX2/AX5 visual inspection.
- **CI polish (Account C / S7):** extend `scripts/ci/cm_pr_failure_comment.sh` to look up the open PR by `CM_BRANCH` when `CM_PULL_REQUEST_NUMBER` is empty and post a 1-line success comment.

## Verification

- **PASS (Linux `./scripts/check.sh --base origin/main`):** `lint-copy.py`, `check-docs-drift.py`, hooks, `check-site.py`, swift-format, SwiftLint, `swift test` (full Linux Core suite incl. `MascotDirectorTests`). WARN: loc-budget. `BLOCKED (needs Mac/device)`: RhythmBackup + xcodebuild locally.
- **PENDING:** Codemagic `ios-pr-check` on `#110` (first compile of the SwiftUI + Metal code), then the fresh-context sub-agent review (spec §9).

## Next Single Mission

- **Now:** finish `#110`: green Codemagic → sub-agent review (≥ 4 on every applicable §9 row) → fix → merge (Swift PR: Codemagic green, zero bypass).
- **Then (Account A — Build #1 Premium Redesign R7):**
  `Account A — Run Session R7 (Ritam Concept C) per docs/plans/2026-11-29-build1-premium-redesign-sessions.md.`
- **After R7:** `R8` → `R9` → `S5` → `S6` → `S7` → `R10` → `S8`.

## Do not touch

`legacy-web/**`, signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
