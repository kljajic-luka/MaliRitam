---
trigger: always_on
description: "Up to three parallel lanes (ui, core, ops): one worktree and one PR each, GitHub as the board, changelog fragments, and the Lane overlap check."
---

# Parallel Lanes Rule (`ui`, `core`, `ops`)

1. **Lanes:** up to **3 sessions** may work at once, at most one per lane. Each has its own git worktree, its own branch and one PR.
   - **`ui`:** SwiftUI views, design system, accessibility, Widgets and Live Activities, XCUITests.
   - **`core`:** `LittleRhythmCore` domain, `SQLiteEventStore`, `RhythmBackup`, app state and their tests.
   - **`ops`:** rules, CI/CD, hooks, docs and design notes, independent PR review.
   - A lane says where the work is. It is not a login, a model or a vendor.

2. **The board is GitHub, not a file.** Before the first edit run `git fetch`, `gh pr list --state open` and `python3 scripts/ci/lane_overlap.py claims <the Swift files you plan to change>`. If an open PR holds one of them, take other work or wait. Do not edit around it.

3. **One Swift file, one open PR.** The `Lane overlap` status is red on the newer PR until the older one is merged or closed. A revert PR from `Main watch` goes first; to fix forward instead, close it first. An abandoned PR keeps its files, so close it. If that PR had a merge conflict, GitHub tells nobody that it closed: the next scan (about every 30 minutes, or `gh workflow run lane-overlap.yml`) frees the files. The check compares Swift files only: put new copy into your own `L10n` file with `pick()` and never edit `Localizable.xcstrings` in a lane, because two PRs always conflict there.

4. **No PR edits a shared status doc:**
   - **Hand-off:** the `## Handoff` section of the PR body. `docs/HANDOFF.md` is only a pointer.
   - **Changelog:** one new file in `ios/changelog.d/` ([format](../../ios/changelog.d/README.md)). `ios/CHANGELOG.md` changes only in a release cut.
   - **`docs/PROJECT_STATE.md` and `ios/GLAVNI_KOMPAS.md`:** only when a milestone, a blocker or the toolchain changes.

5. **Mark the lane:** label the PR `lane:ui`, `lane:core` or `lane:ops`, and end every commit body with the trailer `Lane: ui`, `Lane: core` or `Lane: ops`, next to any `Co-Authored-By:` line.

6. **Never** push to `main`, force-push `main`, or merge around the `Risk tier` check (`AGENTS.md`, Merge Permit).

7. **Session PII Protection:** never paste parent emails, screenshots showing baby names or private `Dnevna nega` notes, or decrypted backups into any agent session (also `.agents/rules/pii-session-hygiene.md`).

8. **Zero Manual Chores Rule:** once the Product Owner approves a step or a reviewed PR in chat, agents run all GitHub, CLI, merge, rebase and doc steps themselves (including `gh pr merge --auto --squash`, never `--admin`, and GraphQL `resolveReviewThread` after fixes). Ask the Product Owner to act only for physical iPhone testing, Apple ID, payment or legal identity, human clinical or language sign-offs, or a hard HTTP 403 token block.

9. **1 Goal = Hard Stop + Kickoff Rule:** each chat does **one** atomic PR. Once it is verified and merged, print a **`✅ MISSION COMPLETE — CLOSE THIS CHAT`** box and **one** short copy-paste Kickoff Prompt that names the lane and the single goal, and make Option 1 of `ask_question` **`(Recommended) Done — closing this chat now`**.

10. **Mac-Aware Hardware & Zero-Repeat-Questions Rule:** the Product Owner has a **Mac again (since `2026-12-06`)**, an iPad and an iPhone. Local Mac sessions run Xcode, Simulator and Instruments checks themselves; cloud and Linux sessions label them `BLOCKED (needs Mac/device)`. Sessions that run at the same time on that Mac each use their own Simulator. Never ask the Product Owner to type terminal commands, and never re-ask decided rows in `docs/FOUNDER_DECISIONS.md`.
