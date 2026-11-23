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
   - On Linux or macOS, run:
     ```bash
     python3 .agents/skills/copy-compliance-check/scripts/check_copy_and_privacy.py
     ```
   - On macOS (when Xcode/Swift toolchain is present), also run:
     - `swift test --package-path ios/LittleRhythmCore`
     - `ios/scripts/audit_copy_and_release.sh`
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
4. **Checkpoint Commit & Kickoff Prompt:**
   - Commit clean progress on the feature branch using Conventional Commits (e.g., `chore(wip): checkpoint before account handoff` or the final feature commit).
   - Provide the Product Owner a short plain-Serbian (`sr-Latn`, Ekavica) summary plus the ready-to-paste 1-line kickoff prompt for the next account:
     `"Read @docs/PROJECT_STATE.md and @docs/HANDOFF.md, verify git status, and execute Next Action #1 using /plan."`
