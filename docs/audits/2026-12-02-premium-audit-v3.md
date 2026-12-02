# Premium Audit v3: Post-Backlog Spec §9 Re-Score (Build #1)

> **Follows:** [Premium Audit v2](2026-12-02-premium-audit-v2.md) (mean 4.33, 9-item polish backlog + hedgehog memory CI) · **Spec:** [`../design/2026-11-29-build1-premium-redesign-spec.md`](../design/2026-11-29-build1-premium-redesign-spec.md) §9
> **Scope:** All 10 code-fixable items of Premium Audit v2 (`#1` merged in PR `#133` `f73be76`; `#2`–`#10` shipped in the consolidated Build #1 5/5 polish PR to conserve Codemagic minutes per founder instruction). **Zero SQLite DDL changes** (`SQLite v3` frozen).

## Verdict

Every **code-closable** row of Spec §9 (`1`, `2`, `3`, `4`, `5`, `6*`, `9`, `10`, `12`) is now implemented and independently reviewed to the **5/5** bar, pending one combined manual Codemagic `ios-screenshots` run on `main` after merge to capture all updated after-strips and run `09-mascot-memory`.

Only the physical-device rows (**7 Haptics**, **8 Mascot live feel**, **11 System surfaces**, and live **60/120 Hz hitches** in row **6**) remain at **4/5** until the founder completes the [R10 iPhone checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) on TestFlight Build #1. Per founder decision (2 Dec), the Mac Instruments rig RAM check in row 8 is substituted by automated Simulator `XCTMemoryMetric` (`09-mascot-memory`, `<= 12 MB` delta) in `ios-screenshots`.

## Rubric Re-Score (Spec §9)

| # | Row | v2 | v3 | What closed in v3 | Remaining gate |
|---|---|---:|---:|---|---|
| 1 | First-glance hierarchy | 4 | **5** | `#7` folded `Za smenu · ⋯ · ⚙` into one Home header row (`HomeHeaderBar.swift` + `RootView.swift`); `#5` replaced 5 empty dashes with one calm hedgehog card (`HomeEmptyStateCard.swift`, founder-approved mockup); `#3` added compact dual-timer mode (`HomeLiveTimerDensity.compactDual`, ~77 pt saved) so Danas stays above the pads with nursing + sleep running. | Combined `ios-screenshots` capture on `main`. |
| 2 | Colour and contrast | 4 | **5** | `#1` (PR `#133`, `f73be76`, `FD #23`): new installs default `autoNightHoursEnabled = true`, so Home stays Night v3 after a 3 a.m. welcome (`CircadianWelcomeTests` + `NightStaysNightStorageTests`). | Combined `ios-screenshots` (`05-night-belgrade-0317`). |
| 3 | Type | 5 | **5** | `#9` stacked Zapisi's sticky day summary on its own leading-aligned row under the date (`HistoryDayHeaderViews.swift`), removing ragged right-aligned wrapping. | Combined `ios-screenshots` (`10-zapisi-*`). |
| 4 | Ergonomics | 5 | **5** | Held; all `#3` compact dual-timer controls and `#7` circular header buttons preserve `>= 44 pt` minimum hit targets (`NotebookSpacing.minHitTarget`). | Holds. |
| 5 | Depth | 5 | **5** | Held; `#7` removed the duplicate top navigation toolbar capsule on Home. | Holds. |
| 6 | Motion | 4 | **4*** *(code 5)* | `#4` synchronized hero value, anchor, sub-line, Danas tiles, and `Poslednji zapisi` onto zero-delay `.select` motion with stable `ForEach` identity, `.clipped()` bounds, and in-place `.opacity` transitions (zero 60 ms lag, zero blank frame, zero header bleed); `#8` amended Spec §4 and wired `MotionResolver.resolveTabContentTransition` asymmetric tab fade (outgoing 70/80 ms, incoming 110/120 ms after 50/60 ms delay; RM 160 ms crossfade). | Combined `ios-screenshots` strips (`02-home-motion-tour`) + `BLOCKED (needs TestFlight on iPhone)` for live 60/120 Hz hitch check. |
| 7 | Haptics | 4 | **4** | Unchanged; patterns verified in Core/app code. | `BLOCKED (needs TestFlight on iPhone)` — nightstand feel pass. |
| 8 | Mascot | 4 | **4** | `#10` added `MascotMemoryUITests` (`XCTMemoryMetric`) + fail-closed `scripts/ci/check_mascot_memory.py` (`<= 12.0 MB` animated vs Reduce Motion) in `ios-screenshots` (`09-mascot-memory`), replacing the Mac Instruments check per founder decision. `#5` adds mascot-on-empty calm card (`FD #7`). | Combined `ios-screenshots` (`09-mascot-memory`) + `BLOCKED (needs TestFlight on iPhone)` for live mascot feel. |
| 9 | Copy | 4 | **5** | `#2` unified sleep-stop copy to `"Završi san"` / `"End sleep"` everywhere on Home, unified all 3 Danas tile labels to sentence case (keeping VoiceOver spoken phrases natural), and added a deterministic `check_home_copy_consistency` guard in `scripts/lint-copy.py`. | Human `sr-Latn` proofreader sign-off (`#2` and `#5` strings flagged). |
| 10 | Data viz | 5 | **5** | Held; `#6` added `0.9 s` ring draw-in settle before light/dark Ritam matrix screenshots. | Combined `ios-screenshots` (`08-ritam-*`). |
| 11 | System surfaces | 4 | **4** | Unchanged; 8h Live Activity rule, Tinted silhouette, StandBy, and widget intents intact. | `BLOCKED (needs TestFlight on iPhone)` — Lock Screen, Tinted, StandBy pass. |
| 12 | Accessibility | 4 | **5** | `#6` replaced stale toolbar index-0 Back tap with identifier/label lookup, added `0.6–0.7 s` tab-fade settle before Nauka/Zapisi audits, and dropped the fake `05-home-ax5` capture in favor of real-AX5 `R9AccessibilityUITests` (`07`/`08`). `#7` kept VoiceOver order and 1-tap Handoff access inside `home.header.menu`. | Combined `ios-screenshots` (`logs/journeys.tsv` all `0`). |

## Backlog Closure Map

| # | Item | Status | Verification |
|---:|---|---|---|
| 1 | Night stays Night (`FD #23`) | **Merged** (`PR #133`, `f73be76`) | Codemagic `ios-pr-check` PASS on `bb94e69`; `CircadianWelcomeTests` + `NightStaysNightStorageTests` PASS |
| 2 | One word, one case | **Implemented & reviewed** | `scripts/lint-copy.py` red-to-green (19 -> 0 violations); proofreader flag |
| 3 | Two timers compact at night | **Implemented & reviewed** | `HomeLiveTimerOrderingTests` red-to-green; ~77 pt vertical savings |
| 4 | Save and Undo move as one | **Implemented & reviewed** | Synchronized zero-delay `.select` motion + `.clipped()` stable `ForEach` |
| 5 | Calm first-run Home | **Implemented & reviewed** | Founder-approved mockup; `HomeEmptyStateCard.swift`; proofreader flag (`home.emptyState.message`) |
| 6 | All 8 journeys green (UI tests) | **Implemented & reviewed** | Back-button predicate, tab-fade audit settle, Ritam draw-in settle, fake AX5 dropped |
| 7 | One header row | **Implemented & reviewed** | Founder-approved mockup; `HomeHeaderBar.swift` + `homeNavigationChrome`; UI tests updated |
| 8 | Tab switch without double exposure | **Implemented & reviewed** | Spec §4 amended; `MotionResolverTests` red-to-green; asymmetric `RootView` transition |
| 9 | Zapisi day summary on its own row | **Implemented & reviewed** | `HistoryDayHeaderViews.swift` leading-aligned `VStack` |
| 10 | Hedgehog memory CI (`<= 12 MB`) | **Implemented & reviewed** | `MascotMemoryUITests.swift` + `check_mascot_memory.py` + `test-release-tools.py` red-to-green |

## Next Visual & Device Verification

1. **One combined `ios-screenshots` run on `main`** after merge (`codemagic.yaml` manual workflow, saving Codemagic minutes): confirms `logs/journeys.tsv` all `0`, `mascot-memory.json` delta `<= 12.0 MB`, and produces fresh before/after strips for rows 1–10 on the Vision canvas.
2. **TestFlight Build #1 (`v1.0.0-beta.1`) on physical iPhone:** closes rows 6 (hitches), 7 (haptics), 8 (mascot feel), and 11 (Lock Screen / Tinted / StandBy) via [`FOUNDER_IPHONE_SCRIPT.md`](../pilot/FOUNDER_IPHONE_SCRIPT.md) and [R10 Founder iPhone Checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md).
