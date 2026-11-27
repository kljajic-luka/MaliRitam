# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **`ADR-027` Blueprint:** [`docs/design/2026-11-27-calm-ai-companion-v120.md`](design/2026-11-27-calm-ai-companion-v120.md)

- **Handoff Timestamp (UTC):** `2026-11-27T11:25:00Z`
- **Outgoing Account / Environment:** `Account: C` (Governance / Architecture / Spec Brainstorm) · Branch `docs/adr-027-calm-ai-companion-spec` · Linux Devbox (Antigravity)
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Verified `main` Baseline:** `#58` (`14e64d7`, `CRAFT-006`..`009` Pre-Build-#1 3 a.m. Forgiveness Wave + `#57` `ADR-026` + `#50–#56` `ADR-025` + `#31–#48` `ADR-024` merged on `main`; `SQLite v3` zero-DDL intact)

## Completed in Current Session (`ADR-027` — `v1.2.0` Anytime Log-Aware Calm AI Companion Blueprint)

1. **Interactive 7-Decision Brainstorm + Independent `research` Subagent Builder Check (`10/10` edge cases resolved):**
   - Created builder-checked master blueprint [`docs/design/2026-11-27-calm-ai-companion-v120.md`](design/2026-11-27-calm-ai-companion-v120.md) locking Approach A (Lean Single-Worker Blueprint: 4 atomic PRs `COMP-120-1`..`4`, zero over-engineering, `0` Swift changes to `v1.0.0` Build #1 or `v1.1.0` Pro).
   - Appended **`ADR-027`** to [`ios/DECISIONS.md`](../ios/DECISIONS.md) narrowing `ADR-023` §3 Anti-Feature #2 (keeping open-ended conversational chatbots permanently banned while authorizing a single-card, non-conversational, log-aware 24/7 Calm Companion in `v1.2.0`).
   - Added complete **8-Block Engineering Specification Card (`FEAT-120-AI`)** + SemVer `v1.2.0` placement + `ProFeature.calmAICompanion` entitlement row + **9-Surface Privacy Vault Exclusion Matrix** + Zero-PII `OSLog` telemetry rules in [`ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`](../ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md).
   - Recorded **Founder Decision #11** in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) and synced [`docs/PROJECT_STATE.md`](PROJECT_STATE.md), [`docs/TASK_BOARD.md`](TASK_BOARD.md), [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md), [`ios/CHANGELOG.md`](../ios/CHANGELOG.md), and `docs/HANDOFF.md`.

## Latest Verification Evidence

- **Local Linux `./scripts/check.sh --base origin/main` & `python3 scripts/check-docs-drift.py --base origin/main`:** Verified cleanly on `docs/adr-027-calm-ai-companion-spec` (`0` Swift files touched; `SQLite v3` zero-DDL intact; all links, rules, skills, copy/contrast checks, and site checks green).
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Local Xcode `26.6` build, `RhythmBackup`, macOS `LittleRhythmCoreCLIHarness` (`46/46`), and Simulator `XCUITest` (run automatically in `.github/workflows/testflight-upload.yml` on `macos-26`).
- **`BLOCKED (needs TestFlight on iPhone)`:** Physical iPhone 3–5 night 3 a.m. validation (`ios/QA_DEVICE_RUNBOOK.md` §6).

## Single Recommended Next Mission

- **`Account: C` + Founder iPad Safari — Cut TestFlight Build #1 & Begin 3–5 Night Physical iPhone QA:** Complete iPad Safari setup (`ios/QA_DEVICE_RUNBOOK.md` §1: App Name reservation, explicit Bundle IDs & App Group, 7 GitHub Secrets, and 5-minute Cloudflare Pages deploy of `site/`), then after the ~1 December 2026 GitHub Actions quota reset trigger `.github/workflows/testflight-upload.yml` (`macos-26` + Xcode `26.6`) to ship **Build #1** to Luka's iPhone for 3–5 nights of real-world 3 a.m. testing (`ios/QA_DEVICE_RUNBOOK.md` §6) before inviting his sister and 10–30 Serbia pilot families to Build #2. *(When ready to begin `v1.2.0` after `v1.1.0` ships, start with `COMP-120-1` on `Account: B` using `docs/design/2026-11-27-calm-ai-companion-v120.md`.)*

## Do-Not-Touch / Warnings for Next Agent

- **No New Features Before Build #1:** `v1.0.0` (including `ADR-024`, `ADR-025`, and `ADR-026` Chapter 1 `#58`) is feature-complete for TestFlight Build #1; `ADR-027` (`FEAT-120-AI`) is strictly staged for **`v1.2.0`** (after `v1.1.0` Pro).
- **Zero SQLite DDL Changes:** `PRAGMA user_version = 3` and `JSONBackupCodec.schemaVersion = 2` remain intact on `main`.
- **No MacBook Available & Quarantine Intact:** Never ask the Product Owner for local Mac/Xcode commands, never read/modify `legacy-web/`, and never re-ask decided rows `1`–`11` in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md).
