# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md) · [Build #1 Release Runbook](../ios/QA_DEVICE_RUNBOOK.md)

- **2026-12-07 · Claude Code (local Mac) · One-Tap Bedside Home decided: `FD #30` + `ADR-042` + spec + beta.2 plan (docs only, branch `feat/brainstorm-i-have-liked-loved`, `0` Swift, `0` DDL):**
  - **Goal set by the Product Owner:** a clean Home, seamless one-tap logging for a parent at 3 a.m., and premium motion in the moment of logging. Everything else is secondary.
  - **How it was decided:** two interactive rounds (D1–D13) against a browser mockup of Day 14:20 and Night 03:12. The Product Owner picked the recommended option every time.
  - **The decision:**
    - One tap when there is nothing to choose: sleep start/end, the formula bottle, `Završi podoj`.
    - Otherwise the choices open in a matte tray above 76 pt pads, and no sheet opens on tap.
    - The pill reads what was saved, with `Izmeni · Poništi`, and holding a pad opens the full sheet.
    - By day, Home is bedside first; at night, only the hero and pads, plus `Prikaži sve`.
    - Today's motion timings are kept.
  - **Files:**
    - [spec](design/2026-12-07-one-tap-bedside-home-spec.md), with the mockup and two screenshots in `design/assets/2026-12-07/`;
    - [beta.2 plan with four kickoff prompts](plans/2026-12-07-one-tap-bedside-home-sessions.md);
    - `FD #30` row, `ADR-042` (Accepted; amends `ADR-034` §6.1 for the 64 → 76 pt pads and `ADR-026` / `CRAFT-007` for the hold), plus PROJECT_STATE, TASK_BOARD, GLAVNI_KOMPAS and a CHANGELOG `[Unreleased]` line.
  - **Verification:** `./scripts/check.sh` on this branch (see the PR body for the exact result). No app code changed, so there are no Xcode or device checks.

## Next

1. **TestFlight Build #1 (`v1.0.0-beta.1`), unchanged:** once Apple approval and the 7 GitHub Secrets are in place ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1), tag `v1.0.0-beta.1` on clean `main` and run `testflight-upload.yml`, then the founder iPhone nights. This docs PR does not change Build #1.
2. **One-tap bedside Home PR 1 (Account B, Core rules):** use the first prompt in [`plans/2026-12-07-one-tap-bedside-home-sessions.md`](plans/2026-12-07-one-tap-bedside-home-sessions.md), and start it only after Build #1 is installed on the founder's iPhone. Record any Home-logging notes from the founder's first nights here first; they are the tuning input.
3. **Optional, never alongside a one-tap session:** open PRs `#162` (living hedgehog M1 Core) and `#157` (governance), and twelve-UX polish PR 2/3 ([plan](plans/2026-12-06-twelve-ux-details-polish-plan.md)).

## Do Not Touch

- Never read, index, or edit `legacy-web/`, signing keys, or `main` directly.
- Keep `SQLite v3` zero-DDL intact, preserve `0 ms` modal save dismissal + single haptic per action (`ADR-025`, `ADR-037`), keep `WidgetProjection.json` strictly name-free / note-free / `Dnevna nega`-free, and keep `Zajedno` partner alerts `.passive` and off by default.
- No `FD #30` code PR merges to `main` before Build #1 is on the founder's iPhone (D7). This docs PR is the only exception, and it does not change the app.
