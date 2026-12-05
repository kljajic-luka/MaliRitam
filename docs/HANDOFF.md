# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md)

- **2026-12-05 · Claude Code · Logging-payoffs brainstorm → `FD #27` / `ADR-040` (docs only):** An interactive brainstorm with the Product Owner compared three logging payoffs (shared continuity, pattern discovery, keepsake) and decided D1–D25:
  - **Zajedno** (two-phone CloudKit `CKShare` sharing) ships **inside TestFlight Build #1**, free for two phones; Pro (`v1.1`) keeps extras. Both parents log; quiet "who logged" line; earliest timer start wins; hugs instead of app-generated praise; partner alerts opt-in and `.passive`; `Dnevna nega` never leaves the phone; stop sharing keeps a full copy on both phones.
  - **Weekly change card** ships in Build #1: automatic, Home, max 1×/week, 09:00–20:00, both phones, neutral, longest recorded sleep + evening feed cluster only, ±30 % logging guard + counts.
  - **`Sledeća` side badge** becomes the fact `Poslednja: Leva` before Build #1.
  - Spec: [`design/2026-12-05-zajedno-handoff-and-weekly-change-spec.md`](design/2026-12-05-zajedno-handoff-and-weekly-change-spec.md) (lanes §8, frozen Swift contract §8.1). Prompts: [`plans/2026-12-05-zajedno-build1-parallel-sessions.md`](plans/2026-12-05-zajedno-build1-parallel-sessions.md).
- **Grounding facts for Lane 1:** SQLite `v3` already has `outbox_ops` (events, drafts **and care entries** enqueue ops → allow-list required), `sync_metadata`, `revision`, `origin_device_id` (= `installDeviceId`), `updated_at_utc`, `deleted_at_utc`.
- **Zero Swift changed in this session.** Local Xcode, Simulator and physical iPhone checks: **BLOCKED (no Mac — iPad/iPhone only)**; two-iPhone sync proof: **BLOCKED (needs Apple Developer approval + TestFlight)**.

## Next

Open three sessions in parallel with the three prompts (Lane 1 Account B, Lane 2 Account A, Lane 3 Account C). Merge order: Lane 3 PR 0 → Lane 3 PR D → Lane 1 PR A → Lane 2 PR B → Lane 2 PR C; Lane 2 does the final docs sync. Meanwhile, once Apple approves the developer account, create the iCloud container and enable iCloud + Push on the app ID in iPad Safari (steps land in `ios/QA_DEVICE_RUNBOOK.md` §1 with PR A). Then TestFlight Build #1.
