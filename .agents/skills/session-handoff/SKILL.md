---
name: session-handoff
description: Prepare a clean 60-second Git checkpoint and write the hand-off in the PR body (and docs/PROJECT_STATE.md if milestones shifted) before ending a session or passing the work to another one.
---

# Session Handoff Skill (`/session-handoff`)

Use this skill whenever ending a coding turn, getting close to a usage limit, or handing off to another session.

## Procedure

1. **Inspect Git State:**
   - Run `git status` and `git branch --show-current`.
   - Confirm you are on a feature branch (never `main`) and that zero unauthorized edits touched `legacy-web/` or secret files.
2. **Run Available Automated Verification:**
   - Run the unified verification gate (works on both Linux and macOS):
     ```bash
     ./scripts/check.sh
     ```
   - On macOS (when Xcode/Swift toolchain is present), also run `ios/scripts/audit_copy_and_release.sh` if UI/Core/Config changed.
   - Label any check that could not run in this environment as `BLOCKED (needs Mac/device)` — never report an unrun check as passed.
3. **Sync Documentation:**
   - If user-visible or release-readiness behavior changed, add one new file in `ios/changelog.d/` ([format](../../../ios/changelog.d/README.md)). Never edit `ios/CHANGELOG.md`.
   - If an architectural, storage, security, or platform decision changed, append a numbered ADR in `ios/DECISIONS.md`.
   - Fill the `## Handoff` section of the PR body (`gh pr edit <N> --body-file <file>`; open a draft PR first if there is none). Never write it into `docs/HANDOFF.md`, which is only a pointer:
     - Latest verified commit SHA.
     - Exact summary of completed work and exact PASS / FAIL / `BLOCKED` verification evidence.
     - Next 1–3 atomic tasks in priority order, each with its lane.
     - Explicit do-not-touch warnings.
   - Update `docs/PROJECT_STATE.md` (and `ios/GLAVNI_KOMPAS.md` only if Product Owner milestone status changed).
4. **Hard-Stop Closure & Next-Session Kickoff Prompt:**
   - Commit clean progress on the feature branch (or merge the approved PR once verified) using Conventional Commits with the trailer `Lane: ui|core|ops` in the commit body.
   - In the Product Owner's active language (English or Serbian `sr-Latn`, Ekavica), print a short **`✅ MISSION COMPLETE — CLOSE THIS CHAT`** summary plus **one** ready-to-paste Kickoff Prompt naming the lane and exact single mission:
     `"Lane ui — Read @docs/PROJECT_STATE.md and the Handoff section of PR <N>, verify git status, execute ONLY <the single goal>, merge once the checks and permits allow it, and hard-stop."`
   - End with `ask_question` where Option 1 is **`(Recommended) Done — closing this chat now`** so sessions never chain extra tasks or bloat context.
