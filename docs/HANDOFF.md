# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Calm UX audit](design/2026-11-28-calm-ux-audit-and-decisions.md)

- **Handoff** 2026-11-29 · Account A · PR #72 (`feat/home-compact-live-strip`, `CALM-UX-003`, rebased on `3bb9eac`)
- **Hardware** iPad + iPhone only. Use cloud simulator evidence and TestFlight for physical-device checks when available.

## Completed

Shipped **PR-C (`CALM-UX-003`: Home compact live timer surface)** in [PR #72](https://github.com/kljajic-luka/MaliRitam/pull/72) (zero DDL; Account C independently reviewed, blocking & minor findings fixed):
- **Unified quiet surface (`HomeLiveTimerSurface.swift`):** Running Sleep and Nursing timers share one `elevatedSurface` container (`20 pt` radius, `0.5 pt` hairline, static `7 pt` category ink dots, zero colored outlines or pulsing dots).
- **Newest-on-top ordering & R1 digits (`HomeLiveTimerOrdering.swift`, `LiveElapsedText.swift`, `HomeActiveSleepStrip.swift`, `HomeActiveFeedStrip.swift`):** Most recently started timer sits on top at `.largeTitle` rounded bold, older below at `.title2`; 1 Hz digits stay on their own line (`.contentTransition(.identity)`); `Leva | Desna` segmented toggle sits on the nursing digits line and stacks below at AX5.
- **Compact `•••` sheets + lossless Undo (`HomeLiveTimerMenuSheet.swift`, `EventService.swift`, `AppStore.swift`, `UndoBannerView.swift`, `CalmReviewPromptModifier.swift`):** Sleep location chips, `"Ispravi vreme početka"` (deferred on `onDismiss`), Nursing `Pauziraj/Nastavi`, and separated warning-ink discard backed by lossless `restoreSleepTimer`/`restoreFeedTimer` Undo + VoiceOver custom actions.
- **Night Calm tonal main buttons & Rule R2 (`NurseryTheme.swift`, `NurseryButtonStyles.swift`, `HomeDanasBlock.swift`, `scripts/lint-copy.py`):** Tonal dark fill + mint text + `0.5 pt` rim during `21:00–07:00` (WCAG AA checked in `lint-copy.py`); Danas hides the sleep row while sleep runs and collapses `"Poslednji podoj"` into a quiet row while nursing runs.

## Verification

- **PASS** Linux unified gate (`./scripts/check.sh --base origin/main`): `LittleRhythmCore` Swift Testing suite (including `HomeLiveTimerOrderingTests`), bilingual copy/WCAG/privacy/export compliance linter, docs drift, hook & static sensor suite, static site gate, `swift-format`, strict `SwiftLint`, and `swiftc -parse -swift-version 6`.
- **PASS** Account C fresh-context independent review (all 2 blocking & 2 minor findings fixed and re-verified).
- **BLOCKED (no Mac — iPad/iPhone only)** `xcodebuild`, iOS Simulator `XCUITest`, `performAccessibilityAudit()`, Codemagic simulator captures (both timers Night + Day, `•••` sheet open, after `Zaustavi` with Undo visible, AX5, Reduce Motion).
- **BLOCKED (needs TestFlight on iPhone)** Real-device 3 a.m. one-thumb reach and OLED glare comfort of Night Calm tonal buttons.

## Next single mission

**Account A — S4 (`PR-D` `calm-copy-and-stale-hero`):** Implement [`docs/design/2026-11-28-calm-ux-audit-and-decisions.md`](design/2026-11-28-calm-ux-audit-and-decisions.md) §1 PR-D (stale feed `> 24 h` quiet absolute date at `.title2` + `@Test` in `HomeDanasSummary`, localize `"Privatno"` / `"Arhivirano"` in `Localizable.xcstrings`, soften postcard `"Pozdrav od nas."`, 1-line empty Home copy; optionally fold PR-E `zapisi-filter-peek`). Check open PR #77 first if touching shared Undo/Home paths.
