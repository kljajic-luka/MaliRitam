# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness gate](pilot/READINESS.md) · [Premium Audit v2](audits/2026-12-02-premium-audit-v2.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-02 · Account A · Audit v2 backlog PR #1 (`Night stays Night`, `Founder Decision #23`, `Founder Decision #24`, `ADR-037`) on `fix/audit-v2-pr1-night-stays-night` (base `de482cf`), `0` SQLite DDL / `0` new copy keys.
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Night stays Night (`Founder Decision #23`, `ADR-037`):** Changed `UserPreferences.init` default `autoNightHoursEnabled: Bool = true` in `ios/LittleRhythmCore/Sources/RhythmDomain/Models.swift` so new installs (and `eraseAllData()` resets) stay Night v3 (`21:00–06:29`) on Home after a night-time welcome instead of switching to Day. Kept `UserPreferences.init(from decoder:)` fallback as `?? false`, so existing installs and older backups preserve their saved choice. Header moon/sun toggle (`QuickThemeOverride`) still overrides until the next `07:00` or `21:00` boundary and clears on re-toggle.
2. **Tests & CLI contract:** Updated/expanded `CircadianWelcomeTests.swift` (verified RED before the default change, GREEN after) covering fresh-install Night continuity (`03:17` onboarding & post-onboarding), `20:59`/`21:00`/`06:29`/`06:30`/`08:30` boundaries, explicit `.day`/`.night` preference precedence, moon/sun `toggledOverride` + expiry, explicit-`false` and legacy missing-key JSON decoding, and fresh `SQLiteEventStore` + `eraseAllData()` defaults. Extended `CoreTestRunner/main.swift` (`wow_circadian_welcome_and_onboarding_night_override`) to match.
3. **2 Dec Founder Decisions (`Founder Decision #24`) & Living Docs:** Recorded in `docs/FOUNDER_DECISIONS.md` (Row #24), `ios/DECISIONS.md` (`ADR-037`), `ios/CHANGELOG.md` `[Unreleased]`, `docs/PROJECT_STATE.md`, `docs/TASK_BOARD.md`, and `docs/TECH_DEBT.md`:
   - Complete every code-fixable Audit v2 item **before Build #1** in exact order: **#1 Night stays Night** → **#2 one word, one case** → **#6 all 8 journeys green (tests only)** → **#4 save and Undo move as one** → **#3 two timers at night** → **canvas mockups for #5 calm first-run Home + #7 one header row approved before code** → **#8 tab switch without double exposure** → **#9 Zapisi day summary on its own row**.
   - Once TestFlight works, the founder runs the existing [R10 iPhone checklist](plans/2026-12-01-r10-founder-iphone-checklist.md) (alongside [`pilot/FOUNDER_IPHONE_SCRIPT.md`](pilot/FOUNDER_IPHONE_SCRIPT.md)); no separate Audit v2 device checklist.

## Verification

- **PASS (Linux):** `./scripts/check.sh --base origin/main` (full `LittleRhythmCore` Swift 6.3.2 tests, `lint-copy.py`, `check-docs-drift.py`, `test-release-tools.py`, `check-site.py`, diff-scoped strict SwiftLint).
- **Codemagic `ios-pr-check`:** Runs automatically on PR push (`Founder Decision #20`: zero bypass for Swift PRs).
- **BLOCKED (manual Codemagic trigger / external Claude.ai canvas):** `ios-screenshots` is manual-only on Codemagic (no Codemagic API token in Antigravity VM) and the [Vision canvas board](https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#artboard-AuditV2Backlog) is a Claude.ai artifact. Trigger `ios-screenshots` on the PR branch (or `main` after merge) and place the new `05-night-belgrade-0317` capture into PR #1's `"After"` slot on the canvas board.
- **BLOCKED (needs device / no Mac):** Founder iPhone R10 checklist + data-safety script wait for TestFlight Build #1; Instruments rig RAM waits for a Mac (`BLOCKED (no Mac — iPad/iPhone only)`).

## Open External & Device Gates (unchanged)

- Apple Developer approval → 7 GitHub Secrets → tag `v1.0.0-beta.1` (after Audit v2 polish PRs per `FD #24`) → TestFlight upload; `maliritam.com` + `support@maliritam.com` check; founder iPhone script + existing R10 checklist; proofreader and pediatrician sign-offs. See [`pilot/READINESS.md`](pilot/READINESS.md).

## Next Single Mission

- **`Account A — Audit v2 backlog PR #2: One word, one case`** (per `Founder Decision #24` order): change the running sleep timer button on Home from `"Zaustavi"` to `"Završi san"` / `"End sleep"` so Home uses one phrase for one action, align Danas tile label casing to one consistent rule, add `lint-copy.py` guard + bilingual `sr-Latn`/`en` parity tests, flag new/changed strings for proofreader.

## Do not touch

`legacy-web/**`, signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
