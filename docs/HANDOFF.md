# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Five-of-Five Roadmap](plans/2026-11-29-five-of-five-roadmap.md)

- **Handoff:** 2026-11-29 · Account C · PR `#82` merged (`docs/s1-governance-and-decisions` -> `main`, Session S1; rebased onto `#84`–`#87` Pastel skin)
- **Hardware:** iPad + iPhone only (no MacBook — never ask the Product Owner for local Mac/Xcode commands).

## Completed (Session S1 — Governance & Decisions)

1. **Architecture & Founder Decisions (`D1`–`D5`):**
   - Added **`ADR-032`** in [`ios/DECISIONS.md`](../ios/DECISIONS.md) (originally slotted `ADR-029` prior to `#84`–`#86`: primary SQLite DB included in iOS device/iCloud backup with `FileProtectionType.complete` unchanged, superseding the backup-exclusion half of `ADR-004` while keeping snapshots, temp exports, `PendingIntentOps.jsonl`, `WidgetProjection.json`, and future `Diagnostics/` excluded; implementation lands in Session S4).
   - Added **`Founder Decision #20`** (originally slotted `#16` prior to `#84`–`#86`; `D2`: required Codemagic compile + core test check on Swift/Xcode PRs with zero `--admin` bypass; docs/site-only PRs still agent-mergeable) to [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) and synced the Zero Manual Chores rule in [`AGENTS.md`](../AGENTS.md).
   - Appended the **`D3`** invariant-precedence note to **`ADR-028`** (`v1.0`/`v1.1` zero-network and `"Data Not Collected"` invariants win until a `v1.2` implementation ADR supersedes them) and the **`D5`** least-privilege amendment to **`ADR-022`** (App Store Connect API key downgraded from `Admin` to `App Manager`).
   - Added the **`D4` Data-safety checklist** to [`.agents/skills/independent-review/SKILL.md`](../.agents/skills/independent-review/SKILL.md) and referenced it from [`AGENTS.md`](../AGENTS.md).
2. **Governance Drift Fixes & Tool-Agnostic Guard Hooks:**
   - Fixed drift in [`AGENTS.md`](../AGENTS.md) (`Dnevna nega` with internal `'medication'` enum unchanged; `ADR-032` primary DB backup inclusion; stayed well under the `100`-line budget), [`ios/CHANGELOG.md`](../ios/CHANGELOG.md) (`2-step onboarding`), and [`README.md`](../README.md) (`docs/` layout description).
   - Added [`CLAUDE.md`](../CLAUDE.md) (`Read AGENTS.md`), [`.claude/settings.json`](../.claude/settings.json) wiring `scripts/hooks/guard-paths.py` (`PreToolUse`) and `stop-handoff.py` (`Stop`), and `git config core.hooksPath .githooks` inside [`scripts/setup-linux-swift.sh`](../scripts/setup-linux-swift.sh).
   - Taught [`scripts/check-docs-drift.py`](../scripts/check-docs-drift.py) to reject `Nega i terapija` or `isExcludedFromBackup = true` in `AGENTS.md` (and `3-step onboarding` in `ios/CHANGELOG.md` `[Unreleased]`, plus validate `CLAUDE.md` and `.claude/settings.json`), and covered the Claude hook config & drift sensors in [`scripts/hooks/test-hooks.py`](../scripts/hooks/test-hooks.py).

## Verification

- **PASS (Linux devbox):** `./scripts/check.sh --base origin/main` (includes `lint-copy.py`, `check-docs-drift.py`, `test-hooks.py`, `check-site.py`, and `LittleRhythmCore` Linux test suites).
- **BLOCKED (no Mac — iPad/iPhone only):** `RhythmBackup` (`CryptoKit`/`CommonCrypto`), `xcodebuild`, `XCUITest`, and physical iPhone checks (no Swift files modified in this PR).

## Next Single Mission

- **Session S2 (Account C · CI only):** Run `Account C — Run Session S2 of docs/plans/2026-11-29-five-of-five-roadmap.md.` (add `ios-pr-check` workflow to `codemagic.yaml` and wire the required check into `Protect main` after Founder connects the Codemagic GitHub app from iPad Safari).
