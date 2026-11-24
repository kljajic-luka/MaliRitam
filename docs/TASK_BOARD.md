# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-24T16:50:00Z`
- **Verified `main` Head:** `498af78` (PRs #1–#15 merged; PR #16 in review for CI cost guard, Zero Manual Chores / Kickoff Prompt rules & `$0` Linux Swift `6.3.2` devbox)

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| **#16** *(pending)* | `chore/ci-cost-guard-and-kickoff-rules` | **Account C** (Gov / CI / Docs) | Stop CI double-burn (`push.branches: ["main"]`, skip `macos-26` Tier 3 on Draft PRs), codify Zero Manual Chores & Mandatory Kickoff Prompt rules, record Founder Decisions #2 & #3, add `$0` Linux Swift `6.3.2` setup (`scripts/setup-linux-swift.sh` + `.agents/environment.json`), sync living docs | Local `./scripts/check.sh --base origin/main` incl. live Linux `swift-format` + `swift test` **PASS**; awaiting PO 1-click merge approval |

## Recently Merged PRs (On `main @ 498af78`)

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#15** | `498af78` | **Account C** (Gov / CI / Docs) | **MERGED** — Added `docs/TASK_BOARD.md`, `.agents/rules/multi-account-coordination.md`, `.agents/rules/pii-session-hygiene.md`, updated `AGENTS.md`, resolved 3 Copilot threads, and synced living docs. |
| **#14** | `714a4c8` | **Account B** (Storage / Backup) | **MERGED** — `ADR-020`: WAL-safe pre-migration SQLite snapshots, `25 MB` untrusted import cap, calm `"Last backup"` status (`lastBackupExportedAtUtc`, `282/282` bilingual keys), frozen v2 AES-GCM fixture, fuzz & 3-year scale tests (Tiers 1–3 green at `Run 45282994136`). |
| **#12** | `f0253bb` | **Account A** (UI / A11y) | **MERGED** — Narrowed `AccessibilityAuditSupport.swift` chrome contrast exemptions, achieved **100% green Tier 4** live contrast audits across all 4 tabs + `FeedCaptureSheet` + `11/11` Visual QA (`d321f02`, `Run 45285522593`), deepened Day `secondaryText` (`#3B4D49`), and added 36-pair WCAG contrast gate in `scripts/lint-copy.py`. |
| **#13** | `5368bf8` | **Account C** (Gov / CI / Docs) | **MERGED** — Hardened `guard-paths.py` & capped `stop-handoff.py` (`test-hooks.py`), added `check.sh --quiet`, `.agents/skills/{independent-review,founder-explain}`, [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md), and 2026–2027 App Store compliance docs. |

## Locked Files

- **None** — PR #14 (`714a4c8`) merged cleanly. `UtilitySheets.swift`, `AppStore.swift`, `Models.swift`, and `BackupImportSheets.swift` are **UNLOCKED** and ready for Phase 3E (`UtilitySheets.swift` split) or Account B core/storage work.

## Ready Queue (Next Atomic PRs)

1. **Account B (Session 2 — Core/State Hardening or Phase 3E Core Split):**
   - Split `ios/LittleRhythmApp/State/AppStore.swift` (`1,337` lines) or `ios/LittleRhythmCore/Sources/RhythmDomain/Models.swift` (`1,151` lines) into cohesive `<= 300`-line files (zero `.pbxproj` edits via XcodeGen), verified for `$0` locally via `./scripts/check.sh` with live Linux Swift `6.3.2` `swift-format --strict` and `swift test --parallel`.
2. **Account A (Phase 3E — UI Split):**
   - Split `ios/LittleRhythmApp/Views/UtilitySheets.swift` (`1,522` lines) into cohesive `<= 300`-line files under `ios/LittleRhythmApp/Views/` (unlocked now that PR #14 is merged).

## Blocked Queue & External Gates

- **`BLOCKED: GitHub Actions monthly quota / $0.00 spending limit reached`** — Remote GitHub Actions runners are currently capped at `$0.00` (CI workflow now prevents double-burn on PR branches and skips `macos-26` Tier 3 on Draft PRs once quota resets). Local Antigravity VMs now run live Swift `6.3.2` `swift-format --strict` + `LittleRhythmCore` Linux tests for `$0` via `./scripts/setup-linux-swift.sh`.
- **`BLOCKED: Physical iPhone 3 a.m. validation & detached Console.app 0xdead10cc check`** — Needs Mac/Xcode/physical iPhone ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md)).
- **`BLOCKED: Remaining Founder-only calls`** — Decisions #2 (Category = `Lifestyle` / `Reference`, Regulated Medical Device = `No`) and #3 (`Individual` `$99/yr` + P.O. Box/support email/phone for EU DSA) are now **Decided (`2026-11-24`)**; remaining open calls in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) are #4 (App Name Reservation) and #6 (Privacy Policy Legal Review before Phase 4 public launch).

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
