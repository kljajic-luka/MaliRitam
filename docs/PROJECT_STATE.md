# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> **Human Compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) remains the Product Owner's single strategic dashboard. This file tracks technical audit phases, verified metrics, and toolchain baselines for AI sessions rotating across Google AI Pro Accounts A, B, and C.

- **Last Updated (UTC):** `2026-11-24`
- **Current Release Target:** `v1.0.0` (Internal iPhone 3 a.m. validation -> Closed TestFlight pilot with 10–30 families in Serbia -> App Store v1.0)
- **Current Engineering Phase:** **Tier 4 100% Green on iOS 26 with Full 4-Tab Contrast Audits (PR #12 rebased onto `main @ 5368bf8` after PR #13 merge)** — Copilot thread resolved (`AccessibilityAuditSupport.swift` excludes nav/tab chrome and restricts contrast exemption to `ScrollView` content obscured by chrome / iOS 26 `44 pt` `UIScrollEdgeEffect` strip), all 4 tabs (`Početna`, `Ritam`, `Nauka`, `Zapisi`) + `FeedCaptureSheet` + 11/11 Visual QA green (`d321f02`), and 36-pair deterministic Day & Night WCAG 2.1 gate in Tier 1 (`18` Swift files >400 lines remaining); Next: replenish GitHub Actions billing/quota -> re-run PR #12 CI -> Squash & Merge PR #12 -> Phase 3E (`UtilitySheets.swift` split)
- **Pre-Audit Safety Tag:** `v0.9.0-pre-audit` (`9b9c5ac`, pushed to `origin`)
- **Active GitHub Governance:** `Protect main (Solo GitHub Flow)` Ruleset active (`id: 27902161` — Require PR with 0 approvals, linear history, Squash & Merge only, auto-delete branches, block force pushes/deletions, strict required status checks on Tiers 1–3).
- **Toolchain Baseline:** Swift `6.0` language mode (`SWIFT_STRICT_CONCURRENCY = complete`, Tier 2 Linux ARM64 toolchain `6.3.2`), `iOS 17.0+` deployment target, Xcode `26.6` on `macos-26` (iOS 26 SDK mandatory since April 28, 2026), XcodeGen single source of truth (`ios/project.yml`); manual `.github/workflows/xcode27-readiness.yml` ready ahead of April 2027.

## Verified Codebase Metrics (2026-11-24)

- **Swift footprint:** `110` Swift files under `ios/` across 5 modular `LittleRhythmCore` targets + `LittleRhythmApp` + `LittleRhythmWidgets` + `LittleRhythmUITests` (`18` legacy files >400 lines remaining from initial `21` in [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md)).
- **Production hygiene:** `0` `print`/`debugPrint`/`dump` calls, `0` `swiftlint:disable` directives, **`0` production force-unwrap/`try!` hits**, `import SQLite3` confined strictly to `RhythmStorage/SQLiteEventStore*.swift`, `LittleRhythmWidgets` links ONLY `RhythmSharedBridge`.
- **Localization, contrast & compliance:** `278/278` `Localizable.xcstrings` bilingual (`sr-Latn` Ekavica + `en`) keys clean; `36/36` Day & Night WCAG 2.1 contrast pairs + Widget palette parity enforced in Tier 1 (`scripts/lint-copy.py`; Day `secondaryText` `#3B4D49` at `8.66:1` solid on cards); `ios/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, empty collected types, `CA92.1` + `C617.1`); `ios/LittleRhythmApp/Info.plist` sets `ITSAppUsesNonExemptEncryption = NO`.
- **Legacy web prototype:** Quarantined intact under `legacy-web/` via `git mv` (`15,409` LOC), excluded by `.antigravityignore`, `.agents/hooks.json`, `cliff.toml`, and `scripts/check-docs-drift.py`.

## Hardening & Audit Roadmap Status

| Phase | Scope | Status | Blocker / Notes |
|---|---|---|---|
| **Phase 0 (Step 1)** | Tag `v0.9.0-pre-audit`, quarantine `legacy-web/`, install root `AGENTS.md`, flat `.agents/rules/*.md`, `.agents/hooks.json`, `.agents/skills/*`, `docs/{PROJECT_STATE,HANDOFF}.md`, add `ITSAppUsesNonExemptEncryption = NO`, activate GitHub `main` Ruleset | **Merged (PR #1)** | `bc143df` on `main`. |
| **Phase 1 (Step 2)** | Add strict linters, unified `scripts/check.sh`, `scripts/check-docs-drift.py`, `docs/{AUDIT_BASELINE,TECH_DEBT}.md`, optional `Local.xcconfig`, 4-tier 2026 CI (`ubuntu-slim`, `ubuntu-24.04-arm`, `macos-26`) + manual `xcode27-readiness.yml`, wire strict required status checks | **Merged (PR #2)** | `ba705e6` on `main`. |
| **Phase 2A** | Eliminate all `6` production force-unwrap/`try!` hits, fix `'Pregledi'` UI test race, add `DSTTransitionTests` & `BackupRestoreRollbackTests` (`+10` `@Test` cases) | **Merged (PR #3)** | `1ab9520` on `main` (83/83 core tests PASS on `macos-26`, strict lint/format 0 violations). |
| **Phase 2B** | Modularize `LittleRhythmCore` into 5 scoped SPM targets (`ADR-018`), lock `LittleRhythmWidgets` to `RhythmSharedBridge` only (zero SQLite3), enable Linux ARM64 `swift test` in Tier 2 (`$0.005/min`) | **Merged (PR #4)** | `da68123` on `main` (Tier 1: 14s, Tier 2 Linux ARM64 `swift test`: 1m 15s, Tier 3 `macos-26`: 2m 59s). |
| **Phase 3** | Split `21` Swift files >400 lines (one feature per PR) + `outskirts scan --strict` dead-code pass + migrate `.xcodeproj` to gitignored XcodeGen | **In Progress (3A–3D + PRs #9–#11, #13 Merged; PR #12 Rebased onto `5368bf8`)** | 3A–3D split `SQLiteEventStore`, migrated to XcodeGen (`ADR-019`), split `NurseryTheme` & `CaptureSheets`, bumped Tier 2 Swift to `6.3.2`; PR #13 (`5368bf8`) merged; PR #12 resolved Copilot's contrast thread and passed Tiers 1–4 @ `d321f02` (`18` files >400 lines left; rebased CI waiting on GitHub Actions billing/quota reset; next: Phase 3E `UtilitySheets.swift`). |
| **Phase 4** | Promote `./scripts/check.sh --all` blocking across entire `ios/` tree, physical iPhone 3 a.m. validation (`ios/QA_DEVICE_RUNBOOK.md`), detached Console.app zero-`0xdead10cc` check, 3 human sign-offs, Regulated Medical Device = `No`, TestFlight beta | **Queued** | Requires physical iPhone + human clinical/language sign-offs. |

## Active Architectural Invariants (`ADR-001` .. `ADR-019`)

- **Zero third-party SDKs**; zero outbound network calls; Apple `"Data Not Collected"`.
- **Primary SQLite DB (`ADR-004`, `ADR-017`):** Private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Never move SQLite into an App Group container.
- **Widgets & Lock Screen:** Home Widgets read ONLY sanitized `< 4 KB` `WidgetProjection.json` (`FileProtectionType.completeUntilFirstUserAuthentication`). Lock Screen Live Activity write intents enforce `.requiresAuthentication` and native `Text(timerInterval:)`.
- **Private `Nega i terapija`:** Excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
- **Export Compliance & Privacy Manifest:** `ITSAppUsesNonExemptEncryption = NO` in `ios/LittleRhythmApp/Info.plist`; `PrivacyInfo.xcprivacy` declares only active codes (`CA92.1`, `C617.1`).
- **Product Owner Communication:** Match whichever language the Product Owner writes in (English or Serbian `sr-Latn`, Ekavica), keep explanations practical and jargon-light, and always end every stop/checkpoint with interactive questions including a `(Recommended)` option.
