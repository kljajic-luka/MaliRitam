# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Build #1 redesign plan](plans/2026-11-29-build1-premium-redesign-sessions.md) · [Five-of-Five Roadmap](plans/2026-11-29-five-of-five-roadmap.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-11-30 · Account A · `main` `7547e5b` (**Session R4b open as PR #107**, founder visual review pending)
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Session R4b (`#107`, open) — Build #1 mascot clip intake (`ADR-034`, Spec §7).** Scope set by the founder: only the approved, post-processed Grok `V3_curl` and `V4_wake` from `art/build1-raw`.
   - `scripts/mascot/process_build1_art.py` 1.1.0 adds `process_clips`: 2-unit `#FF00FF` hard background + batch-1 key, one camera fit to R1, 12 fps on twos, night grade (V3 day + night, V4 day only), HEIC with alpha (4:4:4) at 360 px `@3x` (120 pt canvas) in `Mascot/Build1/Clips/`, fringe re-checked on the decoded HEIC.
   - Contract and R6 crossfade note (curled ends are a ~1.2× smaller ball than S1; ease with `*_match_to_still`): [`design/mascot/build1/README.md`](../design/mascot/build1/README.md) → *Clip contract*. Mascot budget ~9.1 MB / 10 MB.
   - V1, V2, V5, V6 skipped: R6 animates wave, witness, reader and shelter in SwiftUI from the rig stills.
2. **Session R5 (`#105`, `feaab36`) merged** (Home recomposition; details in `#105` and `docs/TASK_BOARD.md`).

## Open follow-ups (not blocking)

- **Mascot art still open:** regenerated R4 happy eyes (old R4 stays rejected), P1 (ruled pages), P2, R8. About 1.3 MB of mascot budget is left for them.

- **S5 (REQUIRED before TestFlight Build #1 / App Store submission — Guideline 5.1.1 parity):** Update the 3 remaining in-app UI strings that still state iCloud/desktop backup exclusion (`L10n.swift` `onboardingBulletLocalBody`, `L10n+SheetsAndSettings.swift` `settingsCsvWarning` and `backupTransferReminder`, plus `Localizable.xcstrings`) alongside S5's calm welcome line and daytime export reminder.
- **R6–R7 must consume:** `keepsakeBloom` (R5 already wired `tabPillAnimation` and `hedgehogPurr`).
- **R9 proofreader sweep:** include the 4 flagged R3 Lock Screen strings (`liveActivity.sleep.{started,calmFinalHeadline,calmFinalFootnote,stop}`) and Serbian feed noun consistency (`"podoj"` vs `"Hranjenja"` for bottle-fed families).
- **R10 visual & tactile spot-check:** Dynamic Island Expanded `.leading` `"Spavanje"` at `.xxLarge` + Bold Text on 393 pt iPhone, Lock Screen `.live` English `"Sleeping since 21:15"` at `.xLarge` on 375 pt width, R2 scrubber detent feel, Day paper grain, iOS 26 Liquid Glass floating chrome + Reduce Transparency fallback, and AX1/AX2/AX5 visual inspection.
- **CI polish (Account C / S7):**
  - Extend `scripts/ci/cm_pr_failure_comment.sh` to look up the open PR by `CM_BRANCH` when `CM_PULL_REQUEST_NUMBER` is empty and post a 1-line success comment so agents can observe Codemagic completion without asking the Product Owner.
  - GitHub Actions Tier 1–3 remain listed in `Protect main` while billing is at `$0` (causing `mergeStateStatus: BLOCKED` even after Codemagic `ios-pr-check` is green); Codemagic is the active Swift gate until ~1 Dec reset.

## Verification

- **PASS (Linux `./scripts/check.sh --base origin/main`):** `lint-copy.py`, `check-docs-drift.py`, hooks, `check-site.py`. `BLOCKED (needs Mac/device)`: swift-format, swiftlint, `swift test` (zero Swift changed).
- **PASS:** `process_build1_art.py` self-checks (key tolerance, fringe on decoded HEIC, budget); batch-1 outputs regenerate byte-identical.
- **PENDING (Codemagic `ios-pr-check` on `#107`):** asset-catalog compile of the HEIC imagesets.
- **`BLOCKED (needs founder)`:** visual approval of V3 and V4 on iPhone from the PR's contact sheet.

## Next Single Mission

- **Now:** founder reviews V3/V4 on `#107`; on approval + green Codemagic, merge `#107` (assets + docs, zero Swift).
- **Then (Account A — Build #1 Premium Redesign R6):**
  `Account A — Run Session R6 (Hedgehog engine) per docs/plans/2026-11-29-build1-premium-redesign-sessions.md, using the rig and Clip contract in design/mascot/build1/README.md (V3/V4 frames with end crossfades; V1/V2/V5/V6 moments animated in SwiftUI from the rig stills).`
- **After R6:** `R7` → `R8` → `R9` → `S5` → `S6` → `S7` → `R10` → `S8`.

## Do not touch

`legacy-web/**`, signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
