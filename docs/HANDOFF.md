# Session Handoff (3-Account Rotation Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Baseline:** [`docs/AUDIT_BASELINE.md`](AUDIT_BASELINE.md) | **Debt:** [`docs/TECH_DEBT.md`](TECH_DEBT.md)

- **Handoff Timestamp (UTC):** `2026-11-23T13:47:00Z`
- **Outgoing Environment:** Linux Devbox (Antigravity)
- **Active Git Branch:** `chore/phase-1-ci-linters-and-baseline` (stacked cleanly on `chore/phase-0-governance-and-quarantine` / PR #1)
- **Safety Tag on `origin`:** `v0.9.0-pre-audit` (`9b9c5ac`)
- **Open Phase 0 PR:** `https://github.com/kljajic-luka/MaliRitam/pull/1` (**CI GREEN**: Linux copy/hygiene PASS + macOS `73+41` tests & Release `ZERO_LEAKS` PASS)
- **GitHub `main` Ruleset:** Active (`Protect main (Solo GitHub Flow)`, `id: 27902161`; Squash & Merge only; auto-delete merged branches)

## Completed in This Session

1. **Phase 0 Shipped (PR #1):** Pushed tag `v0.9.0-pre-audit` and `chore/phase-0-governance-and-quarantine`, opened PR #1, confirmed 100% green GitHub Actions CI, and activated the `main` Branch Ruleset + Squash-only merge policy.
2. **Phase 1 Static Analysis & Release Tooling:** Added `ios/.swiftlint.yml` (300/400 LOC, complexity 10/15, accessibility opt-ins, bans on `print`/force-unwrap/`swiftlint:disable`), `.swift-format`, `ios/.outskirts.yml`, `cliff.toml`, and `scripts/release.sh`.
3. **Unified Verification & Drift Gates:** Added `scripts/check.sh`, `scripts/lint-copy.py` (single canonical copy/privacy/export-compliance checker), `scripts/check-docs-drift.py` (broken links, `CHANGELOG [Unreleased]`, `AGENTS.md` <200 lines, flat `.agents/rules/` frontmatter, `legacy-web/` quarantine & schema ADR guard), and `scripts/gen-xcodeproj.sh`.
4. **Baseline & Signing Hygiene:** Generated `docs/AUDIT_BASELINE.md` and `docs/TECH_DEBT.md`, and added optional `#include? "../Local.xcconfig"` / `#include? "Local.xcconfig"` to `ios/Config/{Debug,BetaSynthetic,Release}.xcconfig`.
5. **2026 Cost-Optimized 4-Tier CI:** Upgraded `.github/workflows/ios-ci.yml` (`ubuntu-slim` \$0.002/min -> `ubuntu-24.04-arm` \$0.005/min with SHA-pinned Gitleaks v3.0.0 & `tryswift/setup-swift` v1.2.0 -> `macos-26` / Xcode 26.6 on PRs/`main`/tags -> Tier 4 XCUITest & screenshots on release tags), added zero-recurring-cost manual `.github/workflows/xcode27-readiness.yml`, and upgraded `.github/PULL_REQUEST_TEMPLATE.md`.

## Latest Verification Evidence

- `./scripts/check.sh` -> **PASS** on Linux (`lint-copy.py` 278/278 keys + 34 Swift files + PrivacyInfo + `ITSAppUsesNonExemptEncryption=NO`, `check-docs-drift.py` PASS, `guard-paths.py` 3/3 smoke PASS; Swift/Xcode steps explicitly labeled `BLOCKED (needs Mac/device)`).
- YAML / JSON syntax check on `.github/workflows/ios-ci.yml`, `.github/workflows/xcode27-readiness.yml`, `ios/.swiftlint.yml`, `ios/.outskirts.yml`, and `.swift-format` -> **PASS**.
- PR #1 GitHub Actions macOS CI (`macos-15` pre-upgrade) -> **PASS** (`swift test` 73/73 + `Debug`/`BetaSynthetic` builds + `audit_copy_and_release.sh` 41/41 + Release `ZERO_LEAKS`).
- New `macos-26` Tier 3 CI validation -> **PENDING** (will run automatically when PR #2 opens against `main` after PR #1 merges, or immediately if PR #2 is pushed).
- Physical iPhone 3 a.m. ergonomics & detached `0xdead10cc` check -> **BLOCKED (needs Mac/device)** (per `ios/QA_DEVICE_RUNBOOK.md`).

## Exact Next Actions for Incoming Account (Execute in Order)

1. **Task 1 (Product Owner — 2 clicks on GitHub):** Merge PR #1 (`chore/phase-0-governance-and-quarantine`), then set a **\$0.00 overage user-level budget** + 75%/90%/100% alerts under GitHub Settings -> Billing -> Budgets and alerts. Once PR #2 merges and the new 4-tier CI jobs run once on `main`, attach required status checks (`Tier 1: Fast Guardrails`, `Tier 2: Secrets & Swift Format`, `Tier 3: Core Tests, SwiftLint & Release Isolation`) to the `Protect main` Ruleset.
2. **Task 2 (Gemini Pro + `/plan` — Phase 2A Safety & Tests):** Remove the `6` force-unwrap/`try!` hits (`AppStore.swift:197`, `Models.swift:150`, `UITestScenarioSeeder.swift` ×4) and add Swift Testing (`@Test`) coverage for 23h/25h DST transitions (`Europe/Belgrade` & `America/New_York`) and simulated backup-restore failure rollback.
3. **Task 3 (Gemini Pro + `/plan` — Phase 2B Modular `LittleRhythmCore`):** Split `LittleRhythmCore` into `RhythmDomain`, `RhythmContent`, `RhythmSharedBridge`, `RhythmStorage` (with `#if os(iOS)` file-protection guard), and `RhythmBackup` so pure domain/storage/content tests run on cheap `ubuntu-24.04-arm` CI (`$0.005/min`) and `LittleRhythmWidgets` can never import `SQLite3`.

## Do-Not-Touch / Warnings for Next Agent

- **Do NOT** read, index, or modify `legacy-web/`.
- **Do NOT** weaken `FileProtectionType.complete` or `PRAGMA synchronous = FULL` on the primary App Support SQLite database (`ADR-004`, `ADR-017`).
- **Do NOT** untrack `ios/LittleRhythm.xcodeproj` until `xcodegen generate --spec ios/project.yml` is verified green inside `macos-26` CI.
- **Do NOT** split multiple >400-line Swift files in a single PR during Phase 3 (strictly **one feature/module per PR**).
- **Always** match the Product Owner's language (English or Serbian `sr-Latn`, Ekavica), keep explanations clear and jargon-light, and end every stop/checkpoint with interactive questions including a `(Recommended)` option.
