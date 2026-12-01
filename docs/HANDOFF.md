# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Build #1 redesign plan](plans/2026-11-29-build1-premium-redesign-sessions.md) · [Five-of-Five Roadmap](plans/2026-11-29-five-of-five-roadmap.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-01 · Account C · `main` `df726a5` (**Session S7 merged as PR #126**; S6 `#124`, S5 `#121`, R9 `#115`, R8b `#117`, R7 `#113`, R8 `#112`)
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Session S7 (`#126`, `df726a5`, merged) — Release Traceability, App Manager Key & CI PR Comments (`ADR-022` / D5):**
   - **TestFlight workflow (`.github/workflows/testflight-upload.yml`):** Kept top-level `permissions: contents: read` and scoped `permissions: contents: write` strictly to `archive-and-upload`; added manual `release_tag` (`v*` tag) support alongside branch/tag ref selection (`MARKETING_VERSION` validated against tag base version; workflow stays `workflow_dispatch`-only per `ADR-035`); renamed upload role to least-privilege **`App Manager`** (`ADR-022` D5); added `build/<N>` collision pre-check, annotated `build/<N>` tag creation/push on `BUILT_SHA` on upload success, and full Version / Build / Built Commit / Release Tag / Build Tag output in `$GITHUB_STEP_SUMMARY`.
   - **Release helper & GitHub standard (`scripts/release.sh`, `ios/GITHUB_STANDARD.md`):** Added `--cut-changelog vX.Y.Z[-prerelease]` mode to cut `## [Unreleased]` in `ios/CHANGELOG.md` into `## [1.0.0-beta.N] - YYYY-MM-DD` while preserving `## [Unreleased]`, added changelog cut & remote tag checks before tagging, and documented `v1.0.0-beta.N` → TestFlight → `build/<N>` in `ios/GITHUB_STANDARD.md`.
   - **Runbook & Founder Decisions (`ios/QA_DEVICE_RUNBOOK.md` §1.3 & §1.5, `docs/FOUNDER_DECISIONS.md`, `docs/TECH_DEBT.md`):** Switched §1.3 from `Admin` to **`App Manager`** API key (with explicit reminder to revoke any older `Admin` key during Build #1 setup), documented `release_tag` / `build/<N>` in §1.5, and updated `FOUNDER_DECISIONS.md` Row 3 + `TECH_DEBT.md` + `ios/CHANGELOG.md`.
   - **Cleanup:** Deleted stale remote/local `preview-340fc0d` and `preview-a5d1201` tags (kept `v0.9.0-pre-audit`) and closed superseded R8 handoff PR `#114`.
   - **Codemagic PR status polish (`scripts/ci/cm_pr_failure_comment.sh`) & deterministic test harness (`scripts/ci/test-release-tools.py`):** Extended `cm_pr_failure_comment.sh` to resolve the open PR via `CM_BRANCH` when `CM_PULL_REQUEST_NUMBER` is empty and post a 1-line success comment on clean runs (verified live on `#126`).
2. **Session S6 (`#124`, `7dce47a`, merged) — Zero-PII Pilot Diagnostics Archive, 24h OSLog Excerpt & Core Logging Guardrails (`Roadmap S6` / `ADR-032`).**
3. **Session S5 (`#121`, `b493715`, merged) — Calm daytime backup nudge, welcome backup line & `ADR-032` / Guideline 5.1.1 copy parity (`Founder Decision #13` #2).**
4. **Session R9 (`#115`, `85e8c01`, merged) — Onboarding, Nauka reading, copy/plural & accessibility sweep (`ADR-034`, Spec §6.3–6.5, §8).**
5. **Session R8b (`#117`, `bac173b`, merged) — Widget 1-tap logging + today counts (`ADR-036`, Spec §6.6).**

## Open follow-ups (not blocking)

- **🧑 Founder (iPad Safari, during Build #1 setup after Apple approval):** Create the App Store Connect API key with **`App Manager`** access (not `Admin`), set `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_PRIVATE_KEY_BASE64` in GitHub Secrets, and revoke any older `Admin` key if one exists (`ios/QA_DEVICE_RUNBOOK.md` §1.3).
- **S8 runbook/CI tidy-up (Account C):** Align pre-existing `ios/QA_DEVICE_RUNBOOK.md` Drill 5 wording (`isExcludedFromBackup = true` → `ADR-032` primary DB inclusion + `ADR-021` timer restore check) and optionally wire `scripts/ci/test-release-tools.py` into `scripts/check.sh`.
- **Human `sr-Latn` proofreader sign-off (pre-launch):** review the `Roadmap S6` keys (`diagnostics.preparingBundle`, `feedback.attachDiagnosticsToggle`, `feedback.attachDiagnosticsCaption`), `Roadmap S5` strings (`onboarding.gift.privacy`, `settings.backupWarning`, `backup.transferReminder`, `onboarding.bullet.local.body`, `home.backupReminder.*`), and `Build #1 R9` strings (`onboarding`, morning bubble plurals, `nauka.empty.articles`, Lock Screen `liveActivity.sleep.*`).
- **R10 device pass (S6 diagnostics — `BLOCKED (needs TestFlight on iPhone)`):** live `MXMetricManager` payload persistence & rotation, on-device `OSLogStore(scope: .currentProcessIdentifier)` subsystem capture & `<private>` redaction in Release, `FeedbackAttachmentsCard` toggle + preview scroll + `ShareLink`, Settings diagnostics preview, and `StorageUnavailableView` recovery share at AX5 / VoiceOver.
- **R10 device pass (R9/S5 onboarding, backup reminder, a11y & system surfaces — `BLOCKED (needs device)`):** physical first-log `< 20 s` timing, live VoiceOver reading order on Welcome/Home/Nauka/Ritam and `HomeBackupReminderCard`, Voice Control input labels on Home pads, tab bar & Lock Screen `End sleep`, Smart Invert & Reduce Transparency on device, Lock Screen / Dynamic Island live sleep card, and Tinted/StandBy widgets.
- **R9/S5/S6 review nits (R10 optional):** prune unused legacy `home.danas.feedCount.*` (`"podoj"`) and `onboarding.bullet.*` (`onboardingBulletLocalTitle`) keys in `Localizable.xcstrings` once verified unused.
- **R10 device passes (R6/R7/R8/R8b & R2/R3):** Ritam Concept C thumb-scrub/Audio Graph, widget pad taps & StandBy red mode, mascot clip/purr & Instruments check, and night visual spot-checks (`BLOCKED (needs device)`).

## Verification

- **PASS (Linux `./scripts/check.sh --base origin/main` & `python3 scripts/ci/test-release-tools.py` on `#126` `a6bf9e9` / merged `df726a5`):** `lint-copy.py` (`506/506` keys, `149` WCAG pairs), `check-docs-drift.py`, `test-hooks.py`, `check-site.py`, Linux `swift test` (`254` tests in `46` suites), and red-to-green release/PR-comment tests (`test-release-tools.py`).
- **PASS (Live CI & Review on `#126` `a6bf9e9`):** GitHub Actions `46722731879` (`Tier 1` + `Tier 2` `success`), Codemagic `ios-pr-check` green (live 1-line pass comment `#7322282081`), fresh-context independent review **`APPROVE WITH MINOR NOTES`** (`#7322375627`), merged cleanly as `df726a5` with zero bypass.
- **`BLOCKED (no Mac — iPad/iPhone only)` / `BLOCKED (waiting on Apple Developer approval + iPad Safari secrets)`:** Local `RhythmBackup`/`xcodebuild`, plus live `testflight-upload.yml` `macos-26` `App Manager` upload & `build/<N>` tag push.

## Next Single Mission

- **Next fresh session (Account A / Claude Code — Build #1 Redesign R10):**
  `Account A — Run Session R10 of docs/plans/2026-11-29-build1-premium-redesign-sessions.md.`
- **After R10:** `S8` (`Account C`) → **Build #1**.

## Do not touch

`legacy-web/**`, signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
