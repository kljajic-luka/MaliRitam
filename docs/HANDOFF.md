# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md)

- **2026-12-04 · Account A · UX appeal PR-2:** The Zapisi filter row reveals its selection on appear. The walkthrough scrolls to hidden filters and asserts each selection, including the return to Sve. Inactive tab labels are semibold. The English copy pass covers mom notes, errors, backup portability, and science-card titles.
- **CI and proofreader:** Linux gates run before the push. One manual GitHub Tier 3 run is planned on the committed final PR head. Record elapsed macOS time in the PR evidence and carry it into the next committed handoff. PR-1 ([#143](https://github.com/kljajic-luka/MaliRitam/pull/143)) used **0 macOS minutes**. Serbian copy is unchanged.
- **Local Mac and physical-device checks:** BLOCKED (no Mac — iPad/iPhone only).

## Next

After Tier 3 passes on the final head, obtain Product Owner approval before the Swift merge. After merge, dispatch the manual Simulator Recording workflow on `main` with `scope=ritam-tour` and `include_existing=false`. Present synthetic day-two Ritam Day and Night to the Product Owner for item 7. The fixture has three sleeps, four feeds, and two diapers. Restart `claude/mali-ritam-ux-review-1g8qyz` from the latest `main` for PR-3 (capture sheets and welcome).
