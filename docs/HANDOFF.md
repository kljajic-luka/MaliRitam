# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md)

- **2026-12-06 · Claude Code (local Mac, Account C) · Living mascot program, stage 1 (docs only):**
  - **`FD #29`:** the Product Owner chose "Painted Puppet in the Burrow". Gouache Hedgehog 02 moves as a painted puppet by day and lives in a small nest at night (knitted blanket on moss, a warming lamp, a moon window). The vector "Velvet" option is dropped. The program has six stages, with Product Owner approval between stages; the one-goal-per-chat rule is lifted for this program only.
  - **`ADR-041` (Proposed):** the `rive-ios` audit gates and the exact "Zero Rive" lines it would amend on acceptance. **"Zero Rive" stays the repo rule** until the Product Owner accepts it after the stage 3 audit. The lines live in `ADR-024` (h), `ADR-026` decision 3, the `ADR-027` WOW spec, `ADR-034` decision 3, mascot README §6 and the `FD #28` spec §10. The sandbox handoff said `ADR-027`, but its Rive line is in the WOW spec; the ADR line itself is in `ADR-026`. `ADR-003` (no third-party Swift packages) is also listed.
  - **Hardware rule fixed:** the Product Owner works on a Mac again. Local Mac sessions run Xcode, Simulator and Instruments checks themselves; cloud and Linux sessions label them `BLOCKED (needs Mac/device)`. Nobody asks the Product Owner to type commands, and TestFlight stays on cloud CI. Live rules only (`AGENTS.md`, `FOUNDER_DECISIONS.md` hardware section, coordination rule 8, skill overrides, `PROJECT_STATE`, `TASK_BOARD`, `GLAVNI_KOMPAS`). Dated design, audit and research docs stay as history.
  - **Sandbox (outside the repo):** `~/rive-sandbox/mali-ritam-mascot/` holds the live Rive CLI mockup (`stage/`), `DIRECTION.md`, `NOTES.md` and the program `HANDOFF.md`. It is procedural Luau, not a rig.
- **Zero Swift changed.** `FD #28` work and Build #1 scope were not touched.
- **Other lanes, as seen on `main`:** Zajedno (`FD #27`) PR 0 (`#151`), PR D (`#153`), PR A (`#154`) and PR B (`#152`) are merged; PR C (widget freshness, quiet alerts and the final docs sync) is not on `main` yet. `FD #28` PR M4 (`#156`, art intake) is merged.

## Next

Stage 2, the character bible (sandbox, interactive): mock the six-mood expression sheet and the pose sheet live in the Rive stage, run proportion and timing rounds with the Product Owner, and write `CHARACTER_BIBLE.md` plus an updated `DIRECTION.md` in the sandbox. Ask a question round first. Still open from earlier sessions: `docs/pilot/READINESS.md` row 7 and `TECH_DEBT.md` (Icon Composer icon) still say they wait for a Mac. They can now run locally, but nobody has run them yet.
