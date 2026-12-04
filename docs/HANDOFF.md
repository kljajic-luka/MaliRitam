# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md)

- **2026-12-04 · Account A · UX appeal PR-1:** FD #26 records the three Pro pillars, keeps the first sleep-record milestone post-pilot, and schedules the UX-appeal items before TestFlight Build #1. Pro scope is in [monetization §3](../ios/docs/07-MONETIZATION-AND-GROWTH-PLAN.md#3-mali-ritam-pro-scope).
- **Branch:** `claude/mali-ritam-ux-review-1g8qyz`. One PR at a time. Start each PR from the latest `main`.
- **CI budget:** `ios-ci.yml` runs Tier 1 on `ubuntu-slim` for PRs to `main` and release-tag pushes, and Tier 2 on `ubuntu-24.04-arm` for relevant changes. Tier 3 and TestFlight upload use `xcode-27` and require manual dispatch. PR-1 uses **0 macOS minutes**.
- **Linux verification:** Unified check, parallel LittleRhythmCore tests, copy lint, and docs drift passed. The Debian workspace uses Swift 6.3.2 and SQLite headers in user space.
- **Local Mac and physical-device checks:** BLOCKED (no Mac — iPad/iPhone only).

## Next

PR-2 fixes the off-screen Zapisi filter in the walkthrough, strengthens inactive tab labels, and warms English copy. The previous recording workflow and tour harness are on the earlier recording branch. Budget one walkthrough after PR-2 merges for the fixed tour and synthetic day-two Ritam in both themes. Budget the second after PR-5 merges for the site captures. Dispatch one Tier 3 run per Swift PR on its final head and obtain Product Owner approval before merging.
