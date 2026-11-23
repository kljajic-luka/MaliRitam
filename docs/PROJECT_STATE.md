# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> **Human Compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) remains the Product Owner's single strategic dashboard. This file tracks technical audit phases, verified metrics, and toolchain baselines for AI sessions rotating across Google AI Pro Accounts A, B, and C.

- **Last Updated (UTC):** `2026-11-23`
- **Current Release Target:** `v1.0.0` (Internal iPhone 3 a.m. validation -> Closed TestFlight pilot with 10–30 families in Serbia -> App Store v1.0)
- **Current Engineering Phase:** **Phase 1 Complete** (Linters, Unified `scripts/check.sh`, Drift Guard, Audit Baseline & 2026 Cost-Optimized CI) -> Next: **Phase 2** (Characterization Test Net & Modular `LittleRhythmCore` Targets)
- **Pre-Audit Safety Tag:** `v0.9.0-pre-audit` (`9b9c5ac`, pushed to `origin`)
- **Active GitHub Governance:** `Protect main (Solo GitHub Flow)` Ruleset active (`id: 27902161` — Require PR with 0 approvals, linear history, Squash & Merge only, auto-delete branches, block force pushes/deletions).
- **Toolchain Baseline:** Swift `6.0` (`SWIFT_STRICT_CONCURRENCY = complete`), `iOS 17.0+` deployment target, Xcode `26.6` on `macos-26` (iOS 26 SDK mandatory since April 28, 2026); manual `.github/workflows/xcode27-readiness.yml` ready ahead of April 2027.

## Verified Codebase Metrics (2026-11-23)

- **Swift footprint:** `71` Swift files / `30,588` total lines under `ios/` (`21` files >400 lines; `9` files 301–400 lines; largest: `SQLiteEventStore.swift` at `2,883` lines — full breakdown in [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md)).
- **Production hygiene:** `0` `print`/`debugPrint`/`dump` calls, `0` `swiftlint:disable` directives, `6` force-unwrap/`try!` hits (tracked in [`docs/TECH_DEBT.md`](TECH_DEBT.md)), `import SQLite3` confined strictly to `SQLiteEventStore.swift` (+ test fixtures).
- **Localization & compliance:** `278/278` `Localizable.xcstrings` bilingual (`sr-Latn` Ekavica + `en`) keys clean; `ios/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, empty collected types, `CA92.1` + `C617.1`); `ios/LittleRhythmApp/Info.plist` sets `ITSAppUsesNonExemptEncryption = NO`.
- **Legacy web prototype:** Quarantined intact under `legacy-web/` via `git mv` (`15,409` LOC), excluded by `.antigravityignore`, `.agents/hooks.json`, `cliff.toml`, and `scripts/check-docs-drift.py`.

## Hardening & Audit Roadmap Status

| Phase | Scope | Status | Blocker / Notes |
|---|---|---|---|
| **Phase 0 (Step 1)** | Tag `v0.9.0-pre-audit`, quarantine `legacy-web/`, install root `AGENTS.md`, flat `.agents/rules/*.md`, `.agents/hooks.json`, `.agents/skills/*`, `docs/{PROJECT_STATE,HANDOFF}.md`, add `ITSAppUsesNonExemptEncryption = NO`, activate GitHub `main` Ruleset | **Complete (PR #1 Green)** | PR #1 passed both Linux & macOS CI (`73+41` core tests + Release `ZERO_LEAKS` isolation). |
| **Phase 1 (Step 2)** | Add `ios/.swiftlint.yml`, `.swift-format`, `ios/.outskirts.yml`, `cliff.toml`, `scripts/{check.sh,lint-copy.py,check-docs-drift.py,gen-xcodeproj.sh,release.sh}`, `docs/{AUDIT_BASELINE,TECH_DEBT}.md`, optional `Local.xcconfig`, 4-tier 2026 CI (`ubuntu-slim`, `ubuntu-24.04-arm`, `macos-26`) + manual `xcode27-readiness.yml` | **Complete (Ready for PR #2)** | Verified on Linux (`./scripts/check.sh` PASS); macOS Tier 3 validates on PR CI. |
| **Phase 2** | Modularize `LittleRhythmCore` into 5 scoped SPM targets (enabling Linux ARM `swift test` & compile-time Widget/SQLite boundary), add DST (23h/25h) & backup rollback tests, remove `6` force unwraps/`try!` | **Queued (Next)** | Guard iOS-only SQLite file protection inside `#if os(iOS)` when enabling Linux `swift test`. |
| **Phase 3** | Split `21` Swift files >400 lines (one feature per PR) + `outskirts scan --strict` dead-code pass + migrate `.xcodeproj` to gitignored XcodeGen | **Queued** | Do NOT refactor multiple large modules in one PR. |
| **Phase 4** | Promote `./scripts/check.sh --all` blocking across entire `ios/` tree, physical iPhone 3 a.m. validation (`ios/QA_DEVICE_RUNBOOK.md`), detached Console.app zero-`0xdead10cc` check, 3 human sign-offs, Regulated Medical Device = `No`, TestFlight beta | **Queued** | Requires physical iPhone + human clinical/language sign-offs. |

## Active Architectural Invariants (`ADR-001` .. `ADR-017`)

- **Zero third-party SDKs**; zero outbound network calls; Apple `"Data Not Collected"`.
- **Primary SQLite DB (`ADR-004`, `ADR-017`):** Private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Never move SQLite into an App Group container.
- **Widgets & Lock Screen:** Home Widgets read ONLY sanitized `< 4 KB` `WidgetProjection.json` (`FileProtectionType.completeUntilFirstUserAuthentication`). Lock Screen Live Activity write intents enforce `.requiresAuthentication` and native `Text(timerInterval:)`.
- **Private `Nega i terapija`:** Excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
- **Export Compliance & Privacy Manifest:** `ITSAppUsesNonExemptEncryption = NO` in `ios/LittleRhythmApp/Info.plist`; `PrivacyInfo.xcprivacy` declares only active codes (`CA92.1`, `C617.1`).
- **Product Owner Communication:** Match whichever language the Product Owner writes in (English or Serbian `sr-Latn`, Ekavica), keep explanations practical and jargon-light, and always end every stop/checkpoint with interactive questions including a `(Recommended)` option.
