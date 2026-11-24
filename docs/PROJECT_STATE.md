# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> **Human Compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) remains the Product Owner's single strategic dashboard.
> **Live PR & Lock Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Session Baton:** [`docs/HANDOFF.md`](HANDOFF.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md)

- **Last Updated (UTC):** `2026-11-24`
- **Current Release Target:** `v1.0.0` (Merge `feat/monotonic-active-timer` -> Physical iPhone 3–5 night dark-room validation -> Phase 3E `UtilitySheets.swift` split -> Closed TestFlight pilot with 10–30 families in Serbia -> App Store v1.0)
- **Current Engineering Phase:** **Final v1.0 Reliability Upgrade Complete (`feat/monotonic-active-timer`, `ADR-021`) on `main @ 498af78` (PRs #1–#15 merged)**
  - Merged on `main`: PR #12 (`f0253bb` — 100% green Tier 4 live `.contrast` audits + 36-pair WCAG gate), PR #13 (`5368bf8` — hardened hooks, `FOUNDER_DECISIONS.md`, compliance docs), PR #14 (`714a4c8` — `ADR-020` WAL-safe pre-migration snapshots, `25 MB` import cap, `"Last backup"` status, fuzz/scale tests), PR #15 (`498af78` — `docs/TASK_BOARD.md`, multi-account & PII session rules).
  - Ready to merge: **`feat/monotonic-active-timer`** (Account B — `ADR-021` sleep-safe monotonic active Sleep & Breastfeeding timers using `CLOCK_MONOTONIC_RAW` / `CLOCK_BOOTTIME` + boot-session UUID, atomic SQLite `v2 -> v3` migration with automatic `pre-v2.bak` snapshot, reboot/legacy fallback, wall-clock jump & EU/US DST tests, plus `$0.00` local Linux Swift 6.3.2 setup via `scripts/setup-linux-swift.sh`).
  - Next queued code PR: **Phase 3E (`UtilitySheets.swift` split, Account A)** — unlocked once `feat/monotonic-active-timer` merges.
  - **CI Infrastructure Blocker:** `BLOCKED: GitHub Actions monthly quota / $0.00 spending limit exhausted` — mitigated locally at `$0.00` via `./scripts/setup-linux-swift.sh` + `./scripts/check.sh` (live Linux `swift-format --strict` + `81/81` `LittleRhythmCore` tests).
- **Pre-Audit Safety Tag:** `v0.9.0-pre-audit` (`9b9c5ac`, pushed to `origin`)
- **Active GitHub Governance:** `Protect main (Solo GitHub Flow)` Ruleset active (`id: 27902161` — Require PR with 0 approvals, linear history, Squash & Merge only, auto-delete branches, block force pushes/deletions, strict required status checks on Tiers 1–3; Founder admin bypass temporarily used while Actions quota is exhausted).
- **Toolchain Baseline:** Swift `6.0` language mode (`SWIFT_STRICT_CONCURRENCY = complete`, Linux toolchain `6.3.2` installed locally via `scripts/setup-linux-swift.sh`), `iOS 17.0+` deployment target, Xcode `26.6` on `macos-26` (iOS 26 SDK mandatory since April 28, 2026), XcodeGen single source of truth (`ios/project.yml`); manual `.github/workflows/xcode27-readiness.yml` ready ahead of April 2027.

## Verified Codebase Metrics (`feat/monotonic-active-timer` over `498af78`, 2026-11-24)

- **Swift footprint:** `121` Swift files under `ios/` across 5 modular `LittleRhythmCore` targets + `LittleRhythmApp` + `LittleRhythmWidgets` + `LittleRhythmUITests` (`18` legacy files >400 lines remaining from initial `21` in [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md); all 4 new Swift files in `ADR-021` are `<= 289` lines).
- **Automated tests:** **`81/81` Swift Testing `@Test` cases in 13 suites PASS live on Linux Swift `6.3.2`** (`RhythmDomain`, `RhythmContent`, `RhythmSharedBridge`, `RhythmStorage`, incl. `MonotonicActiveTimerTests` & `SQLiteV2ToV3MigrationTests`); macOS-only `RhythmBackup` (`CryptoKit`/`CommonCrypto`) + `LittleRhythmCoreCLIHarness` + `xcodebuild` `BLOCKED (needs Mac/device)` while GitHub Actions is at `$0.00`.
- **Production hygiene:** `0` `print`/`debugPrint`/`dump` calls, `0` `swiftlint:disable` directives, **`0` production force-unwrap/`try!` hits**, `import SQLite3` confined strictly to `RhythmStorage/SQLiteEventStore*.swift`, `LittleRhythmWidgets` links ONLY `RhythmSharedBridge`.
- **Localization, contrast & compliance:** `282/282` `Localizable.xcstrings` bilingual (`sr-Latn` Ekavica + `en`) keys clean; `36/36` Day & Night WCAG 2.1 contrast pairs + Widget palette parity enforced (`scripts/lint-copy.py`); `ios/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, empty collected types, `CA92.1` + `C617.1`); `ios/LittleRhythmApp/Info.plist` sets `ITSAppUsesNonExemptEncryption = NO`.
- **Legacy web prototype:** Quarantined intact under `legacy-web/` via `git mv` (`15,409` LOC), excluded by `.antigravityignore`, `.agents/hooks.json`, `cliff.toml`, and `scripts/check-docs-drift.py`.

## Hardening & Audit Roadmap Status

| Phase | Scope | Status | Blocker / Notes |
|---|---|---|---|
| **Phase 0 (Step 1)** | Tag `v0.9.0-pre-audit`, quarantine `legacy-web/`, install root `AGENTS.md`, flat `.agents/rules/*.md`, `.agents/hooks.json`, `.agents/skills/*`, `docs/{PROJECT_STATE,HANDOFF}.md`, add `ITSAppUsesNonExemptEncryption = NO`, activate GitHub `main` Ruleset | **Merged (PR #1)** | `bc143df` on `main`. |
| **Phase 1 (Step 2)** | Add strict linters, unified `scripts/check.sh`, `scripts/check-docs-drift.py`, `docs/{AUDIT_BASELINE,TECH_DEBT}.md`, optional `Local.xcconfig`, 4-tier 2026 CI + manual `xcode27-readiness.yml`, wire strict required status checks | **Merged (PR #2)** | `ba705e6` on `main`. |
| **Phase 2A** | Eliminate all `6` production force-unwrap/`try!` hits, fix `'Pregledi'` UI test race, add `DSTTransitionTests` & `BackupRestoreRollbackTests` | **Merged (PR #3)** | `1ab9520` on `main`. |
| **Phase 2B** | Modularize `LittleRhythmCore` into 5 scoped SPM targets (`ADR-018`), lock `LittleRhythmWidgets` to `RhythmSharedBridge` only (zero SQLite3), enable Linux ARM64 `swift test` in Tier 2 | **Merged (PR #4)** | `da68123` on `main`. |
| **Phase 3 (3A–3D + v1.0 Reliability)** | Split `21` Swift files >400 lines (one feature per PR) + XcodeGen (`ADR-019`) + a11y/WCAG (`PR #12`) + governance (`PR #13`, `PR #15`) + backup/snapshot safety (`ADR-020`, `PR #14`) + monotonic active timers (`ADR-021`) | **PRs #5–#15 Merged; `ADR-021` Ready to Merge; Phase 3E Next** | `18` files >400 lines left. Next code PR: **Phase 3E (`UtilitySheets.swift` split, Account A)**. |
| **Phase 4** | Promote `./scripts/check.sh --all` blocking across entire `ios/` tree, physical iPhone 3–5 night dark-room validation (`ios/QA_DEVICE_RUNBOOK.md`), detached Console.app zero-`0xdead10cc` check, 3 human sign-offs, Regulated Medical Device = `No`, TestFlight beta | **Ready for Hardware QA** | `BLOCKED (needs Mac/device)` for USB iPhone build + hardware QA + Founder decisions in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md). |

## Active Architectural & Multi-Account Invariants (`ADR-001` .. `ADR-021`)

- **Zero third-party SDKs**; zero outbound network calls; Apple `"Data Not Collected"`.
- **Primary SQLite DB (`ADR-004`, `ADR-017`, `ADR-020`, `ADR-021`):** Private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`, schema `v3`, automatic WAL-safe `pre-v<N>.bak` snapshots before migrations). Never move SQLite into an App Group container.
- **Sleep-Safe Active Timers (`ADR-021`):** Active Sleep and Breastfeeding timers use `CLOCK_MONOTONIC_RAW` / `CLOCK_BOOTTIME` paired with an anonymous kernel boot-session UUID, falling back cleanly to `startedAtUtc` / `lastResumedAtUtc` across device reboots or legacy drafts.
- **Widgets & Lock Screen:** Home Widgets read ONLY sanitized `< 4 KB` `WidgetProjection.json` (`FileProtectionType.completeUntilFirstUserAuthentication`). Lock Screen Live Activity write intents enforce `.requiresAuthentication` and native `Text(timerInterval:)`.
- **Private `Nega i terapija`:** Excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
- **Export Compliance & Privacy Manifest:** `ITSAppUsesNonExemptEncryption = NO` in `ios/LittleRhythmApp/Info.plist`; `PrivacyInfo.xcprivacy` declares only active codes (`CA92.1`, `C617.1`).
- **3-Account Coordination & Session PII Hygiene:** Before any edit, read [`docs/TASK_BOARD.md`](TASK_BOARD.md) and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, check `gh pr list --state open`, stop on claimed/locked paths, treat `ios/CHANGELOG.md` `[Unreleased]` as append-only, include `Account: A|B|C` in every commit body, and never paste parent emails, baby-name screenshots, or decrypted backups into any agent session.
