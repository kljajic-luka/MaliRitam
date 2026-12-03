# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Tech debt](TECH_DEBT.md) · [Pilot readiness gate](pilot/READINESS.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-03 · Claude Code session (Account B) · data-layer PR `fix/legacy-backup-flag-clear-verified` (`ADR-039`): fix for the flaky macOS "Legacy pre-S4" test (TECH_DEBT P1, `ADR-032`). **Open, not merged.** Merge needs the Data-safety checklist in the PR plus explicit Product Owner approval in chat.
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Root cause (analysis):** the macOS failure was always the same four reads (directory, DB, `-wal`, `-shm` still excluded after the first reopen; second launch fine). The test helper already reads a fresh value, so the real gap was production: the legacy directory clear was gated on a `try?` read and swallowed its write error. A directory flagged excluded keeps the database out of backup whatever the file flags say. The macOS mechanism behind the 3-of-4 failure rate is **unproven** without a Mac.
2. **Fix (`ADR-039`, zero DDL):** pure `BackupFlagClearing` (write `false`, fresh read-back, up to 4 attempts), directory cleared unconditionally at open and re-checked in `applySecurityAttributes` on every write, files read back after the write, fail-open + private `backup_inclusion_unverified` log (Product Owner chose this in chat).
3. **Tests:** Linux-runnable `BackupFlagClearingTests` (retry logic), Darwin self-heal test (directory flag that reappears is cleared by the next write), and the legacy-install test now reports every flag plus a 300 ms re-read when red.

## Verification

- **PASS (Linux, local):** `python3 scripts/check-docs-drift.py`, `python3 scripts/lint-copy.py`.
- **BLOCKED (no Swift toolchain in this session; no Mac):** local `swift build`/`swift test`/swift-format/SwiftLint. First compile of the Darwin-only code and the macOS result come from GitHub CI on the PR head; see the PR for the exact SHA, run link and PASS/FAIL.
- **Evidence rule:** exactly one manual GitHub Tier 3 run on the final PR head (Codemagic is off, `BILLING_NOT_ENABLED`). The Product Owner decides whether a red result blocks the merge.

## Next Single Mission

- `Account C — Build #1: once Apple approval lands, run QA_DEVICE_RUNBOOK §1 setup, tag v1.0.0-beta.1 via ./scripts/release.sh and run testflight-upload.yml (xcode-27, Xcode 27.2).` The flaky-test PR above must be merged or consciously deferred first.

## Do not touch

`legacy-web/**`, signing secrets, raw art (`art/build1-raw` / iCloud only), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
