# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> **Human Compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) remains the Product Owner's single strategic dashboard.
> **Live PR & Lock Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Session Baton:** [`docs/HANDOFF.md`](HANDOFF.md)

- **Last Updated (UTC):** `2026-11-23`
- **Current Release Target:** `v1.0.0` (Merge open PRs #12–#15 -> Physical iPhone 3 a.m. validation -> Closed TestFlight pilot with 10–30 families in Serbia -> App Store v1.0)
- **Current Engineering Phase:** **Phase 3D Complete on `main` (`2d3eca6`, PRs #1–#11 merged) + 4 PRs in flight**
  - On `main`: `CaptureSheets.swift` split (`1,387` -> `8` `<= 287`-line files), Tier 2 Linux Swift `6.3.2`, Liquid Glass Cancel + `.large` default detent + `FeedCaptureSheet` `Large -> AX5` audit 100% PASS on iOS 26 (`18` files >400 lines remaining).
  - Open PRs awaiting Founder merge: **PR #12** (Account A — `navBarMaxY` top-bar contrast bound, `#3B4D49` Day `secondaryText`, WCAG contrast linter), **PR #13** (Account C — agent/git hooks, `--quiet` check mode, `docs/FOUNDER_DECISIONS.md`, 2026–2027 compliance docs), **PR #14** (Account B — `ADR-020` pre-migration SQLite snapshots, `25 MB` import cap, `"Last backup"` timestamp, resilience tests), and **PR #15** (Account C — `TASK_BOARD.md` + coordination/PII rules + docs sync).
  - **Active Lock:** `UtilitySheets.swift`, `AppStore.swift`, `Models.swift`, and `BackupImportSheets.swift` are locked until **PR #14 merges** (`Phase 3E` is `BLOCKED: waiting for PR #14 to merge to main`).
- **Pre-Audit Safety Tag:** `v0.9.0-pre-audit` (`5d5b0db`, pushed to `origin`)
- **Active GitHub Governance:** `Protect main (Solo GitHub Flow)` Ruleset active (`id: 27902161` — Require PR with 0 approvals, linear history, Squash & Merge only, auto-delete branches, block force pushes/deletions, strict required status checks on Tiers 1–3).
- **Toolchain Baseline:** Swift `6.0` language mode (`SWIFT_STRICT_CONCURRENCY = complete`, Tier 2 Linux ARM64 toolchain `6.3.2`), `iOS 17.0+` deployment target, Xcode `26.6` on `macos-26` (iOS 26 SDK mandatory since April 28, 2026), XcodeGen single source of truth (`ios/project.yml`); manual `.github/workflows/xcode27-readiness.yml` ready ahead of April 2027.

## Verified Codebase Metrics (`main @ 2d3eca6`, 2026-11-23)

- **Swift footprint:** `109` Swift files under `ios/` across 5 modular `LittleRhythmCore` targets + `LittleRhythmApp` + `LittleRhythmWidgets` + `LittleRhythmUITests` (`18` legacy files >400 lines remaining from initial `21` in [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md)).
- **Automated tests on `main`:** `83/83` Swift Testing `@Test` cases + `41/41` `LittleRhythmCoreCLIHarness` checks verified on `macos-26` (with additional fuzz/property/3-year scale tests pending in PR #14).
- **Production hygiene:** `0` `print`/`debugPrint`/`dump` calls, `0` `swiftlint:disable` directives, **`0` production force-unwrap/`try!` hits**, `import SQLite3` confined strictly to `RhythmStorage/SQLiteEventStore*.swift`, `LittleRhythmWidgets` links ONLY `RhythmSharedBridge`.
- **Localization & compliance:** `278/278` `Localizable.xcstrings` bilingual (`sr-Latn` Ekavica + `en`) keys clean on `main` (`282/282` in PR #14); `ios/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, empty collected types, `CA92.1` + `C617.1`); `ios/LittleRhythmApp/Info.plist` sets `ITSAppUsesNonExemptEncryption = NO`.
- **Legacy web prototype:** Quarantined intact under `legacy-web/` via `git mv` (`15,409` LOC), excluded by `.antigravityignore`, `.agents/hooks.json`, `cliff.toml`, and `scripts/check-docs-drift.py`.

## Hardening & Audit Roadmap Status

| Phase | Scope | Status | Blocker / Notes |
|---|---|---|---|
| **Phase 0 (Step 1)** | Tag `v0.9.0-pre-audit`, quarantine `legacy-web/`, install root `AGENTS.md`, flat `.agents/rules/*.md`, `.agents/hooks.json`, `.agents/skills/*`, `docs/{PROJECT_STATE,HANDOFF}.md`, add `ITSAppUsesNonExemptEncryption = NO`, activate GitHub `main` Ruleset | **Merged (PR #1)** | `bc143df` on `main`. |
| **Phase 1 (Step 2)** | Add strict linters, unified `scripts/check.sh`, `scripts/check-docs-drift.py`, `docs/{AUDIT_BASELINE,TECH_DEBT}.md`, optional `Local.xcconfig`, 4-tier 2026 CI (`ubuntu-slim`, `ubuntu-24.04-arm`, `macos-26`) + manual `xcode27-readiness.yml`, wire strict required status checks | **Merged (PR #2)** | `ba705e6` on `main`. |
| **Phase 2A** | Eliminate all `6` production force-unwrap/`try!` hits, fix `'Pregledi'` UI test race, add `DSTTransitionTests` & `BackupRestoreRollbackTests` (`+10` `@Test` cases) | **Merged (PR #3)** | `1ab9520` on `main` (83/83 core tests PASS on `macos-26`, strict lint/format 0 violations). |
| **Phase 2B** | Modularize `LittleRhythmCore` into 5 scoped SPM targets (`ADR-018`), lock `LittleRhythmWidgets` to `RhythmSharedBridge` only (zero SQLite3), enable Linux ARM64 `swift test` in Tier 2 (`$0.005/min`) | **Merged (PR #4)** | `da68123` on `main`. |
| **Phase 3 (3A–3D + Stabilization)** | Split `21` Swift files >400 lines (one feature per PR) + `outskirts scan --strict` dead-code pass + migrate `.xcodeproj` to gitignored XcodeGen (`ADR-019`) + harden governance/backup/a11y | **3A–3D + PRs #9–#11 Merged (`2d3eca6`); PRs #12–#15 Open** | `18` files >400 lines left. Open PRs #12 (Account A UI/a11y), #13 (Account C gov/CI/compliance), #14 (Account B `ADR-020` backup safety), #15 (Account C `TASK_BOARD` + rules). **Phase 3E (`UtilitySheets.swift`) `BLOCKED: waiting for PR #14 to merge`.** |
| **Phase 4** | Promote `./scripts/check.sh --all` blocking across entire `ios/` tree, physical iPhone 3 a.m. validation (`ios/QA_DEVICE_RUNBOOK.md`), detached Console.app zero-`0xdead10cc` check, 3 human sign-offs, Regulated Medical Device = `No`, TestFlight beta | **Queued (`BLOCKED`)** | `BLOCKED: needs Mac/device` for hardware QA + human clinical/language sign-offs + Founder decisions in `docs/FOUNDER_DECISIONS.md` (PR #13). |

## Active Architectural & Multi-Account Invariants (`ADR-001` .. `ADR-019`, `ADR-020` pending in PR #14)

- **Zero third-party SDKs**; zero outbound network calls; Apple `"Data Not Collected"`.
- **Primary SQLite DB (`ADR-004`, `ADR-017`):** Private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Never move SQLite into an App Group container.
- **Widgets & Lock Screen:** Home Widgets read ONLY sanitized `< 4 KB` `WidgetProjection.json` (`FileProtectionType.completeUntilFirstUserAuthentication`). Lock Screen Live Activity write intents enforce `.requiresAuthentication` and native `Text(timerInterval:)`.
- **Private `Nega i terapija`:** Excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
- **Export Compliance & Privacy Manifest:** `ITSAppUsesNonExemptEncryption = NO` in `ios/LittleRhythmApp/Info.plist`; `PrivacyInfo.xcprivacy` declares only active codes (`CA92.1`, `C617.1`).
- **3-Account Coordination & Session PII Hygiene:** Before any edit, read [`docs/TASK_BOARD.md`](TASK_BOARD.md) and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, check `gh pr list --state open`, stop on claimed/locked paths, treat `ios/CHANGELOG.md` `[Unreleased]` as append-only, include `Account: A|B|C` in every commit body, and never paste parent emails, baby-name screenshots, or decrypted backups into any agent session.
- **Product Owner Communication:** Match whichever language the Product Owner writes in (English or Serbian `sr-Latn`, Ekavica), keep explanations practical and jargon-light, and always end every stop/checkpoint with interactive questions including a `(Recommended)` option (unless explicitly instructed to run autonomously).
