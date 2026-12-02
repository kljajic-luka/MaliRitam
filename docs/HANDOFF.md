# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness gate](pilot/READINESS.md) · [Premium Audit v2](audits/2026-12-02-premium-audit-v2.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-02 · Account C · Premium Audit v2 on `claude/fervent-tesla-sf8gpn` (base `6d20aa0`), CI + docs only (`0` Swift / `0` DDL).
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **`ios-screenshots` records every journey (`codemagic.yaml`):** builds once, then runs 8 journeys with `test-without-building`, each with its own Simulator screen recording, result bundle and `logs/journeys.tsv` row (screenshot matrix, 4 motion tours, bedside flows, AX5 sr Day / en Night). Artifacts add `motion/*.mp4`, `strips/*.png`, `strips/strips.json`; the large `.xcresult` zip is dropped (per-journey test-results JSON stays). Still manual-only (`ADR-035`).
2. **`scripts/ci/frame_strips.py`:** per recording, a 12-frame overview and change-frame pages (10 fps scene changes), time-stamped with `drawtext` or Pillow. One decode pass per video: fast seeking on sparse Simulator H.264 returned stale frames in the first run. Contract + smoke test `test_screenshots_recording_contract()` in `scripts/ci/test-release-tools.py` (red on the old `codemagic.yaml`, green now).
3. **[Audit v2](audits/2026-12-02-premium-audit-v2.md):** spec §9 re-scored against "every row 5/5": mean 4.33 (R10 gate still met; rows 3, 4, 5, 10 at 5). New evidence reopens rows 1, 2, 9, 12; rows 7, 8, 11 need the iPhone / Mac. Ranked one-PR-each backlog (9 PRs), mirrored in `TECH_DEBT.md` P2 and on the [canvas board](https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#artboard-AuditV2Backlog) (before capture · B1 target · empty "after" slot per PR).
4. **Docs:** `ios/CHANGELOG.md` `[Unreleased]`, `ios/docs/05-…` CI section, `pilot/READINESS.md` Tier 4 row, `TECH_DEBT.md`, `PROJECT_STATE.md`, `TASK_BOARD.md`.

## Verification

- **PASS (Linux):** `./scripts/check.sh --base origin/main`, `python3 scripts/ci/test-release-tools.py`, `ruby -ryaml`, `bash -n` on the new step script, frame strips on synthetic and real recordings.
- **Codemagic `ios-screenshots` `6b0fca42`:** 8 recordings + strips produced; journeys 01, 03, 04, 05, 07, 08 pass; 02 (Nauka audit during tab fade) and 06 (stale Back tap) red, test-only (backlog PR #6). Strips from this run had the stale-frame bug, fixed and re-run as `6b0fd37b`.
- **Codemagic `ios-screenshots` `6b0fd37b` (on `6789a2a`):** strips correct and time-stamped on the Mac runner (Pillow labels); 01, 04, 05, 07, 08 pass; 02 and 06 red as above; 03 red this time on the known intermittent audit flag on the `Zapisi` tab label (green in `6b0fca42`). Night → Day switch after the 03:17 welcome reproduced.
- **BLOCKED (needs device):** haptics, mascot feel, Lock Screen / Tinted / StandBy (founder iPhone checklist). **BLOCKED (no Mac — iPad/iPhone only):** Instruments rig RAM.

## Open External & Device Gates (unchanged)

- Apple Developer approval → 7 GitHub Secrets → tag `v1.0.0-beta.1` → TestFlight upload; `maliritam.com` + `support@maliritam.com` check; founder iPhone script + R10 checklist; proofreader and pediatrician sign-offs. See [`pilot/READINESS.md`](pilot/READINESS.md).

## Next Single Mission

- **Founder decision first (one question):** backlog PR #1, "Night stays Night" (new installs default to automatic Night hours; Home stays Night v3 after a 3 a.m. welcome). Then:
  `Account A — Audit v2 backlog PR #1: Night stays Night (only after the founder's yes), with a fresh ios-screenshots run filling its After slot on the canvas.`
  If the founder says no to #1, start with PR #2 ("One word, one case").

## Do not touch

`legacy-web/**`, signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
