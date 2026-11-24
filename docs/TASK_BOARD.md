# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-24T16:56:00Z`
- **Verified `main` Head:** `498af78` (PRs #1–#15 merged)

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| **#18** | `feat/monotonic-active-timer` | **Account B** (Storage / Timers / Core) | `ADR-021`: Sleep-safe monotonic active Sleep & Breastfeeding timers (`CLOCK_MONOTONIC_RAW` / `CLOCK_BOOTTIME` + boot-session UUID, SQLite `v2 -> v3` migration with `pre-v2.bak` snapshot, reboot/legacy fallback, wall-clock jump & EU/US DST tests) + `scripts/setup-linux-swift.sh` (`$0.00` local Swift 6.3.2 verification) | Independent review **APPROVE WITH MINOR NOTES** (addressed); local `./scripts/check.sh --base main` **PASS** (`81/81` Linux core tests green); `RhythmBackup` / `xcodebuild` `BLOCKED (needs Mac/device)` |
| **#17** | `refactor/split-history-view` | **Account A** (UI / A11y) | Phase 3E: Split `HistoryView.swift` into 10 cohesive `<= 246`-line files | Open (independent review / Founder merge pending) |
| **#16** | `chore/ci-cost-guard-and-kickoff-rules` | **Account C** (Gov / CI / Docs) | CI cost guard, Zero Manual Chores & Kickoff rules, `$0` Linux Swift 6.3.2 setup | Open (overlaps `scripts/setup-linux-swift.sh`, `scripts/check.sh`, and `docs/*` — rebase whichever merges second) |

## Recently Merged PRs (On `main @ 498af78`)

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#15** | `498af78` | **Account C** (Gov / CI / Docs) | **MERGED** — Added `docs/TASK_BOARD.md`, `.agents/rules/{multi-account-coordination,pii-session-hygiene}.md`, and synced living maps. |
| **#14** | `714a4c8` | **Account B** (Storage / Backup) | **MERGED** — `ADR-020`: WAL-safe pre-migration SQLite snapshots, `25 MB` import cap, calm `"Last backup"` status (`lastBackupExportedAtUtc`), frozen v2 backup & 3-year scale tests. |
| **#12** | `f0253bb` | **Account A** (UI / A11y) | **MERGED** — Narrowed `AccessibilityAuditSupport.swift` chrome contrast exemptions, achieved **100% green Tier 4** live contrast audits across all 4 tabs + `FeedCaptureSheet` + `11/11` Visual QA (`d321f02`), deepened Day `secondaryText` (`#3B4D49`), and added 36-pair WCAG contrast gate in `scripts/lint-copy.py`. |
| **#13** | `5368bf8` | **Account C** (Gov / CI / Docs) | **MERGED** — Hardened `guard-paths.py` & capped `stop-handoff.py` (`test-hooks.py`), added `check.sh --quiet`, `.agents/skills/{independent-review,founder-explain}`, [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md), and 2026–2027 App Store compliance docs. |

## Locked Files (Do Not Edit Until `feat/monotonic-active-timer` Merges)

| Locked File Path | Locked By | Reason / Unlock Condition |
|---|---|---|
| `ios/LittleRhythmCore/Sources/RhythmDomain/{MonotonicClock,ActiveDraftMonotonic,Clock,Models,EventRepository,InMemoryFallbackRepository,RhythmEngine}.swift` | **Account B (`feat/monotonic-active-timer`)** | Active monotonic timer core & schema v3; unlocks immediately upon Squash & Merge. |
| `ios/LittleRhythmCore/Sources/RhythmStorage/{SQLiteEventStore*,EventService}.swift` | **Account B (`feat/monotonic-active-timer`)** | Atomic `v2 -> v3` migration & draft persistence; unlocks immediately upon Squash & Merge. |
| `ios/LittleRhythmApp/{State/AppStore,Views/HomeView,Views/FeedNursingTimerSection,LiveActivity/*,Diagnostics/DiagnosticsManager}.swift` | **Account B (`feat/monotonic-active-timer`)** | Monotonic sample wiring into live timers & Live Activities; unlocks immediately upon Squash & Merge. |

> **Unlocked Next Target (Session 3 — Account A):** `ios/LittleRhythmApp/Views/UtilitySheets.swift` (`1,522` lines) is **NOT touched** by `feat/monotonic-active-timer` and is ready for **Phase 3E (`UtilitySheets.swift` split)** right after `feat/monotonic-active-timer` merges!

## Blocked Queue & External Gates

- **`BLOCKED: GitHub Actions monthly quota / $0.00 spending limit reached`** — Remote runners fail pre-flight with `steps: 0`; local Linux Swift 6.3.2 verification (`./scripts/setup-linux-swift.sh` + `./scripts/check.sh`) runs live `swift-format --strict` and `81/81` `LittleRhythmCore` tests at `$0.00`.
- **`BLOCKED (needs Mac/device):` macOS `RhythmBackup` (`CryptoKit`/`CommonCrypto`), `swiftlint`, `xcodebuild`, physical iPhone 3–5 night dark-room validation & detached Console.app `0xdead10cc` check** — ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md)).
- **`BLOCKED (Founder-only):` App Store Connect & legal calls** — Needs Founder-only calls in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) (Category, Individual vs. Legal Entity / EU DSA, App Name, Privacy Policy legal review).

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
