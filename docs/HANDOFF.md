# Where the Hand-off Lives

This file is a pointer. **Do not write session notes here** (`scripts/check-docs-drift.py` fails on them): every PR would edit the same lines, and only one session could work at a time.

| You want to know | Look here |
|---|---|
| What is in progress, and in which lane | `gh pr list --state open` (labels `lane:ui`, `lane:core`, `lane:ops`) |
| What a PR did, its evidence, and what comes next | The `## Handoff` section of that PR's body: `gh pr view <N>` |
| What was merged last | `gh pr list --state merged --limit 5` |
| Who holds a Swift file | `python3 scripts/ci/lane_overlap.py claims <paths>` |
| Where the project stands, and what blocks it | [Project state](PROJECT_STATE.md), [pilot readiness](pilot/READINESS.md) |
| What the next release will say | `python3 scripts/changelog.py preview` |
| How three lanes share the repo | [Lane rules](../.agents/rules/parallel-lanes.md) |

**Active plans:** [Fast lane](plans/2026-12-21-fast-lane-sessions.md) (autonomous PR flow) and [First Light decisions](design/2026-12-21-first-light-native-decisions.md) (Home redesign; FL-H5 is merged, beta.2 must be tagged on `4dfea1d2` or earlier).

Session notes written here before `2026-12-21` are in this file's git history.
