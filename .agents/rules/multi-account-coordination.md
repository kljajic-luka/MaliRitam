---
trigger: always_on
description: "Mandatory 3-account (A/B/C) coordination, pre-edit path/PR claim checks, append-only changelog discipline, and commit body attribution."
---

# Multi-Account Coordination Rule (Accounts A, B, and C)

1. **Mandatory Pre-Edit Sync & Claim Check:**
   - Before editing **any** file, every account must:
     1. Read `docs/TASK_BOARD.md` and `docs/HANDOFF.md`.
     2. Run `git fetch` and `gh pr list --state open`.
     3. Verify that no open PR or lock row in `docs/TASK_BOARD.md` claims any file or directory you plan to touch.
   - **Stop immediately** if your target path is claimed or locked by another open PR or account — do not edit around a lock or open a competing PR on the same path.

2. **Stay in Your Lane:**
   - **Account A:** SwiftUI UI, design system, accessibility, Widgets/Live Activities, XCUITests.
   - **Account B:** `LittleRhythmCore` domain, `SQLiteEventStore`, `RhythmBackup`, state/tests.
   - **Account C:** Governance, CI/CD, hooks, living documentation, independent PR review.
   - Never push directly to `main` and never force-push `main`. Never merge a PR without explicit Product Owner approval in chat.

3. **Append-Only `ios/CHANGELOG.md` `[Unreleased]` Discipline:**
   - When adding entries to `ios/CHANGELOG.md` under `## [Unreleased]`, use **append-only** edits: append new bullets to the **bottom** of the relevant subsection (`### Added`, `### Fixed`, or `### Changed`).
   - Never edit, reorder, or delete bullets written by another account or open PR.
   - If open PRs already modify `ios/CHANGELOG.md` and your PR is pure internal coordination/docs with no user-visible or release-readiness change, leave `ios/CHANGELOG.md` untouched so open PRs stay conflict-free.

4. **Mandatory Commit Body Attribution:**
   - Every commit body across all branches and accounts **must** include `Account: A`, `Account: B`, or `Account: C` on its own line matching the active account lane.

5. **Session PII Protection:**
   - Never paste parent emails, screenshots showing baby names or private `Nega i terapija` notes, or decrypted backups into any agent session (also enforced by `.agents/rules/pii-session-hygiene.md`).

6. **Zero Manual Chores Rule:**
   - Once the Product Owner approves a step or independently reviewed PR in chat, agents execute all GitHub/CLI/merge/rebase/doc steps themselves (including `gh pr merge --auto --squash`, never `--admin`, and GraphQL `resolveReviewThread` after fixes). The `Risk tier` check decides which PRs need a reviewer verdict or the Product Owner's yes (`AGENTS.md`, Merge Permit).
   - Only ask the Product Owner to act manually for: physical iPhone testing, Apple ID/payment/legal identity (from iPad Safari), human clinical/language sign-offs, or a hard HTTP 403 token block.

7. **1 Goal = Hard Stop + Kickoff Rule (No Endless Sessions):**
   - Default to **1 active chat at a time** so `docs/HANDOFF.md`, `docs/PROJECT_STATE.md`, and `docs/TASK_BOARD.md` never collide across parallel tabs.
   - Each chat executes **one** atomic PR. Once verified and merged, print a **`✅ MISSION COMPLETE — CLOSE THIS CHAT`** box + **1 short copy-paste Kickoff Prompt** naming the target Account (`A`, `B`, or `C`) and single mission for a fresh chat, and make Option 1 of `ask_question` **`(Recommended) Done — closing this chat now`** so chats never bloat on context.

8. **Mac-Aware Hardware & Zero-Repeat-Questions Rule:**
   - The Product Owner works on a **Mac again (since `2026-12-06`)**, plus an iPad and an iPhone. Local Mac sessions run Xcode, Simulator and Instruments checks themselves; cloud and Linux sessions label them `BLOCKED (needs Mac/device)`. Never ask the Product Owner to type terminal commands, and never re-ask already-decided rows in `docs/FOUNDER_DECISIONS.md`.
