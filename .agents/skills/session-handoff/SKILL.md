---
name: session-handoff
description: Prepare a clean 60-second Git checkpoint and refresh docs/HANDOFF.md (and docs/PROJECT_STATE.md if milestones shifted) before ending a session or rotating across Google AI Pro Accounts A, B, and C.
---

# Session Handoff Skill (`/session-handoff`)

Use this skill whenever ending a coding turn, reaching ~85% of a 5-hour Google AI Pro quota pool, or handing off to another account.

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
   - If user-visible or release-readiness behavior changed, add a concise bullet under `## [Unreleased]` in `ios/CHANGELOG.md`.
   - If an architectural, storage, security, or platform decision changed, append a numbered ADR in `ios/DECISIONS.md`.
   - Overwrite `docs/HANDOFF.md` with:
     - UTC timestamp, outgoing account/model, active branch, and latest verified commit SHA.
     - Exact summary of completed work and exact PASS / FAIL / `BLOCKED` verification evidence.
     - Next 1–3 atomic tasks in priority order (tagging recommended model tier: Gemini Pro vs. Gemini Flash).
     - Explicit do-not-touch warnings.
   - Update `docs/PROJECT_STATE.md` (and `ios/GLAVNI_KOMPAS.md` only if Product Owner milestone status changed).
4. **Hard-Stop Closure & Next-Session Kickoff Prompt:**
   - Commit clean progress on the feature branch (or merge the approved PR once verified) using Conventional Commits with `Account: A|B|C` in the commit body.
   - In the Product Owner's active language (English or Serbian `sr-Latn`, Ekavica), print a short **`✅ MISSION COMPLETE — CLOSE THIS CHAT`** summary plus **one** ready-to-paste Kickoff Prompt naming the target Account (`A`, `B`, or `C`) and exact single mission:
     `"Account A — Read @docs/PROJECT_STATE.md and @docs/HANDOFF.md, verify git status, execute ONLY Task #1, merge after review/approval, and hard-stop."`
   - End with `ask_question` where Option 1 is **`(Recommended) Done — closing this chat now`** so sessions never chain extra tasks or bloat context.
