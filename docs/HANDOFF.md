# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Debt:** [`docs/TECH_DEBT.md`](TECH_DEBT.md)

- **Handoff Timestamp (UTC):** `2026-11-25T11:00:00Z`
- **Outgoing Account / Environment:** `Account: C` (Governance / Product Strategy & Living Docs) · Linux Devbox (Antigravity)
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Latest Verified `main` Baseline:** `PRs #21`–`#25` merged on `main` + `docs/pilot-and-launch-playbook` (`ios/` Swift code untouched; 100% Pre-TestFlight Ready)

## Completed in Recent Sessions (Pilot & Launch Playbook + Pre-TestFlight Baseline)

1. **`docs/pilot-and-launch-playbook` (`Account: C`) — Strategic Product Audit & Pilot Playbook Lock:**
   - Audited Mali Ritam's live codebase and launch readiness against solo-app execution principles while preserving all non-negotiable `"Data Not Collected"` / Quiet Bedside Notebook / zero-guilt invariants (explicitly rejecting PostHog telemetry, email drips, mascots, streaks, and paywalled core care).
   - Identified 3 concrete code-verified gaps for **Build #2** (after physical iPhone testing): zero UI mention of the 6 Siri/Action Button shortcuts, buried off-by-default Home Screen Widget toggle (`UtilitySheets.swift:1143`), and developer jargon `(CoreHaptics)` in `L10n+SheetsAndSettings.swift:67`.
   - Locked the sequenced rollout across `ios/GLAVNI_KOMPAS.md`, `docs/TASK_BOARD.md`, `docs/PROJECT_STATE.md`, and `docs/HANDOFF.md`: **Build #1 AS-IS from `main`** -> 3–5 nights dark-room iPhone QA -> **Build #2 ("Last 40% + calm discovery" PR)** -> **Serbia pilot with 3–5 ten-minute silent "watch-them-tap" live sessions** -> **Build #3 pilot fixes** -> **Quiet free `v1.0` Balkans soft launch** -> **Global 3–4 day screenshot + Cloudflare switcher SEO push reserved for `v1.1` (Routine CloudKit `CKShare` + `Mali Ritam Pro`)**, while explicitly parking `refactor/split-utility-sheets` (Phase 3F) until after pilot learnings.
2. **PR #25 (`Account: C`) — `docs/add-swiftui-pro-skill` (Install `twostraws/SwiftUI-Agent-Skill` + Mali Ritam Overrides):**
   - Vendored Paul Hudson's MIT-licensed `swiftui-pro` skill + `.agents/skills/swiftui-pro/references/mali-ritam-overrides.md` locking `iOS 17.0+` / `Swift 6.0` / `Xcode 26.6`, Quiet Bedside Notebook tokens, calm 3 a.m. motion, `L10n`, and privacy invariants.
3. **PRs #21–#24 (`e129c14`, `b3a9320`, `3d01e0b`, `52ee6d3`) — Pre-TestFlight Hardening, Lexical Scrub & Mac-Free iPad -> TestFlight Pipeline:**
   - Class C atomic `PendingIntentOps.jsonl` spool (`#21`), `"Dnevna nega"` / `"Lična beleška"` lexical scrub (`#22`), manual `.github/workflows/testflight-upload.yml` + opaque `1024×1024` RGB Day/Dark App Icons + iPad `a-Shell` runbook (`#23`), and Phase 4 readiness audit redacting final 5 dynamic numeric `os.Logger` counts (`#24`).

## Latest Verification Evidence

- **Local Linux `./scripts/check.sh --base origin/main` + `check-docs-drift.py` + `lint-copy.py` + `test-hooks.py`:** **PASS (exit `0`)** — zero Swift files modified; `282/282` bilingual keys, `36/36` WCAG contrast pairs, `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption=NO`, docs drift, and `33/33` hook tests clean.
- **Core Swift Test Baseline on `main`:** **`90/90` tests in `15` suites PASS** (unchanged since PR #24; zero `ios/*.swift` changes in this PR).
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Local `xcodegen`, `xcodebuild`, `swiftlint`, `RhythmBackup` (CryptoKit/CommonCrypto), `LittleRhythmCoreCLIHarness` execution, `sips`, and `codesign` — all execute automatically inside `.github/workflows/testflight-upload.yml` on `macos-26`.
- **`BLOCKED (needs TestFlight on iPhone)`:** Physical iPhone 3 a.m. QA (`ios/QA_DEVICE_RUNBOOK.md` §§2–5), real Lock Screen / Watch Smart Stack verification, 3–5 silent 10-minute pilot sessions, and human Pediatrician / *Patronažna sestra* / Serbian Language Editor sign-offs.

## Single Recommended Next Action

- **Stage 1 — Founder Action (Ship Build #1 AS-IS From `main`, Zero New Code First):** Once Apple Developer Program enrollment clears, follow [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) Section 1 from iPad Safari + offline `a-Shell` to register `group.com.kljaja.littlerhythm` + both explicit App IDs, generate the persistent `-legacy` `.p12`, save the 7 GitHub Repository Secrets, set a modest Actions spending cap (`~$5/mo`), and tap **Run workflow** on **`TestFlight Cloud Upload (Mac-Free iPad Pipeline)`** to install **Build #1** on your physical iPhone for 3–5 dark-room nights.
- **Stage 2 — Next AI Coding Session (ONLY After Your 3–5 Nights on Build #1, `Account: A`):** Open one focused PR (`polish/build-2-last-40-discovery`) combining your real-device 3 a.m. notes + calm zero-telemetry discovery cues (Home Widget, 6 Siri/Action Button shortcuts, `Za smenu`) + scrubbing `(CoreHaptics)` jargon in `L10n+SheetsAndSettings.swift` and `Localizable.xcstrings`.

## Do-Not-Touch / Warnings for Next Agent

- **Do NOT** run `refactor/split-utility-sheets` (Phase 3F) ahead of Build #1 physical iPhone testing and Serbia pilot validation — it is intentionally parked.
- **Do NOT** start coding `v1.1`–`v2.0` features from `ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md` until `v1.0.0` completes TestFlight validation.
- **Do NOT** add PostHog/telemetry, email collection, mascots, streaks, or paywalls on core logging.
- **Do NOT** ask the Product Owner to use a Mac or repeat decided items in `docs/FOUNDER_DECISIONS.md`.
- **Do NOT** read, index, or modify `legacy-web/` or re-commit `ios/LittleRhythm.xcodeproj/` (`ADR-019`).
- **Do NOT** pass literal restricted secret extensions on `run_command` CLI (`scripts/hooks/guard-paths.py`).
