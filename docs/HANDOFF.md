# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md) · [Build #1 Release Runbook](../ios/QA_DEVICE_RUNBOOK.md)

- **2026-12-11 · Claude Code (local Mac) · Flaky backup-flag test fixed at its source (branch `fix/flaky-backup-flag-test`, tests and docs only, `0` app code, `0` DDL):**
  - **Cause:** the test, not storage. Setting `isExcludedFromBackup = true` through Foundation also queues a second, later write, which could re-mark a file the app had just cleared.
  - **Fix:** `LegacyBackupFlagFixture` writes the mark directly; both tests that plant a mark use it. Breaking the folder or file clearing in storage on purpose still turns them red.
  - **Open:** the merge is the Product Owner's call (`FD #20`: the PR touches Swift). The CLI harness has the same pattern and was left alone (`TECH_DEBT`, P3). A separate, rarer temp-CSV flake is open (`TECH_DEBT`, P2).
  - **Verification:** see the PR body.

## Next

1. **TestFlight Build #1 (`v1.0.0-beta.1`), unchanged:** once Apple approval and the 7 GitHub Secrets are in place ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1), tag `v1.0.0-beta.1` on clean `main` and run `testflight-upload.yml`, then the founder iPhone nights. This docs PR does not change Build #1.
2. **One-tap bedside Home PR 1 (Account B, Core rules):** use the first prompt in [`plans/2026-12-07-one-tap-bedside-home-sessions.md`](plans/2026-12-07-one-tap-bedside-home-sessions.md), and start it only after Build #1 is installed on the founder's iPhone. Record any Home-logging notes from the founder's first nights here first; they are the tuning input.
3. **Optional, never alongside a one-tap session:** open PRs `#162` (living hedgehog M1 Core) and `#157` (governance), and twelve-UX polish PR 2/3 ([plan](plans/2026-12-06-twelve-ux-details-polish-plan.md)).

## Do Not Touch

- Never read, index, or edit `legacy-web/`, signing keys, or `main` directly.
- Keep `SQLite v3` zero-DDL intact, preserve `0 ms` modal save dismissal + single haptic per action (`ADR-025`, `ADR-037`), keep `WidgetProjection.json` strictly name-free / note-free / `Dnevna nega`-free, and keep `Zajedno` partner alerts `.passive` and off by default.
- No `FD #30` code PR merges to `main` before Build #1 is on the founder's iPhone (D7). This docs PR is the only exception, and it does not change the app.
