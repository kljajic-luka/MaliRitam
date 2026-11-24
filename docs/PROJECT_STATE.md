# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> **Human Compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) remains the Product Owner's single strategic dashboard.
> **Live PR & Lock Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Session Baton:** [`docs/HANDOFF.md`](HANDOFF.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md)

- **Last Updated (UTC):** `2026-11-24`
- **Current Release Target:** `v1.0.0` (Phase 3 modular splits -> Physical iPhone 3 a.m. validation -> Closed TestFlight pilot with 10–30 families in Serbia -> App Store v1.0)
- **Current Engineering Phase:** **Phase 3E (`HistoryView.swift` modular split) merging on PR #17 (`refactor/split-history-view`) on top of `main @ 2c7c30d` (PRs #1–#15, #18 merged)**
  - Merged on `main`: PR #12 (`f0253bb` — 100% green Tier 4 on iOS 26 with full 4-tab `.contrast` audits + 36-pair WCAG gate), PR #13 (`5368bf8` — hardened hooks, `FOUNDER_DECISIONS.md`, 2026–2027 compliance docs), PR #14 (`714a4c8` — `ADR-020` pre-migration SQLite snapshots, `25 MB` import cap, `"Last backup"` status, fuzz & 3-year scale tests), PR #15 (`498af78` — `docs/TASK_BOARD.md`, multi-account coordination & PII session rules), and PR #18 (`2c7c30d` — `ADR-021` sleep-safe monotonic active timers, `v2 -> v3` migration, `81/81` Linux core tests, and `$0.00` `scripts/setup-linux-swift.sh`).
  - Phase 3E (PR #17, Account A): decomposed `HistoryView.swift` (`1,484` lines) into `10` cohesive `<= 246`-line SwiftUI files (`17` Swift files >400 lines remaining).
  - **All PR #14 and PR #18 locks are now cleared:** `UtilitySheets.swift` (`1,521` lines) is unlocked and ready for **Phase 3F** (`refactor/split-utility-sheets`).
  - **CI Infrastructure Blocker:** `BLOCKED: GitHub Actions monthly quota / $0.00 spending limit exhausted` on remote runners (local `$0.00` Linux Swift 6.3.2 verification via `./scripts/setup-linux-swift.sh` + `./scripts/check.sh` + Founder admin bypass temporarily used).
- **Pre-Audit Safety Tag:** `v0.9.0-pre-audit` (`9b9c5ac`, pushed to `origin`)
- **Active GitHub Governance:** `Protect main (Solo GitHub Flow)` Ruleset active (`id: 27902161` — Require PR with 0 approvals, linear history, Squash & Merge only, auto-delete branches, block force pushes/deletions, strict required status checks on Tiers 1–3; Founder admin bypass temporarily used while Actions quota is exhausted).
- **Toolchain Baseline:** Swift `6.0` language mode (`SWIFT_STRICT_CONCURRENCY = complete`, Linux ARM64/x86_64 Swift `6.3.2` via `scripts/setup-linux-swift.sh`), `iOS 17.0+` deployment target, Xcode `26.6` on `macos-26` (iOS 26 SDK mandatory since April 28, 2026), XcodeGen single source of truth (`ios/project.yml`); manual `.github/workflows/xcode27-readiness.yml` ready ahead of April 2027.

## Verified Codebase Metrics (2026-11-24)

- **Swift footprint:** `127` Swift files under `ios/` across 5 modular `LittleRhythmCore` targets + `LittleRhythmApp` + `LittleRhythmWidgets` + `LittleRhythmUITests` (`17` legacy files >400 lines remaining from initial `21` in [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md)).
- **Automated tests on `main`:** `81/81` Linux `LittleRhythmCore` Swift Testing `@Test` cases (including `ADR-021` monotonic timer & `v2 -> v3` migration tests, `ADR-020` fuzz/property/3-year scale tests) + `41/41` `LittleRhythmCoreCLIHarness` checks + 4-tab live `.contrast` `LittleRhythmAppUITests` + `11/11` `LittleRhythmVisualQATests` verified on `macos-26` (`d321f02`, `Run 45285522593`; `e5ac5fb`, `Run 45282994136`).
- **Production hygiene:** `0` `print`/`debugPrint`/`dump` calls, `0` `swiftlint:disable` directives, **`0` production force-unwrap/`try!` hits**, `import SQLite3` confined strictly to `RhythmStorage/SQLiteEventStore*.swift`, `LittleRhythmWidgets` links ONLY `RhythmSharedBridge`.
- **Localization, contrast & compliance:** `282/282` `Localizable.xcstrings` bilingual (`sr-Latn` Ekavica + `en`) keys clean; `36/36` Day & Night WCAG 2.1 contrast pairs + Widget palette parity enforced in Tier 1 (`scripts/lint-copy.py`; Day `secondaryText` `#3B4D49` at `8.66:1` solid on cards); `ios/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, empty collected types, `CA92.1` + `C617.1`); `ios/LittleRhythmApp/Info.plist` sets `ITSAppUsesNonExemptEncryption = NO`.
- **Legacy web prototype:** Quarantined intact under `legacy-web/` via `git mv` (`15,409` LOC), excluded by `.antigravityignore`, `.agents/hooks.json`, `cliff.toml`, and `scripts/check-docs-drift.py`.

## Hardening & Audit Roadmap Status

| Phase | Scope | Status | Blocker / Notes |
|---|---|---|---|
| **Phase 0 (Step 1)** | Tag `v0.9.0-pre-audit`, quarantine `legacy-web/`, install root `AGENTS.md`, flat `.agents/rules/*.md`, `.agents/hooks.json`, `.agents/skills/*`, `docs/{PROJECT_STATE,HANDOFF}.md`, add `ITSAppUsesNonExemptEncryption = NO`, activate GitHub `main` Ruleset | **Merged (PR #1)** | `bc143df` on `main`. |
| **Phase 1 (Step 2)** | Add strict linters, unified `scripts/check.sh`, `scripts/check-docs-drift.py`, `docs/{AUDIT_BASELINE,TECH_DEBT}.md`, optional `Local.xcconfig`, 4-tier 2026 CI (`ubuntu-slim`, `ubuntu-24.04-arm`, `macos-26`) + manual `xcode27-readiness.yml`, wire strict required status checks | **Merged (PR #2)** | `ba705e6` on `main`. |
| **Phase 2A** | Eliminate all `6` production force-unwrap/`try!` hits, fix `'Pregledi'` UI test race, add `DSTTransitionTests` & `BackupRestoreRollbackTests` (`+10` `@Test` cases) | **Merged (PR #3)** | `1ab9520` on `main` (83/83 core tests PASS on `macos-26`, strict lint/format 0 violations). |
| **Phase 2B** | Modularize `LittleRhythmCore` into 5 scoped SPM targets (`ADR-018`), lock `LittleRhythmWidgets` to `RhythmSharedBridge` only (zero SQLite3), enable Linux ARM64 `swift test` in Tier 2 (`$0.005/min`) | **Merged (PR #4)** | `da68123` on `main`. |
| **Phase 3 (3A–3E + Stabilization)** | Split `21` Swift files >400 lines (one feature per PR) + `outskirts scan --strict` dead-code pass + migrate `.xcodeproj` to gitignored XcodeGen (`ADR-019`) + harden governance/backup/timers/a11y | **3A–3E + PRs #9–#15, #17, #18 Merged/Merging** | **`17` files >400 lines left.** 3A–3E split `SQLiteEventStore`, migrated to XcodeGen, split `NurseryTheme`, `CaptureSheets`, and `HistoryView` (`1,484` -> 10 files `<= 246` lines). PRs #12–#15 & #18 (`2c7c30d`) merged. Next: **Phase 3F `UtilitySheets.swift` (`1,521` lines, unlocked)**. |
| **Phase 4** | Promote `./scripts/check.sh --all` blocking across entire `ios/` tree, physical iPhone 3 a.m. validation (`ios/QA_DEVICE_RUNBOOK.md`), detached Console.app zero-`0xdead10cc` check, 3 human sign-offs, Regulated Medical Device = `No`, TestFlight beta | **Queued (`BLOCKED`)** | `BLOCKED: needs Mac/device` for hardware QA + human clinical/language sign-offs + Founder decisions in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md). |

## Active Architectural & Multi-Account Invariants (`ADR-001` .. `ADR-021`)

- **Zero third-party SDKs**; zero outbound network calls; Apple `"Data Not Collected"`.
- **Primary SQLite DB (`ADR-004`, `ADR-017`, `ADR-020`, `ADR-021`):** Private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`, WAL-safe pre-migration snapshots, schema v3 monotonic active timers). Never move SQLite into an App Group container.
- **Widgets & Lock Screen:** Home Widgets read ONLY sanitized `< 4 KB` `WidgetProjection.json` (`FileProtectionType.completeUntilFirstUserAuthentication`). Lock Screen Live Activity write intents enforce `.requiresAuthentication` and native `Text(timerInterval:)`.
- **Private `Nega i terapija`:** Excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
- **Export Compliance & Privacy Manifest:** `ITSAppUsesNonExemptEncryption = NO` in `ios/LittleRhythmApp/Info.plist`; `PrivacyInfo.xcprivacy` declares only active codes (`CA92.1`, `C617.1`).
- **3-Account Coordination & Session PII Hygiene:** Before any edit, read [`docs/TASK_BOARD.md`](TASK_BOARD.md) and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, check `gh pr list --state open`, stop on claimed/locked paths, treat `ios/CHANGELOG.md` `[Unreleased]` as append-only, include `Account: A|B|C` in every commit body, and never paste parent emails, baby-name screenshots, or decrypted backups into any agent session.
- **Product Owner Communication:** Match whichever language the Product Owner writes in (English or Serbian `sr-Latn`, Ekavica), keep explanations practical and jargon-light, and always end every stop/checkpoint with interactive questions including a `(Recommended)` option (unless explicitly instructed to run autonomously).
