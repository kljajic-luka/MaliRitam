---
trigger: always_on
description: "Mandatory post-implementation verification, hygiene check, documentation/handoff synchronization, and hard-stop closure gate."
---

# Mandatory Post-Implementation Gate

Before telling the Product Owner a task is complete, verify every item below, summarize the outcome clearly in the **language the Product Owner is using** (English or Serbian `sr-Latn`, Ekavica; jargon-light), print **`✅ MISSION COMPLETE — CLOSE THIS CHAT`** + **1 copy-paste Next-Session Kickoff Prompt**, and conclude with `ask_question` setting **`(Recommended) Done — closing this chat now`** first:

1. **Scope & Quarantine Check:** Confirm `git status` and `git diff --stat` touch only approved files on a feature branch (never `main`), with zero unauthorized edits to `legacy-web/` or secret/signing files.
2. **Automated Verification Honesty:** Run every verification check supported in the current environment (`./scripts/check.sh` on Linux/macOS; run `./scripts/setup-linux-swift.sh` on Linux when Swift files changed) and confirm exit code `0`. Clearly label any check requiring macOS/Xcode or a physical iPhone as **`BLOCKED (no Mac — iPad/iPhone only)`** or **`BLOCKED (needs TestFlight on iPhone)`** — never claim an unrun check passed and never nag the Product Owner to use a Mac.
3. **Code Hygiene Check:** Confirm no newly introduced force unwraps (`!`/`try!`), `print`/`debugPrint`/`dump`, `// swiftlint:disable`, third-party SDKs, or unredacted numeric `os.Logger` values, and keep new/refactored Swift files `<= 400` lines.
4. **Living Documentation & Hard-Stop Handoff Sync:**
   - Add one new file in `ios/changelog.d/` for any user-visible or release-readiness change. Never edit `ios/CHANGELOG.md`.
   - Record any architectural, storage, security, or platform decision in `ios/DECISIONS.md` (append a new numbered ADR; never silently rewrite accepted ADRs).
   - Fill the `## Handoff` section of the PR body: the verified commit SHA, exact pass/fail/`BLOCKED` evidence, what is not done, and the **single** recommended next mission, so the next fresh session starts cleanly. Label the PR `lane:ui`, `lane:core` or `lane:ops`.
   - Update `docs/PROJECT_STATE.md` (and `ios/GLAVNI_KOMPAS.md`) only when a milestone, a blocker or the toolchain changed.
