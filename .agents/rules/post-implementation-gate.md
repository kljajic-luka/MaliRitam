---
trigger: always_on
description: "Mandatory post-implementation verification, hygiene check, documentation/handoff synchronization, and plain-Serbian summary gate."
---

# Mandatory Post-Implementation Gate

Before telling the Product Owner a task is complete, verify every item below, summarize the outcome clearly in the **language the Product Owner is using** (English or Serbian `sr-Latn`, Ekavica; jargon-light), and **always conclude with interactive next-step questions featuring at least one `(Recommended)` option**:

1. **Scope & Quarantine Check:** Confirm `git status` and `git diff --stat` touch only approved files on a feature branch (never `main`), with zero unauthorized edits to `legacy-web/` or secret/signing files.
2. **Automated Verification Honesty:** Run every verification check supported in the current environment (`ios/scripts/audit_copy_and_release.sh` / `./scripts/check.sh` once installed, plist/copy Python checks on Linux, `swift test` and `xcodebuild` on macOS) and confirm exit code `0`. Clearly label any check requiring macOS/Xcode or a physical iPhone as **`BLOCKED (needs Mac/device)`** — never claim an unrun check passed.
3. **Code Hygiene Check:** Confirm no newly introduced force unwraps (`!`/`try!`), `print`/`debugPrint`/`dump`, `// swiftlint:disable`, third-party SDKs, or unredacted numeric `os.Logger` values, and keep new/refactored Swift files `<= 400` lines.
4. **Living Documentation & 3-Account Handoff Sync:**
   - Update `ios/CHANGELOG.md` under `## [Unreleased]` for any user-visible or release-readiness change.
   - Record any architectural, storage, security, or platform decision in `ios/DECISIONS.md` (append a new numbered ADR; never silently rewrite accepted ADRs).
   - Overwrite `docs/HANDOFF.md` with the verified commit SHA / working state, exact pass/fail/`BLOCKED` evidence, and the next 1–3 atomic tasks so Google AI Pro Accounts A, B, and C can resume seamlessly.
   - Update `docs/PROJECT_STATE.md` (and `ios/GLAVNI_KOMPAS.md` if Product Owner milestone status changed).
