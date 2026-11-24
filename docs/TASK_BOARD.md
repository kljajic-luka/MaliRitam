# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-24T17:55:00Z`
- **Verified `main` Head:** `b9f8420` + PR #16 merging cleanly (**0 other open PRs in flight**)
- **Active Hardware Mode:** **`iPad + iPhone Only` (MacBook broken — zero local Mac requests; TestFlight via GitHub Actions cloud Mac when ready)**

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| *(none once PR #16 squash-merges)* | — | — | **All PRs #1–#18 reconciled on `main`! Run 1 session at a time (`1 Goal = Hard Stop`).** | Clean |

## Recently Merged PRs

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#16** | *(merging)* | **Account C** (Gov / CI / Docs) | **MERGING** — Stopped `ios-ci.yml` PR double-burn, added `.agents/environment.json`, locked in `iPad + iPhone Only` (No MacBook) + `Zero Manual Chores` + `1 Goal = Hard Stop` anti-context-bloat rules, and recorded Founder Decisions #2 & #3. |
| **#17** | `b9f8420` | **Account A** (UI / A11y) | **MERGED** — Phase 3E: split `HistoryView.swift` (`1,484` lines) into 10 cohesive `<= 246`-line SwiftUI files (`18` -> `17` files >400 lines), zero UI/AX5/privacy changes, independent review `APPROVE`. |
| **#18** | `2c7c30d` | **Account B** (Storage / Timers / Core) | **MERGED** — `ADR-021`: Sleep-safe monotonic active Sleep & Breastfeeding timers, SQLite `v2 -> v3` migration with `pre-v2.bak` snapshot, `81/81` Linux core tests green, and `$0.00` `scripts/setup-linux-swift.sh`. |
| **#15** | `498af78` | **Account C** (Gov / CI / Docs) | **MERGED** — Added `docs/TASK_BOARD.md`, `.agents/rules/{multi-account-coordination,pii-session-hygiene}.md`, and synced living maps. |
| **#14** | `714a4c8` | **Account B** (Storage / Backup) | **MERGED** — `ADR-020`: WAL-safe pre-migration SQLite snapshots, `25 MB` import cap, calm `"Last backup"` status (`lastBackupExportedAtUtc`), frozen v2 backup & 3-year scale tests. |
| **#12** | `f0253bb` | **Account A** (UI / A11y) | **MERGED** — Narrowed `AccessibilityAuditSupport.swift` chrome contrast exemptions, achieved **100% green Tier 4** live contrast audits across all 4 tabs + `FeedCaptureSheet` + `11/11` Visual QA (`d321f02`), deepened Day `secondaryText` (`#3B4D49`), and added 36-pair WCAG contrast gate in `scripts/lint-copy.py`. |

## Locked Files

| Locked File Path | Locked By | Reason / Unlock Condition |
|---|---|---|
| *(none)* | — | **Zero open PRs / zero file locks.** Run **1 session at a time** so `HANDOFF.md` and `TASK_BOARD.md` stay conflict-free. |

## Blocked Queue & External Gates

- **`BLOCKED: GitHub Actions monthly quota / $0.00 spending limit reached`** — Remote runners fail pre-flight with `steps: 0`; local Linux Swift 6.3.2 verification (`./scripts/setup-linux-swift.sh` + `./scripts/check.sh`) runs live `swift-format --strict` and `81/81` `LittleRhythmCore` tests at `$0.00`.
- **`BLOCKED (no Mac — iPad/iPhone only):` Local Xcode / cable installs unavailable while MacBook is broken** — Never ask the Product Owner to use a Mac. When ready to test on iPhone, use **Mac-free GitHub Actions (`macos-26`) -> TestFlight** (requires Apple Developer `$99/yr` + App Store Connect API Key from iPad Safari + ~$5 GitHub Actions budget).
- **`BLOCKED (Pre-App-Store Phase 4):` Human sign-offs & legal review** — 3 human sign-offs (pediatrician, nurse, Serbian proofreader) + ZZPL/GDPR lawyer review before public App Store launch.

## Single-Mission Next Queue (Pick ONE Chat at a Time)

1. **Option A (`$0` Linux Housekeeping — Account A, Phase 3F):** Split `ios/LittleRhythmApp/Views/UtilitySheets.swift` (`1,521` lines) into cohesive `<= 300`-line files (`17` -> `16` files >400 lines), verify with `./scripts/setup-linux-swift.sh && ./scripts/check.sh`, merge, and hard-stop.
2. **Option B (Mac-Free iPhone TestFlight Pipeline — Account C):** Add manual `.github/workflows/testflight-upload.yml` (`macos-26` + XcodeGen + automatic cloud signing via App Store Connect API Key) + a 1-page iPad Safari setup checklist, merge, and hard-stop.
3. **Option C (`$0` Linux Housekeeping — Account A, Phase 3G):** Split `ios/LittleRhythmApp/Views/HomeView.swift` (`1,446` lines), merge, and hard-stop.

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
