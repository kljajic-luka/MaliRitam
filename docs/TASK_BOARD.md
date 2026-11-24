# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-24T21:50:00Z`
- **Verified `main` Head:** `3f6ffd6` + PR #20 merging onto `main` (**0 other open PRs in flight**)
- **Active Hardware Mode:** **`iPad + iPhone Only` (MacBook broken — zero local Mac requests; TestFlight via GitHub Actions cloud Mac + persistent `-legacy` `.p12`)**

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| *(none once PR #20 squash-merges)* | — | — | **All PRs #1–#20 reconciled on `main`! Run 1 session at a time (`1 Goal = Hard Stop`).** | Clean |

## Recently Merged PRs

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#20** | *(merging)* | **Account C** (Product / Arch / Docs) | **MERGING** — `ADR-023` + `ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`: Ranked all 20 Global Maternal UX proposals, banned 9 anti-features (`B6b` app-open popup, standalone `B9`, WCAG-failing dark red), locked 4-wave `v1.1`–`v2.0` spec cards (`FEAT-*`), `SQLite v3 -> v6` DDL, 8-surface Privacy/`CKShare` `5.1.3(ii)` matrix & Zero-PII `OSLog` contract while keeping `v1.0.0` frozen. |
| **#19** | `3f6ffd6` | **Account C** (Gov / Legal / Commercial) | **MERGED** — `ADR-022`: Synthesized & locked all 3 Deep Research reports across `FOUNDER_DECISIONS.md`, `PRIVACY_AND_APP_STORE_PACK.md` (`SQLite v3`, Cloudflare Pages, Supplemental Terms + Standard EULA, `9+` rating, France ANSSI, ASO clusters), `07-MONETIZATION-AND-GROWTH-PLAN.md` (`$9.99 USD` RS, cut `watchOS`, Routine-Only CloudKit `CKShare` + Pumping/Weight in `v1.1.0`, Serbian *Frilenseri* `110,647 RSD/qtr` & `5829` math, `v2.0` `12k–15k MAU` + `d.o.o.` gate), and Milestone 2 persistent-`.p12` CI spec. |
| **#16** | `400c3d9` | **Account C** (Gov / CI / Docs) | **MERGED** — Stopped `ios-ci.yml` PR double-burn, added `.agents/environment.json`, locked in `iPad + iPhone Only` (No MacBook) + `Zero Manual Chores` + `1 Goal = Hard Stop` anti-context-bloat rules, and recorded Founder Decisions #2 & #3. |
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
- **`BLOCKED (no Mac — iPad/iPhone only):` Local Xcode / cable installs unavailable while MacBook is broken** — Never ask the Product Owner to use a Mac. Physical iPhone testing routes via **Mac-free GitHub Actions (`macos-26` + persistent `-legacy` `.p12`) -> TestFlight** (`ADR-022`).
- **`BLOCKED (Pre-App-Store Stage B):` Human sign-offs & legal review** — 3 human sign-offs (pediatrician, *patronažna sestra*, Serbian proofreader) + ZZPL/GDPR lawyer check + EU PLD QA register before public App Store launch.

## Single-Mission Next Queue (Pick ONE Chat at a Time)

1. **Task #1 (Milestone 2 Mac-Free iPhone TestFlight Pipeline — Account C, `$0` to build):** Branch `ci/testflight-cloud-upload` from `main`, create manual `.github/workflows/testflight-upload.yml` (`macos-26` + `./scripts/gen-xcodeproj.sh` + persistent `-legacy` OpenSSL `.p12` + 2 explicit `.mobileprovision` UUID profiles + Admin API Key `xcodebuild -exportArchive` + `ITMS-90035` diacritic `csreq` NFC/NFD & `sips -g hasAlpha` checks) + step-by-step iPad Safari setup guide in `ios/QA_DEVICE_RUNBOOK.md`, verify `./scripts/check.sh`, merge, and hard-stop.
2. **Task #2 (Pre-Stage-B 3 a.m. Lock-Screen Spool Fix — Account B, `$0` Linux Swift):** Branch `fix/live-activity-locked-spool`, add Class C `PendingIntentOps.jsonl` atomic spool + `isProtectedDataAvailable` guard + iOS 26 `supportedModes` across `LiveActivityIntent`s & `LittleRhythmShortcuts` (keeping primary SQLite Class A), add red-to-green spool replay unit tests, verify `./scripts/setup-linux-swift.sh && ./scripts/check.sh`, merge, and hard-stop.
3. **Task #3 (Pre-Stage-B Clinical Noun Scrub — Account A, `$0` Linux Swift):** Branch `copy/daily-care-lexical-scrub`, rename user-facing `"Nega i terapija"` -> `"Dnevna nega"` / `"Daily care notes"`, `"lek"` -> `"Lična beleška"` / `"Custom note"`, and neutral double-tap debounce copy (keeping SQLite enum `'medication'` intact), verify `./scripts/setup-linux-swift.sh && ./scripts/check.sh`, merge, and hard-stop.
4. **Task #4 (Optional `$0` Linux Housekeeping — Account A, Phase 3F):** Split `ios/LittleRhythmApp/Views/UtilitySheets.swift` (`1,521` lines) into cohesive `<= 300`-line files.

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
