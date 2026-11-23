# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> **Human Compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) remains the Product Owner's single strategic dashboard. This file tracks technical audit phases, verified metrics, and toolchain baselines for AI sessions rotating across Google AI Pro Accounts A, B, and C.

- **Last Updated (UTC):** `2026-11-23`
- **Current Release Target:** `v1.0.0` (Internal iPhone 3 a.m. validation -> Closed TestFlight pilot with 10–30 families in Serbia -> App Store v1.0)
- **Current Engineering Phase:** **Phase 0 Complete** (Governance, Legacy Web Quarantine & Export Compliance) -> Next: **Phase 1 / Step 2** (Cost-Optimized CI, Lint/Format Baselines, Unified `scripts/check.sh`, `AUDIT_BASELINE.md`)
- **Pre-Audit Safety Tag:** `v0.9.0-pre-audit` (`9b9c5ac`)
- **Active Branch:** `chore/phase-0-governance-and-quarantine`
- **Toolchain Baseline:** Swift `6.0` (`SWIFT_STRICT_CONCURRENCY = complete`), `iOS 17.0+` deployment target, Xcode `26.6+` (iOS 26 SDK mandatory since April 28, 2026); verify Xcode `27` / iOS 27 SDK scene-based lifecycle ahead of April 2027.

## Verified Codebase Metrics (2026-11-23)

- **Swift footprint:** `71` Swift files / `30,588` total lines under `ios/` (`21` files >400 lines; `9` files 301–400 lines; largest: `SQLiteEventStore.swift` at `2,883` lines).
- **Production hygiene:** `0` `print`/`debugPrint`/`dump` calls, `0` `swiftlint:disable` directives, `6` force-unwrap/`try!` hits (`AppStore.swift:197`, `Models.swift:150`, `UITestScenarioSeeder.swift` ×4), `import SQLite3` confined strictly to `SQLiteEventStore.swift` (+ test fixtures).
- **Localization & compliance:** `278/278` `Localizable.xcstrings` bilingual (`sr-Latn` Ekavica + `en`) keys clean; `ios/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, empty collected types, `CA92.1` + `C617.1`); `ios/LittleRhythmApp/Info.plist` sets `ITSAppUsesNonExemptEncryption = NO`.
- **Legacy web prototype:** Quarantined intact under `legacy-web/` via `git mv` (`15,409` LOC), excluded by `.antigravityignore` and `.agents/hooks.json`.

## Hardening & Audit Roadmap Status

| Phase | Scope | Status | Blocker / Notes |
|---|---|---|---|
| **Phase 0 (Step 1)** | Tag `v0.9.0-pre-audit`, quarantine `legacy-web/`, install root `AGENTS.md`, flat `.agents/rules/*.md`, `.agents/hooks.json`, `.agents/skills/*`, `docs/{PROJECT_STATE,HANDOFF}.md`, add `ITSAppUsesNonExemptEncryption = NO` | **Complete** | Verified on Linux (`check_copy_and_privacy.py` PASS, `guard-paths.py` 8/8 PASS). macOS/Simulator build check deferred to PR CI / local Mac. |
| **Phase 1 (Step 2)** | Add `ios/.swiftlint.yml`, `.swift-format`, `.outskirts.yml`, unified `scripts/check.sh`, `scripts/check-docs-drift.py`, `cliff.toml`, `docs/AUDIT_BASELINE.md`, upgrade `.github/workflows/ios-ci.yml` to tiered 2026 runners (`ubuntu-slim`, `ubuntu-24.04-arm`, `macos-26`) | **Queued (Next)** | Keep `ios/LittleRhythm.xcodeproj` tracked until `xcodegen generate` is active in CI. |
| **Phase 2** | Modularize `LittleRhythmCore` targets so pure domain/content/storage tests run on cheap `ubuntu-24.04-arm` CI; expand DST & backup rollback characterization tests | **Queued** | Guard iOS-only SQLite file protection inside `#if os(iOS)` when enabling Linux `swift test`. |
| **Phase 3** | Split `21` Swift files >400 lines (one feature per PR) + `outskirts scan --strict` dead-code pass + replace remaining `try!`/force unwraps | **Queued** | Do NOT refactor multiple large modules in one PR. |
| **Phase 4** | Physical iPhone 3 a.m. validation (`ios/QA_DEVICE_RUNBOOK.md`), detached Console.app zero-`0xdead10cc` check, 3 human sign-offs (`ios/CLINICAL_AND_COPY_REVIEW_PACK.md`), Regulated Medical Device = `No`, TestFlight beta | **Queued** | Requires physical iPhone + human clinical/language sign-offs. |

## Active Architectural Invariants (`ADR-001` .. `ADR-017`)

- **Zero third-party SDKs**; zero outbound network calls; Apple `"Data Not Collected"`.
- **Primary SQLite DB (`ADR-004`, `ADR-017`):** Private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Never move SQLite into an App Group container.
- **Widgets & Lock Screen:** Home Widgets read ONLY sanitized `< 4 KB` `WidgetProjection.json` (`FileProtectionType.completeUntilFirstUserAuthentication`). Lock Screen Live Activity write intents enforce `.requiresAuthentication` and native `Text(timerInterval:)`.
- **Private `Nega i terapija`:** Excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
- **Export Compliance & Privacy Manifest:** `ITSAppUsesNonExemptEncryption = NO` in `ios/LittleRhythmApp/Info.plist`; `PrivacyInfo.xcprivacy` declares only active codes (`CA92.1`, `C617.1`).
- **Product Owner Communication:** Match whichever language the Product Owner writes in (English or Serbian `sr-Latn`, Ekavica), keep explanations practical and jargon-light, and always end every stop/checkpoint with interactive questions including a `(Recommended)` option.
