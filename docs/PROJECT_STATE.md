# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> **Human Compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) remains the Product Owner's single strategic dashboard. This file tracks technical audit phases, verified metrics, and toolchain baselines for AI sessions rotating across Google AI Pro Accounts A, B, and C.

- **Last Updated (UTC):** `2026-11-23`
- **Current Release Target:** `v1.0.0` (Internal iPhone 3 a.m. validation -> Closed TestFlight pilot with 10–30 families in Serbia -> App Store v1.0)
- **Current Engineering Phase:** **Phase 2A Complete** (0 Production Force Unwraps, Pregledi UI Test Fix, DST & On-Disk Backup Rollback Tests) -> Next: **Phase 2B** (Modularize `LittleRhythmCore` into 5 Scoped Targets)
- **Pre-Audit Safety Tag:** `v0.9.0-pre-audit` (`9b9c5ac`, pushed to `origin`)
- **Active GitHub Governance:** `Protect main (Solo GitHub Flow)` Ruleset active (`id: 27902161` — Require PR with 0 approvals, linear history, Squash & Merge only, auto-delete branches, block force pushes/deletions, strict required status checks on Tiers 1–3).
- **Toolchain Baseline:** Swift `6.0` (`SWIFT_STRICT_CONCURRENCY = complete`), `iOS 17.0+` deployment target, Xcode `26.6` on `macos-26` (iOS 26 SDK mandatory since April 28, 2026); manual `.github/workflows/xcode27-readiness.yml` ready ahead of April 2027.

## Verified Codebase Metrics (2026-11-23)

- **Swift footprint:** `75` Swift files under `ios/` (`21` legacy files >400 lines tracked in [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md); all new Phase 2A files strictly `<= 300` lines).
- **Production hygiene:** `0` `print`/`debugPrint`/`dump` calls, `0` `swiftlint:disable` directives, **`0` production force-unwrap/`try!` hits**, `import SQLite3` confined strictly to `SQLiteEventStore.swift` (+ test fixtures).
- **Localization & compliance:** `278/278` `Localizable.xcstrings` bilingual (`sr-Latn` Ekavica + `en`) keys clean; `ios/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, empty collected types, `CA92.1` + `C617.1`); `ios/LittleRhythmApp/Info.plist` sets `ITSAppUsesNonExemptEncryption = NO`.
- **Legacy web prototype:** Quarantined intact under `legacy-web/` via `git mv` (`15,409` LOC), excluded by `.antigravityignore`, `.agents/hooks.json`, `cliff.toml`, and `scripts/check-docs-drift.py`.

## Hardening & Audit Roadmap Status

| Phase | Scope | Status | Blocker / Notes |
|---|---|---|---|
| **Phase 0 (Step 1)** | Tag `v0.9.0-pre-audit`, quarantine `legacy-web/`, install root `AGENTS.md`, flat `.agents/rules/*.md`, `.agents/hooks.json`, `.agents/skills/*`, `docs/{PROJECT_STATE,HANDOFF}.md`, add `ITSAppUsesNonExemptEncryption = NO`, activate GitHub `main` Ruleset | **Merged (PR #1)** | `bc143df` on `main`. |
| **Phase 1 (Step 2)** | Add strict linters, unified `scripts/check.sh`, `scripts/check-docs-drift.py`, `docs/{AUDIT_BASELINE,TECH_DEBT}.md`, optional `Local.xcconfig`, 4-tier 2026 CI (`ubuntu-slim`, `ubuntu-24.04-arm`, `macos-26`) + manual `xcode27-readiness.yml`, wire strict required status checks | **Merged (PR #2)** | `ba705e6` on `main` (Tier 1: 6s, Tier 2: 11s, Tier 3 `macos-26`: 2m54s). |
| **Phase 2A** | Eliminate all `6` production force-unwrap/`try!` hits (`InMemoryFallbackRepository` + tuple UUIDs), fix `'Pregledi'` UI test race, add `DSTTransitionTests` (23h/25h + leap day + TZ shift) & `BackupRestoreRollbackTests` (AAD tamper + future schema + on-disk rollback + widget purge) | **In PR (PR #3)** | Validated live by Tier 1 + Tier 2 (`swift-format --strict`) + Tier 3 (`macos-26` `swift test` + `swiftlint --strict`). |
| **Phase 2B** | Modularize `LittleRhythmCore` into 5 scoped SPM targets (`RhythmDomain`, `RhythmContent`, `RhythmSharedBridge`, `RhythmStorage` with `#if os(iOS)` guard, `RhythmBackup`) to move core/storage tests onto `ubuntu-24.04-arm` (`$0.005/min`) and compile-lock Widgets off SQLite | **Queued (Next)** | Execute after PR #3 merges cleanly. |
| **Phase 3** | Split `21` Swift files >400 lines (one feature per PR) + `outskirts scan --strict` dead-code pass + migrate `.xcodeproj` to gitignored XcodeGen | **Queued** | Do NOT refactor multiple large modules in one PR. |
| **Phase 4** | Promote `./scripts/check.sh --all` blocking across entire `ios/` tree, physical iPhone 3 a.m. validation (`ios/QA_DEVICE_RUNBOOK.md`), detached Console.app zero-`0xdead10cc` check, 3 human sign-offs, Regulated Medical Device = `No`, TestFlight beta | **Queued** | Requires physical iPhone + human clinical/language sign-offs. |

## Active Architectural Invariants (`ADR-001` .. `ADR-017`)

- **Zero third-party SDKs**; zero outbound network calls; Apple `"Data Not Collected"`.
- **Primary SQLite DB (`ADR-004`, `ADR-017`):** Private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Never move SQLite into an App Group container.
- **Widgets & Lock Screen:** Home Widgets read ONLY sanitized `< 4 KB` `WidgetProjection.json` (`FileProtectionType.completeUntilFirstUserAuthentication`). Lock Screen Live Activity write intents enforce `.requiresAuthentication` and native `Text(timerInterval:)`.
- **Private `Nega i terapija`:** Excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
- **Export Compliance & Privacy Manifest:** `ITSAppUsesNonExemptEncryption = NO` in `ios/LittleRhythmApp/Info.plist`; `PrivacyInfo.xcprivacy` declares only active codes (`CA92.1`, `C617.1`).
- **Product Owner Communication:** Match whichever language the Product Owner writes in (English or Serbian `sr-Latn`, Ekavica), keep explanations practical and jargon-light, and always end every stop/checkpoint with interactive questions including a `(Recommended)` option.
