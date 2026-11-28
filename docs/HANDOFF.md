# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Calm UX Decisions:** [`docs/design/2026-11-28-calm-ux-audit-and-decisions.md`](design/2026-11-28-calm-ux-audit-and-decisions.md) | **`ADR-027` WOW Spec:** [`docs/design/2026-11-27-wow-effect-and-versioning-spec.md`](design/2026-11-27-wow-effect-and-versioning-spec.md)

- **Handoff Timestamp (UTC):** `2026-11-28T13:15:00Z`
- **Outgoing Account / Environment:** `Account: C` · Branch `docs/calm-ux-audit-decisions` (`CALM-UX-000`, docs/governance-only PR) · Linux Ubuntu 24.04 devbox
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Apple Developer Enrollment & Build #1 Target:** Paid, **waiting on Apple approval** (submitted `< 7` days ago; contact Apple Developer Support if still pending around `4 Dec 2026`). **Build #1 target:** `Apple approval + ~5 days` (via GitHub macOS-only pipeline after the `~1 Dec` reset; accepted risk — re-plan if quota ever blocks a hotfix).
- **Verified `main` Baseline (`34102ec` `#69`):** `WOW-001`..`004` (`ADR-027`, `SQLite v3` zero-DDL) + Xcode 26 / Swift 6.0 compile & XCUITest / a11y audit hardening (`#64–#66`) + **PR-A `#69` (`fix/ux-p0-bugfix-sweep`)** — `148/148` Linux `@Test` cases across `27` suites, `419/419` bilingual keys, `54/54` WCAG pairs, `63/63` hook tests, `check-site.py` PASS, strict `swift-format` & `swiftlint` clean.

## Completed in Current Session (`Account: C` — `CALM-UX-000`)

1. **Decision Doc & Mockup Assets Committed (`docs/design/2026-11-28-calm-ux-audit-and-decisions.md` + `docs/design/assets/2026-11-28/*.png`):**
   - Committed the 2026-11-28 Calm UX audit & decisions document plus all 4 reference mockups (`mockup-home-live-strip.png`, `mockup-home-sleep-menu.png`, `mockup-ritam-concept-c.png`, `mockup-ritam-arc-tapped.png`) with verified relative links.
2. **Founder Decisions #14 & #15 Synced (`docs/FOUNDER_DECISIONS.md`):**
   - Updated Row `#14` (`Calm UX Wave — pre-pilot scope`) to match §1 verbatim (PR-A `#69` shipped, PR-B `ritam-arc-and-color-fix` dropping the earlier clarity polish, PR-C newest-timer-on-top & `21:00–07:00` tonal main buttons, PR-D, PR-E, and pilot-kit Ritam + Day-7 caregiver questions).
   - Appended Row `#15` (`Ritam Concept C — post-pilot direction`, §2), explicitly stating that it amends `#11` / `ADR-027` (`WOW-002`: solar rim moves to Sticker/Razglednica exports only), supersedes the `v1.1` Clock Scrub loupe (inline center tap detail), and keeps midnight as the counting boundary (`"Noćas · od 18:00"` is a display window only).
3. **Craft Rules R1/R2, Visual Gate & Doc-Drift Fixes:**
   - Added **R1** (live-digit width safety + `.contentTransition(.identity)` on 1 Hz timers) and **R2** (one "in progress" signal) to `.agents/rules/little-rhythm-ios-guardrails.md` and `.agents/skills/premium-ui/SKILL.md`, plus the NO-list live-digit check and §7 Codemagic Day/Night (`>= 1.2 s` post-settle) visual gate.
   - Fixed stale `"8-second"` -> `4.5 s` (`9.0 s` VoiceOver/AX) and marked §2.2 active-timer sketch superseded by PR-C in `ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md`.
   - Added the exact `+1` ADR-precedence line to `AGENTS.md` and added a `<= 40`-line `pick("...")` literal guard (with 15-file allowlist) to `scripts/lint-copy.py` (`0` Swift changes, `ios/CHANGELOG.md` and `ios/DECISIONS.md` untouched).

## Latest Verification Evidence

- **`./scripts/setup-linux-swift.sh`, `./scripts/check.sh --base origin/main`, `python3 scripts/lint-copy.py`, `python3 scripts/check-docs-drift.py`, `python3 scripts/hooks/test-hooks.py`:** Verified `exit 0` on `docs/calm-ux-audit-decisions` (`0` Swift changes).
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Live `xcodebuild test -scheme LittleRhythmApp` and `RhythmBackup` compilation.
- **`BLOCKED (needs TestFlight on iPhone)`:** Physical 3 a.m. feel and thumb reach; visual confirmation via Codemagic Day/Night simulator re-run on iPad.

## Remaining Pre-Wave-1 UX Polish & Pre-Pilot Queue (`Founder Decision #14` & `#13` — In Order)

1. **PR-B (`Account A`) — `ritam-arc-and-color-fix`:** Explicit `center` + `side × side` framing on `RhythmClockCanvas` / `RhythmRadialClockView` + pure geometry `@Test`, plus lighter sage Day `chartDaySleep` (`#4F8F7A` candidate, `>= 3:1` in `scripts/lint-copy.py`). *(Earlier clarity polish dropped.)*
2. **PR-C (`Account A`) — `home-compact-live-strip`:** Single `elevatedSurface` live strip, digits on own line (`R1`), `Leva | Desna` toggle on nursing digits line, `[Zaustavi]` / `[Sačuvaj podoj]` + `48×48` `[•••]` sheet, newest-timer-on-top with larger digits, Night `21:00–07:00` tonal main buttons, and Rule `R2` on Home.
3. **PR-D (`Account A`) — `calm-copy-and-stale-hero`:** Quiet absolute date past `24 h` at `.title2` (`@Test` in `HomeDanasSummary`), localize `"Privatno"` / `"Arhivirano"` in `Localizable.xcstrings`, `"Pozdrav od nas."`, single-line empty Home copy.
4. **PR-E (`Account A`) — `zapisi-filter-peek`:** Per-chip backgrounds + trailing peek margins on `HistoryFilterBar` (may fold into PR-D).
5. **Pre-Pilot Readiness Queue (`Founder Decision #13`):** Calm backup nudge + welcome warning (`Account A`), MetricKit crash signature in diagnostics summary (`Account B/A`), pilot kit + TestFlight metadata in `docs/pilot/` with §1 Ritam & Day-7 caregiver questions (`Account C`), privacy-page support-inbox fix (`Account C`).

## Single Recommended Next Mission

- **Next Chat (`Account: A`) — PR-B `ritam-arc-and-color-fix`:** Fix selected-day sleep-arc centering on the radial clock (`RhythmClockCanvas.swift` / `RhythmRadialClockView.swift` with explicit `center` + `side × side` frame + pure geometry `@Test`) and lighten Day `chartDaySleep` in `NurseryTheme.swift` (`#4F8F7A` candidate, verified in `scripts/lint-copy.py` WCAG pairs; zero DDL, no clarity polish).

## Do-Not-Touch / Warnings for Next Agent

- **Light Freeze (`Founder Decision #13` + `#14`):** Only pilot-blocker fixes and the approved `PR-B -> PR-C -> PR-D -> PR-E` / `#2`–`#5` polish PRs; defer post-pilot **Ritam Concept C** (`Founder Decision #15`, `/brainstorm` later), file splits, CloudKit spike + ADR, Pro, AI, screenshots, and legal/EU items until after the pilot.
- **Zero SQLite DDL Changes:** `PRAGMA user_version = 3` and `JSONBackupCodec.schemaVersion = 2` remain untouched through TestFlight Build #1.
- **No MacBook Available & Quarantine Intact:** Never ask the Product Owner for local Mac/Xcode commands, never touch `legacy-web/`, and never re-ask decided rows `1`–`15` in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md).
