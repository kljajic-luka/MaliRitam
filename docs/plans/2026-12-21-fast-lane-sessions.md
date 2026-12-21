# Fast Lane: Five Sessions to an Autonomous PR Flow

> **Status:** Proposed by the Product Owner's answers on `2026-12-21`. Not yet an ADR. Session 01 records `FD #33` and the next free ADR once PR `#175` (which holds `FD #32` and the decision logs) is merged.
> **Goal:** every PR is written, verified and merged by AI agents. The Product Owner's stated end state is full autonomy. The human stays only where code cannot yet prove safety.
> **How to use:** paste one kickoff prompt into a new chat. Sessions 01, 02, 03 run in order. 04 and 05 may run in parallel after 03.
> **Sidebar:** section `7 · Fast lane · <done>/5`, sessions `Fast lane <NN> · <outcome>`.

## 1. Why (snapshot of `2026-12-21`, do not copy these numbers elsewhere)

| Finding | Evidence |
|---|---|
| CI time is not the bottleneck | Tier 1 about 20 s, Tier 2 about 2 min per push |
| No automatic macOS check exists | Codemagic billing off since `2026-12-03`. Ruleset `27902161` requires only Tier 1 and Tier 2. Tier 3 reports "skipped" on PRs, which passes |
| Docs and reality differ | `PROJECT_STATE.md` says `ios-pr-check` is required. It is not in the ruleset. Admin role bypasses always |
| Every PR waits for a human | Auto-merge off. The long waits are human waits (hours to days), not CI |
| Status docs act as a global lock | Most PRs edit `HANDOFF`, `TASK_BOARD`, `PROJECT_STATE`. That forces one session at a time |
| PRs are large | Many pass 1,000 changed lines. The 450-line Swift budget only warns |
| The learning loop is thin | `LESSONS.md` holds one lesson. Rules still describe Google accounts A, B, C |

Throughput then: about 2 merged PRs a day.

## 2. Decisions (Product Owner, `2026-12-21`)

| # | Decision | Amends |
|---|---|---|
| D1 | The required macOS check runs on a GitHub Actions runner on the Product Owner's Mac. `$0`. | `FD #20`, `ADR-035` (Codemagic as the gate) |
| D2 | Full merge autonomy is the goal. Luka Hub will later run the self-improvement loop for every project. It is not finished, so nothing here may depend on it. | AGENTS "never merge without Product Owner approval", `FD #20` merge note |
| D3 | Per-PR hand edits of status docs stop. Up to 3 agents work in parallel lanes. | AGENTS "1 session at a time", account lanes A, B, C |
| D4 | pstack is a source of ideas, not a dependency. Borrowed: evidence before "done", an app-specific verification skill, fresh verifiers plus green CI on the exact head as the merge permit, lessons fixed in code before prose. | none |

**Open point inside D2 (recommendation, needs a yes in session 02):** tier T3 below keeps the Product Owner's approval for now. A lost baby log on a parent's phone cannot be rolled back, and an App Store build cannot be recalled. T3 becomes autonomous by flipping one switch in the policy file once the numbers in section 5 support it.

## 3. Risk tiers (the merge permit, decided by code)

The highest tier among the changed files wins. An unknown path is T3.

| Tier | Paths | Merge permit |
|---|---|---|
| T0 | `docs/**`, `*.md`, `site/**`, `design/**` | Required checks green. Auto-merge. |
| T1 | Tests, SwiftUI views and design, copy (`L10n*`, `.xcstrings`) | T0 plus Mac gate green. UI proof attached when views change (from session 04). Auto-merge. |
| T2 | `RhythmDomain`, `RhythmContent`, `RhythmSharedBridge`, app state, widgets, intents, Live Activities | T1 plus a fresh-context reviewer verdict that names the full head SHA. Auto-merge. |
| T3 | `RhythmStorage`, `RhythmBackup`, migrations, CloudKit sync, `PrivacyInfo.xcprivacy`, `Info.plist`, `ios/Config/`, `ios/project.yml`, `.github/**`, `scripts/ci/**`, `scripts/hooks/**`, `scripts/check.sh`, `AGENTS.md`, `.agents/rules/**`, the tier policy itself | T2 plus the Data-safety checklist where it applies, plus the Product Owner's yes. |

## 4. Sessions

| NN | Outcome | Done when | Stop here if |
|---|---|---|---|
| 01 | Mac gate | A Swift PR cannot merge without a macOS build and full core tests on the Mac runner | A run takes over 8 min, or the Xcode pin cannot be held |
| 02 | Tiers and auto-merge | T0 to T2 PRs merge with no human touch. The size budget fails instead of warns | A storage change is ever labeled below T3 |
| 03 | Docs lock removed | Two open PRs never conflict on a status doc. AGENTS allows 3 lanes | The drift check can no longer prove docs are honest |
| 04 | UI proof | A view PR carries Simulator screenshots made by the agent | Simulator runs flake more than 1 in 20 |
| 05 | Loop and learn | One command prints lead time, PRs per day and reverts. Repeated mistakes become lint or CI | n/a |

## 5. Numbers that decide the next step

Read by `scripts/ci/flow_metrics.py` (session 05) from GitHub, never typed by hand. The script is the interface Luka Hub can call later.

- Lead time from first push to merge, median and p90, per tier.
- Merged PRs per day and share merged with no human touch.
- Reverts and fix-forward PRs within 48 h of a merge, per tier.
- Top three causes of red CI.

T3 autonomy is proposed once T2 shows zero reverts over 50 merges and every T3 PR in that window passed its Data-safety checklist first time.

---

## Session 01 · Mac gate

```text
Session title: Fast lane 01 · Mac gate
Section: 7 · Fast lane · 0/5

Single goal: make a macOS build and full core test run a required check on every Swift PR, using a GitHub Actions self-hosted runner on this Mac. Repo kljajic-luka/MaliRitam. Personal GitHub account only. $0 spend.

READ FIRST: AGENTS.md, docs/plans/2026-12-21-fast-lane-sessions.md (sections 1 to 4), ios/DECISIONS.md ADR-035 and ADR-038, .github/workflows/ios-ci.yml, codemagic.yaml.

BEFORE ANY EDIT:
1. Confirm on GitHub's own Actions billing page that self-hosted runner minutes on a private repo are free today. If they are billed, stop and report.
2. This Mac has Xcode 27.3. CI pins 27.2. Either install 27.2 beside it or move the pin in all three places per ADR-038. Ask with a card, recommended option first.
3. If PR #175 is merged, add FD #33 and the next free ADR recording D1 to D4 from the plan. If it is not merged, do not touch the decision logs.

BUILD:
- Register one runner for this repo with labels self-hosted, macOS, maliritam. It starts at login and keeps the Mac awake only while a job runs.
- New job "Mac gate" in ios-ci.yml: runs when ios_changed is true, on the runner. Steps are the current Tier 3 steps (generate project, Debug build, full swift test, SwiftLint on the diff, audit_copy_and_release.sh). It never runs for a PR from a fork.
- When ios_changed is false the job reports success in seconds so the required check never hangs.
- Remove the Codemagic PR trigger. Keep ios-screenshots and the probe as manual workflows.
- Fix PROJECT_STATE.md so it describes the real gate.

NEEDS THE PRODUCT OWNER'S YES IN CHAT (show before and after): adding "Mac gate" to ruleset 27902161 required checks.

VERIFY: one docs-only PR passes in under 1 min. One Swift PR shows a real build and test run. Break a core test on a scratch branch and show the check goes red. Record run times.

STOP HERE IF: a run takes over 8 min, or the pin cannot be held.
This PR is tier T3 (it changes the gate). The Product Owner approves the merge.
```

## Session 02 · Tiers and auto-merge

```text
Session title: Fast lane 02 · Tiers and auto-merge
Section: 7 · Fast lane · 1/5

Single goal: the merge permit is decided by code. T0 to T2 PRs merge with no human touch.

READ FIRST: AGENTS.md, docs/plans/2026-12-21-fast-lane-sessions.md (sections 2, 3, 5), .agents/skills/independent-review/SKILL.md, scripts/check.sh.

BUILD:
- scripts/ci/risk_tier.py: reads the changed paths against a policy file (.github/risk-tiers.yml), prints the tier, fails closed to T3 on an unknown path. Tests cover every row of plan section 3 plus mixed diffs.
- Required check "Risk tier" in Tier 1: sets a label tier:T0 to tier:T3 and fails when the permit for that tier is missing. T2 needs a PR comment with a reviewer verdict that names the full head SHA. T3 needs the label po-approved.
- The Swift size budget in check.sh fails above 450 net lines unless the PR has the label size-exception.
- A cheap run on every push to main on the Mac runner. If main goes red it opens a revert PR for the last merge and names the cause.
- Agents enable auto-merge with gh pr merge --auto --squash after opening a PR.

NEEDS THE PRODUCT OWNER'S YES IN CHAT (show before and after):
- Repo setting: allow auto-merge.
- Ruleset 27902161: add "Risk tier" as required, turn off "branch must be up to date" (the main run plus revert PR replaces it, since merge queues are not offered to personal private repos), remove the always-on admin bypass.
- Whether T3 keeps his approval for now (plan section 2, recommended yes).

VERIFY: one PR per tier on scratch branches. Show T0 merging alone, T2 blocked without a verdict and merging with one, a storage diff labeled T3, a stale verdict (older SHA) rejected.

STOP HERE IF: any storage, backup or privacy path is labeled below T3.
This PR is tier T3. The Product Owner approves the merge.
```

## Session 03 · Docs lock removed

```text
Session title: Fast lane 03 · Docs lock removed
Section: 7 · Fast lane · 2/5

Single goal: no PR hand-edits a shared status doc, so 3 agents can work at once.

READ FIRST: AGENTS.md, .agents/rules/multi-account-coordination.md, .agents/rules/post-implementation-gate.md, scripts/check-docs-drift.py, scripts/hooks/stop-handoff.py, docs/plans/2026-12-21-fast-lane-sessions.md.

BUILD:
- Handoff lives in the PR body (a "Handoff" section in the PR template). docs/HANDOFF.md becomes a short pointer to the open PR list and the active plan.
- docs/TASK_BOARD.md is removed. GitHub's PR list with labels lane:ui, lane:core, lane:ops is the board.
- Changelog: one small file per PR in ios/changelog.d/. release.sh --cut-changelog folds them into ios/CHANGELOG.md. No PR edits CHANGELOG.md directly.
- docs/PROJECT_STATE.md changes only when a milestone moves.
- New check "Lane overlap": fails a PR when another open PR changes the same Swift file.
- AGENTS.md and .agents/rules: drop the one-session rule and accounts A, B, C. Add: up to 3 lanes, one worktree per lane, commit trailer Lane: ui, core or ops. AGENTS.md stays within its line cap.
- Update check-docs-drift.py, the stop hook and their tests to match.

VERIFY: open two scratch PRs at once that both add a changelog entry and show no conflict. Show "Lane overlap" going red on a shared Swift file. check.sh green.

STOP HERE IF: the drift check can no longer prove the docs match the repo.
This PR is tier T3 (rules and hooks). The Product Owner approves the merge.
```

## Session 04 · UI proof

```text
Session title: Fast lane 04 · UI proof
Section: 7 · Fast lane · 3/5

Single goal: an agent can prove a view change on the Simulator and attach the proof to its PR.

READ FIRST: AGENTS.md, .agents/skills/verify-caregiver-journeys/SKILL.md, .agents/skills/premium-ui/SKILL.md, codemagic.yaml (ios-screenshots), docs/plans/2026-12-21-fast-lane-sessions.md.

BUILD:
- Skill .agents/skills/verify-app with six parts: Launch (build and boot a named Simulator with synthetic fixtures), Doctor (what to check when it will not start), Drive (tap by accessibility label), Evidence (screenshots in Day and Night, 375 pt, AX5), Cleanup (only its own Simulator and files), and a feature map from each Home, Ritam, Nauka and Zapisi surface to the UI test that covers it.
- Job "UI proof" on the Mac runner: runs only when view or design files change, runs the mapped UI tests, uploads the screenshots as an artifact and posts one PR comment linking them.
- The tier check requires that comment for T1 and T2 PRs that change views.
- Each reviewer or subagent gets its own Simulator and scratch folder.

VERIFY: change one label on a scratch branch and show the screenshot comment. Run the suite 20 times and report the flake count.

STOP HERE IF: more than 1 run in 20 fails without a code cause. Fix the flake first.
```

## Session 05 · Loop and learn

```text
Session title: Fast lane 05 · Loop and learn
Section: 7 · Fast lane · 4/5

Single goal: PRs land without babysitting and the repo gets better after every mistake. Nothing depends on Luka Hub. Outputs are plain files and one script it can call later.

READ FIRST: AGENTS.md, docs/LESSONS.md, docs/plans/2026-12-21-fast-lane-sessions.md (section 5).

BUILD:
- Skill .agents/skills/land-pr: rebase on main, read the failing check, fix the cause, answer review threads, re-request the verdict when the head changes, stop after 3 failed attempts and report.
- Skill .agents/skills/correct: when a mistake repeats, fix it at the highest layer that works. Order: types, then lint or CI, then a test, then docs last. Each lesson in LESSONS.md names the check that now enforces it.
- scripts/ci/flow_metrics.py: prints the section 5 numbers from gh as a table and as JSON. No hand-typed numbers.
- Cut agent-facing prose: every rule in AGENTS.md and .agents/rules that a check already enforces is replaced by a pointer to that check.

VERIFY: run land-pr on a scratch PR with a planted lint failure. Run flow_metrics.py and paste the table. Show one old lesson moved from prose into a failing check.
```
