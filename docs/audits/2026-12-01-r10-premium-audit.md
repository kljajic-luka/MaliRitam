# R10 Premium Audit (Build #1, spec §9)

> **Session:** R10 of [`../plans/2026-11-29-build1-premium-redesign-sessions.md`](../plans/2026-11-29-build1-premium-redesign-sessions.md) · **Spec:** [`../design/2026-11-29-build1-premium-redesign-spec.md`](../design/2026-11-29-build1-premium-redesign-spec.md) §9 · **Founder device pass:** [`../plans/2026-12-01-r10-founder-iphone-checklist.md`](../plans/2026-12-01-r10-founder-iphone-checklist.md)
> **Audited:** `main` at `df726a5` (all of R0–R9, R8b, S4–S7) plus the R10 fix PR. **Evidence:** Codemagic `ios-screenshots` builds `6b0f1c89` (first pass), `6b0f20c2` (screenshots on the final app code) and `6b0f2630` (suites after the test fixes) (Simulator, synthetic seed data only), Linux `./scripts/check.sh`, Core `swift test`, and source review.
> **Screenshots side by side with the B1 designs:** [canvas, Build #1 page, under the B1 designs](https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#artboard-R10Screens).

## Verdict

**Passes the R10 gate: mean 4.67, lowest row 4.** Build #1 matches the B1 designs on every screen the Simulator can show: one hero focal point, pinned 64 pt pads in the thumb zone, Night v3 ink, soft Danas tiles, the Concept C ring and New York in Nauka. At AX5 the pads stack, the hero drops the hedgehog, and nothing clips in Serbian or English. Rows 6, 7, 8 and 11 hold at 4 until the founder iPhone pass, because their feel can only be judged on a real phone.

## Rubric (1–5; gate: mean ≥ 4.6, no row < 4)

Scores are for what a Simulator, Linux and the source can prove. Feel-based rows (haptics, mascot life, Lock Screen, Tinted/StandBy) also need the founder iPhone pass; a **No** there reopens the row.

| # | Row | Score | Evidence |
|---|---|---|---|
| 1 | First-glance hierarchy | 5 | Screenshots `03-home-populated-light/dark`, `04-home-active-sleep-and-feed-dark`: hero, Danas, 3 last entries, pads. No card soup. |
| 2 | Colour and contrast | 5 | `DesignTokens.swift` / `NurseryTheme.swift` match spec §1 (`#D2CEC4`, `#7A3518`, `#F7EED4`); `lint-copy.py` checks every Day/Night text pair ≥ 4.5:1. |
| 3 | Type | 5 | Tabular numbers on hero and tiles, New York article body (`R9-reader-AX5-sr`), no truncation at AX5 (`R9AccessibilityUITests` pass). Night captions fixed below. |
| 4 | Ergonomics | 5 | Pads 64 pt above the tab bar, stacked at AX3+ (R9 tests assert height and reach); continuous concentric corners. |
| 5 | Depth | 5 | Plum two-layer shadows by day, rims and no shadows at night, glass only on the tab bar and Undo pill (`RitamFloatingTabBar`, `UndoBannerView`). |
| 6 | Motion | 4 | §4 tokens and Night/Reduce Motion variants in `MotionResolverTests`; 0 ms save. Hitches and interruptibility: device. |
| 7 | Haptics | 4 | 6 patterns + purr with Night Calm values in `HapticPatternsTests`; no `AVAudio`. Feel on a nightstand: device. |
| 8 | Mascot | 4 | `MascotDirectorTests`; art 9.2 MB of the 10 MB budget; offscreen pause and Reduce Motion stills in code. Rig RAM needs Instruments; V1/V2/V5/V6 run on the rig, not clips. |
| 9 | Copy | 5 | `lint-copy.py`: full sr/en parity, CLDR plurals, zero `!`, no streak or guilt words. New strings still wait for the human proofreader. |
| 10 | Data viz | 5 | Arc / dot / tick encoding, midnight bridging and Belgrade DST in `RhythmConceptCTests` / `RhythmConceptCGeometryTests`; ring cached in an `Equatable` subview. |
| 11 | System surfaces | 4 | 8-hour phases in `LiveActivityPhaseTests`; sanitized projection in `WidgetProjectionStoreTests` / `WidgetQuickLogTests`. Lock Screen, Tinted, StandBy: device. |
| 12 | Accessibility | 5 | Xcode audits pass on Welcome, Home, Nauka, reader and Ritam at AX5 (sr Day, en Night) and in the Reduce Motion tour; `accessibilityInputLabels` on the 3 pads. Live VoiceOver order: device. |

## Fixed in R10 (one PR)

- **Night captions ≥ 13 pt (row 3, spec §2).** 36 app captions still used 11–12 pt `.caption` / `.caption2` at night, including the Undo pill count, the hint strip's arrow and close glyphs, Zapisi day headers and badges, the feed "next side" badge and Settings captions. The Ritam ring's 00/06/12/18 hour labels (a fixed 12 pt) now draw at 13 pt at night (found by the independent review). They now go through one `.calmCaption(...)` modifier (`ios/LittleRhythmApp/Design/Typography.swift`): unchanged by day, `.footnote` (13 pt) at night. `scripts/lint-copy.py` rejects any new `.caption` / `.caption2` font form or fixed `.system(size:)` below 13 in app UI (comments ignored) (red-to-green proven locally). The Ritam export image is exempt (never a Night screen).
- **Screenshot coverage (R10 plan).** `ios-screenshots` now also runs `R9AccessibilityUITests` (AX5 · Serbian Day and AX5 · English Night: Welcome, Home, Nauka reader, Ritam, each with an Xcode accessibility audit), with a 45-minute budget.

- **Manual screenshot suites green again.** They had been red since the R5 floating tab bar: the tour still looked for the system tab bar, the "covered by the dock" audit rule measured from the pads instead of the dock's top (so a row under the first-log hint strip read as low contrast), and the hint's planned move into the scroll view at AX3+ read as "Dynamic Type unsupported". Tests now use the `primary.tab.*` ids, measure from the dock top, tap the Undo pill once it is hittable, and retry a timed-out Xcode audit once. No app behaviour changed for these. Result on build `6b0f2630`: the AX5 pair, the screenshot matrix, the Reduce Motion tour and the Night tour pass. Three flow tests stay red: XCUITest never reports the Undo pill as hittable (now tapped by coordinate, not yet re-run), and the Xcode audit intermittently times out or flags the tab bar's `Zapisi` label. These suites are manual-only and not part of `ios-pr-check`. They are tracked in tech debt, and the pill's real behaviour is in the founder checklist (step 7).

## Checked and left as is

- Danas tile units are lowercase ("1 hranjenje", "1 mokra pelena") while the sleep tile reads "Spavanje". This is the plural unit after the number, not a label, so it stays.
- The 2×2 tab bar and stacked pads fill about half the screen at AX5. That is the intended AX5 layout (spec §6.1), and the content above still scrolls.

## Post-pilot tech debt (bigger than R10's budget)

Tracked in [`../TECH_DEBT.md`](../TECH_DEBT.md) under "R10 premium audit":

- One source of truth for copy (`Localizable.xcstrings` vs inline `L10n`), pruning legacy keys.
- AI clips for V1/V2/V5/V6 if the art arrives within the 10 MB budget.
- Instruments pass for rig RAM and hitches, plus the layered Icon Composer icon (both need a Mac).
- Zapisi's day summary wraps right-aligned into two ragged lines; give it its own row.

## Still `BLOCKED (needs device)`

Everything in the [founder iPhone checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md): haptic feel on a nightstand, hedgehog life and tap, 9-hour sleep Live Activity and the 7 h 45 min calm card, Lock Screen `Završi san`, widgets in Tinted and StandBy red mode, live VoiceOver order, Voice Control on the 3 pads, Smart Invert, first log under 20 s, S6 diagnostics share. Instruments RAM ≤ 12 MB for the rig stays a Mac-only check (`BLOCKED (no Mac — iPad/iPhone only)`).
