# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Debt:** [`docs/TECH_DEBT.md`](TECH_DEBT.md)

- **Handoff Timestamp (UTC):** `2026-11-25T19:45:00Z`
- **Outgoing Account / Environment:** `Account: C` (CI / Docs) · Branch `chore/ci-zero-budget-motion-video` (`PREMIUM-CI-002`, Session 2 of 14) · Linux Devbox (Antigravity)
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Latest Verified `main` Baseline:** `8d28fda` (`PR #31` merged; Session 2 PR open against `main`, **not** merged per operator instructions)

## Completed in Current Session (`PREMIUM-CI-002`, Session 2 of 14, `Account: C`)

1. **Linux Tiers Kept + Docs-Only Short-Circuit (`REQ-1`, `REQ-3`):**
   - Kept `push` (`main` + `v*` tags) and `pull_request` (`main`) triggers on [`.github/workflows/ios-ci.yml`](../.github/workflows/ios-ci.yml) so required checks never hang (**Founder-decided strategy**).
   - Added `docs_only` scope detection in `fast-guardrails` (all changed paths matching `^docs/|^legacy-web/|\.md$`): short-circuits `lint-copy.py` and `test-hooks.py` on docs-only PRs while keeping `check-docs-drift.py` (< 1 s) and keeping Tier 2 (`security-and-format`) unchanged on `ios_changed`.
2. **macOS Tiers Made Strictly Manual-Only (`REQ-2`):**
   - Added `# BUDGET RULE: macOS jobs are manual-only (10× minutes on private repos).` header comment in [`.github/workflows/ios-ci.yml`](../.github/workflows/ios-ci.yml).
   - Restricted Tier 3 (`ios-pr-verification`) to `if: github.event_name == 'workflow_dispatch'` and Tier 4 (`ios-release-ui-and-deadcode`) to `if: github.event_name == 'workflow_dispatch' && needs.fast-guardrails.outputs.run_simulator == 'true'` (and forced `run_simulator=false` for `v*` release tags in `scope` so pushing a tag never auto-starts macOS runners).
   - Verified [`.github/workflows/testflight-upload.yml`](../.github/workflows/testflight-upload.yml) and [`.github/workflows/xcode27-readiness.yml`](../.github/workflows/xcode27-readiness.yml) remain `workflow_dispatch`-only with zero Copilot/review macOS workflows in `.github/`.
3. **Tier 4 Simulator Motion Video Recording (`REQ-4`):**
   - Updated Tier 4 to shut down `SE_DEST` before booting `STD_DEST`, launch `xcrun simctl io booted recordVideo --codec=h264 --force "qa-artifacts/motion/tier4-${GITHUB_SHA}.mp4"` in the background with `SIGINT` stop + `EXIT` trap cleanup (non-fatal if recording fails/unavailable), and upload `ios/qa-artifacts/motion/*.mp4` alongside screenshots with `retention-days: 7`.
   - **Founder-decided video scope:** records the whole Tier 4 UI run; switch to `MotionTour` once Session 5 adds it.
4. **Hard Overrides & Stale Board Cleanup:**
   - **No `release/build-1` freeze branch (`REQ-5` dropped):** Build #1 (first TestFlight) includes Calm Premium and is cut directly from `main` when Luka approves upload after Apple enrollment ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1.5 synced).
   - **Native iOS 26 Liquid Glass tab bar** remains unchanged (`ADR-024`).
   - Updated [`docs/TASK_BOARD.md`](TASK_BOARD.md) (fixed stale `S1` -> `#31` and `gov-wave-a` -> `#28`, `feedback` -> `#27`, released Session 2 lock), [`docs/PROJECT_STATE.md`](PROJECT_STATE.md), [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md), and appended [`ios/CHANGELOG.md`](../ios/CHANGELOG.md) `[Unreleased]`.

## Latest Verification Evidence

- **Local Linux `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main`:** **PASS (exit `0`)** — `lint-copy.py` (`309/309` bilingual keys, `36` WCAG Day/Night contrast pairs, `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption=NO`), `check-docs-drift.py --base origin/main` clean, `test-hooks.py` (`62/62` hook & static-sensor tests), `LittleRhythmCore` Swift tests (`100/100` in 18 suites).
- **Workflow Lint & YAML Parse:** **PASS** — `actionlint .github/workflows/ios-ci.yml .github/workflows/testflight-upload.yml` (`0` issues; untouched `xcode27-readiness.yml` only flags preview `xcode-27` label) and `yaml.safe_load` across all `.github/workflows/*.yml` (`YAML_PARSE_OK`).
- **`BLOCKED (billing / $0 spending limit until ~1 December 2026, Europe/Belgrade)`:** Remote GitHub Actions runs (PR checks may fail to start with a spending-limit error until quota resets; do NOT retry/dispatch workflows).
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Xcode build, iOS Simulator `XCUITest`, `performAccessibilityAudit()`, Tier 4 screenshots, and Tier 4 simulator motion video recording (`recordVideo`).
- **`BLOCKED (needs TestFlight on iPhone)`:** CoreHaptics tactile feel, 3 a.m. dark-room OLED glare comfort, and one-thumb reach on physical iPhone.

## Single Recommended Next Action

- **Session 3 (`Account: A`) — Split `HomeView.swift` (Zero Visual Change):** Open a fresh Account A chat on `main` (after Session 2 PR is reviewed/merged) to decompose `HomeView.swift` into modular `<= 300`-line files with zero visual, behavioral, or accessibility changes.

## Do-Not-Touch / Warnings for Next Agent

- **Do NOT** create a `release/build-1` freeze branch — Build #1 (first TestFlight) is cut from `main` and includes the Calm Premium redesign.
- **Do NOT** push a `v*` tag or dispatch macOS GitHub Actions workflows while Actions billing/quota is blocked until ~1 December 2026 (`Europe/Belgrade`).
- **Do NOT** commit or copy raw mascot images from `/workspace/mascot-candidates/hedgehog02-states/` before Session 11 curated `design/mascot/incoming/` delivery.
- **Do NOT** pull `refactor/split-utility-sheets` (Phase 3F) or `v1.1`–`v2.0` roadmap features ahead of the Calm Premium S1–S14 plan and TestFlight pilot.
- **Do NOT** ask the Product Owner to use a Mac or repeat decided items in `docs/FOUNDER_DECISIONS.md`.
- **Do NOT** read, index, or modify `legacy-web/` or re-commit `ios/LittleRhythm.xcodeproj/` (`ADR-019`).
