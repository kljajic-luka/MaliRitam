# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-24T17:14:00Z`
- **Verified `main` Head:** `2c7c30d` (PRs #1–#15, #18 merged; PR #17 merging on top)

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| **#16** | `chore/ci-cost-guard-and-kickoff-rules` | **Account C** (Gov / CI / Docs) | CI cost guard, Zero Manual Chores & Kickoff rules, `$0` Linux Swift 6.3.2 setup | Open (overlaps `scripts/setup-linux-swift.sh`, `scripts/check.sh`, and `docs/*` — rebase onto latest `main` before merging) |

## Recently Merged PRs

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#17** | *(merging)* | **Account A** (UI / A11y) | **MERGING** — Phase 3E: split `HistoryView.swift` (`1,484` lines) into 10 cohesive `<= 246`-line SwiftUI files (`18` -> `17` files >400 lines), zero UI/AX5/privacy changes, independent review `APPROVE`. |
| **#18** | `2c7c30d` | **Account B** (Storage / Timers / Core) | **MERGED** — `ADR-021`: Sleep-safe monotonic active Sleep & Breastfeeding timers, SQLite `v2 -> v3` migration with `pre-v2.bak` snapshot, `81/81` Linux core tests green, and `$0.00` `scripts/setup-linux-swift.sh`. |
| **#15** | `498af78` | **Account C** (Gov / CI / Docs) | **MERGED** — Added `docs/TASK_BOARD.md`, `.agents/rules/{multi-account-coordination,pii-session-hygiene}.md`, and synced living maps. |
| **#14** | `714a4c8` | **Account B** (Storage / Backup) | **MERGED** — `ADR-020`: WAL-safe pre-migration SQLite snapshots, `25 MB` import cap, calm `"Last backup"` status (`lastBackupExportedAtUtc`), frozen v2 backup & 3-year scale tests. |
| **#12** | `f0253bb` | **Account A** (UI / A11y) | **MERGED** — Narrowed `AccessibilityAuditSupport.swift` chrome contrast exemptions, achieved **100% green Tier 4** live contrast audits across all 4 tabs + `FeedCaptureSheet` + `11/11` Visual QA (`d321f02`), deepened Day `secondaryText` (`#3B4D49`), and added 36-pair WCAG contrast gate in `scripts/lint-copy.py`. |
| **#13** | `5368bf8` | **Account C** (Gov / CI / Docs) | **MERGED** — Hardened `guard-paths.py` & capped `stop-handoff.py` (`test-hooks.py`), added `check.sh --quiet`, `.agents/skills/{independent-review,founder-explain}`, [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md), and 2026–2027 App Store compliance docs. |

## Locked Files

| Locked File Path | Locked By | Reason / Unlock Condition |
|---|---|---|
| *(none for Swift views)* | — | All PR #14 and PR #18 Swift locks (`UtilitySheets.swift`, `HomeView.swift`, `AppStore.swift`, `Models.swift`, `BackupImportSheets.swift`) are **unlocked** on `main`. |

## Blocked Queue & External Gates

- **`BLOCKED: GitHub Actions monthly quota / $0.00 spending limit reached`** — Remote runners fail pre-flight with `steps: 0`; local Linux Swift 6.3.2 verification (`./scripts/setup-linux-swift.sh` + `./scripts/check.sh`) runs live `swift-format --strict` and `81/81` `LittleRhythmCore` tests at `$0.00`.
- **`BLOCKED (needs Mac/device):` macOS `RhythmBackup` (`CryptoKit`/`CommonCrypto`), `swiftlint`, `xcodebuild`, physical iPhone 3–5 night dark-room validation & detached Console.app `0xdead10cc` check** — ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md)).
- **`BLOCKED (Founder-only):` App Store Connect & legal calls** — Needs Founder-only calls in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) (Category, Individual vs. Legal Entity / EU DSA, App Name, Privacy Policy legal review).

## Next Recommended Queue

1. **Phase 3F (Account A):** Split `ios/LittleRhythmApp/Views/UtilitySheets.swift` (`1,521` lines — unlocked!) into cohesive `<= 300`-line files (`17` -> `16` files >400 lines).
2. **Phase 3G (Account A):** Split `ios/LittleRhythmApp/Views/HomeView.swift` (`1,443` lines).
3. **Phase 3H (Account B):** Split `ios/LittleRhythmApp/State/AppStore.swift` (`1,336` lines) or `ios/LittleRhythmCore/Sources/RhythmDomain/Models.swift` (`1,151` lines).

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
