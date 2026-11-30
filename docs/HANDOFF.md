# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Build #1 redesign plan](plans/2026-11-29-build1-premium-redesign-sessions.md) · [Five-of-Five Roadmap](plans/2026-11-29-five-of-five-roadmap.md)

- **Handoff:** 2026-11-30 · Claude Code · branch `claude/build1-redesign-r4-b7x52h` off `main` `23cd45f` (**Session R4, batch 1: art intake for stills + icons**)
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed (Session R4, batch 1)

1. **`scripts/mascot/process_build1_art.py`** (Pillow + numpy, runs on Linux). It covers the magenta key with unmix and despill, alignment that registers scale-matched stills instead of hard-failing, registered and colour-matched eye patches, cleanup of the post-cut ear fringe, one documented night grade, premultiplied export, widget, Live Activity and Tinted variants, the AppIcon, and self-checks (alignment, magenta fringe on `#FFF7EE` and `#101413`, ≤ 10 MB mascot budget).
2. **Outputs.** Several new locations, all compiled by Codemagic:
   - Rig layers in `Assets.xcassets/Mascot/Build1/`: `mascot_rig_{idle,base,ear_left,ear_right,eyes_half,eyes_closed,sleep}_{day,night}`.
   - A new widget-extension catalog, `ios/LittleRhythmWidgets/Assets.xcassets/Mascot/` (widget ≤ 240 px, Live Activity ≤ 120 px, Tinted templates). `project.yml` is unchanged.
   - `AppIcon.appiconset` now has Any, Dark and the new Tinted slot.
   - `design/mascot/build1/` holds `manifest.json`, `contact_sheet.png` and the README (decisions, rig contract for R6, re-run steps).
3. **Founder art decisions:**
   - **R4 (happy eyes) is rejected for the rig.** The head turns toward profile, so the eyes don't register. Regenerate it as an edit of R1 that changes only the eyes and cheeks.
   - S2 is not processed (it is a near-duplicate of S1).
   - P1, P2, R8 and V1–V6 are deferred to R4b. The videos still fail QC.

## Verification

- **PASS (Linux):** `python3 scripts/mascot/process_build1_art.py --src <raw> --check` prints `SELF-CHECK PASS`. R2/R3 eye registration was within 1 px, ring diff ≤ 0.02. Zero magenta-fringe edge pixels. The mascot total is within budget; sizes are in `manifest.json`.
- **PASS (Linux):** `./scripts/check.sh`. Swift and SwiftLint are `BLOCKED` here because there is no toolchain, and there are no Swift changes.
- **PENDING:** Codemagic `ios-pr-check` asset-catalog compile, once a PR exists.
- **PENDING (founder, iPhone):** approve or reject each item on `design/mascot/build1/contact_sheet.png`.
- **`BLOCKED (needs device)`:** the AppIcon at 29–60 pt and in Tinted mode on the Home Screen.

## Next Single Mission

- **Founder:** review the contact sheet and regenerate **R4** as an R1 edit (eyes and cheeks only). Videos: redo V1–V6 per the batch-2 notes in the art README, at 1080×1080, true magenta, exact durations, no audio.
- **Code:** `Codex — Run Session R2 of docs/plans/2026-11-29-build1-premium-redesign-sessions.md.` R6 can use the rig now. Happy eyes fall back as described in `design/mascot/build1/README.md`.

## Do not touch

`legacy-web/**`, SQLite schema/storage/backup code (zero DDL), signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`).
