# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Calm UX Audit:** [`docs/design/2026-11-28-calm-ux-audit-and-decisions.md`](design/2026-11-28-calm-ux-audit-and-decisions.md) | **`ADR-027` WOW Spec:** [`docs/design/2026-11-27-wow-effect-and-versioning-spec.md`](design/2026-11-27-wow-effect-and-versioning-spec.md)

- **Handoff Timestamp (UTC):** `2026-11-28T13:25:00Z`
- **Outgoing Account / Environment:** `Account: A` · Branch `fix/ritam-arc-and-day-color` (`CALM-UX-002` PR-B) · Linux Ubuntu 24.04 devbox
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Apple Developer Enrollment & Build #1 Target:** Paid, **waiting on Apple approval** (submitted `< 7` days ago; contact Apple Developer Support if still pending around `4 Dec 2026`). **Build #1 target:** `Apple approval + ~5 days` (via GitHub macOS-only pipeline after the `~1 Dec` reset; accepted risk — re-plan if quota ever blocks a hotfix).
- **Verified Baseline:** `WOW-001`..`004` (`ADR-027`, `SQLite v3` zero-DDL) + Xcode 26 / Swift 6.0 compile & XCUITest hardening + PR-A (`#69`) + **PR-B (`fix/ritam-arc-and-day-color`, `CALM-UX-002`)** — `151/151` Linux `@Test` cases across `28` suites, `419/419` bilingual keys, `54/54` WCAG pairs (plus chart-on-`background` enforcement), `63/63` hook & sensor tests, `check-site.py` PASS, strict `swift-format` & `swiftlint` clean.

## Completed in Current Session (`Account: A` — `CALM-UX-002` PR-B `fix/ritam-arc-and-day-color`)

1. **REQ-1 (B1) — Selected-Day Sleep Arc Centering (`RhythmClockRingLayout.swift`, `RhythmRadialClockView.swift`, `RhythmClockCanvas.swift`):**
   - Added pure `RhythmClockRingLayout` in `RhythmDomain` computing shared `side`, `centerX`/`centerY`, `labelMargin`, `outerRadius`, `innerHoleRadius`, `ringStep`, and `radius(forRingIndex:)`.
   - Added `RhythmClockRingLayoutTests.swift` (`+3` `@Test` cases -> `151/151` across `28` suites) covering today (ring `0`), older inner rings (`1..6`), out-of-bounds clamping, and non-square `GeometryReader` sizes (`340×300`, `300×340`).
   - Wired explicit `center` and `.frame(width: side, height: side)` across `RhythmClockCanvas`, the selected-day `RhythmAnimatedSleepArc` layer, `RhythmSleepArcShape` (removing `rect.midX`/`rect.midY` derivation), and `RhythmClockOverlayCanvas` so arcs sit exactly on their ring during and after the `draw` trim animation. `RhythmRingRenderer.swift` and export views remain untouched.
2. **REQ-2 (B2) — Distinct Day-Mode Day/Night Sleep Color (`NurseryTheme.swift`, `scripts/lint-copy.py`):**
   - Updated Day `chartDaySleep` from `#216052` to lighter sage `#4F8F7A` (**`3.45:1`** on `#F7F4EF` linen, **`3.66:1`** on `#FCFBF8` surface, **`2.23:1`** vs `#3B505C` night sleep — up from `1.15:1`). Night palette and Widget palette unchanged.
   - Extended `scripts/lint-copy.py` `check_palette_contrast` to fail if any chart token drops below `3.0:1` against `background` (`#F7F4EF` linen) as well as `surface`.

## Latest Verification Evidence

- **`./scripts/check.sh --base origin/main`, `python3 scripts/lint-copy.py`, `python3 scripts/check-docs-drift.py`, `swift test --package-path ios/LittleRhythmCore --parallel`, `swiftc -parse`:** Verified `exit 0` (`151/151` `@Test` cases in `28` suites, `419/419` keys, `54/54` WCAG pairs + background guard, `63/63` hook/sensor tests, strict `swift-format`/`swiftlint` clean).
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Live `xcodebuild test -scheme LittleRhythmApp`, `RhythmBackup` compilation, and Codemagic simulator captures (**Ritam Day + Night, >= 1.2 s after open, today + one older day**).
- **`BLOCKED (needs TestFlight on iPhone)`:** Physical 3 a.m. feel and Day/Night legibility on iPhone.

## Remaining Pre-Wave-1 UX Polish Queue (`Founder Decision #14` — In Order)

1. **S3 — PR-C (`Account A`) — `home-compact-live-strip`:** Single `elevatedSurface` (`~22 pt` radius, `0.5 pt` hairline, static `7 pt` dots), big digits on own line (`R1`), `Leva | Desna` toggle on nursing digits line, `[Zaustavi]` / `[Sačuvaj podoj]` + `48×48` `[•••]` sheet, newest-timer-on-top with larger digits, Night Calm tonal main buttons, and Rule `R2` on Home.
2. **S4 — PR-D (`Account A`) — `calm-copy-and-stale-hero`:** Quiet absolute date past `24 h` at `.title2` (+ pure `@Test` in `HomeDanasSummary`), localize `"Privatno"` / `"Arhivirano"` in `Localizable.xcstrings`, soften postcard `"Pozdrav od nas."`, single-line empty Home copy.
3. **S5 — PR-E (`Account A`) — `zapisi-filter-peek`:** Individual chip backgrounds + trailing peek margins on `HistoryFilterBar` (may fold into PR-D).
4. **Pre-Pilot Readiness Queue (`Founder Decision #13`):** Calm backup nudge + welcome warning (`Account A`), MetricKit crash signature in diagnostics summary (`Account B/A`), pilot kit + TestFlight metadata in `docs/pilot/` (`Account C`), privacy-page support-inbox fix (`Account C`).

## Single Recommended Next Mission

- **Next Chat (S3 · `Account: A`) — PR-C `home-compact-live-strip`:** Implement the compact single-surface Home active timer strip (`docs/design/2026-11-28-calm-ux-audit-and-decisions.md` §1 PR-C, `R1`/`R2`, Night Calm tonal buttons, zero DDL).

## Do-Not-Touch / Warnings for Next Agent

- **Light Freeze (`Founder Decision #13` + `#14`):** Only pilot-blocker fixes and the approved `PR-C -> PR-D -> PR-E` / Pre-Pilot `#2`–`#5` PRs; defer **Ritam Concept C** (`Founder Decision #15`), file splits, CloudKit spike + ADR, Pro, AI, screenshots, and legal/EU items until after the pilot.
- **Zero SQLite DDL Changes:** `PRAGMA user_version = 3` and `JSONBackupCodec.schemaVersion = 2` remain untouched through TestFlight Build #1.
- **No MacBook Available & Quarantine Intact:** Never ask the Product Owner for local Mac/Xcode commands, never touch `legacy-web/`, and never re-ask decided rows `1`–`15` in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md).
