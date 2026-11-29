# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Calm UX audit](design/2026-11-28-calm-ux-audit-and-decisions.md)

- **Handoff:** 2026-11-29 · Account A · branch `feat/calm-copy-stale-hero-and-filter-peek` (`CALM-UX-004`) · base `origin/main` (`c28a23e`)
- **Hardware:** iPad + iPhone only (no MacBook — never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **PR #77 (`c28a23e`, merged):** Rebased `codex/feed-saved-confirmation` cleanly onto `#72` / `#78` / `#79`, verified `./scripts/check.sh --base origin/main`, and squash-merged to `main`.
2. **PR-D + PR-E (`feat/calm-copy-stale-hero-and-filter-peek`, `CALM-UX-004`, zero DDL):**
   - **D1 Stale hero (`> 24 h`):** Added pure `HomeFeedHeroPresentation` + `HomeDanasSummary.feedHeroPresentation()` (`RhythmDomain`), `SerbianFormatter.formatAbsoluteShortDateTime(_:referenceDate:displayTimeZone:locale:)` (`"23. nov u 16:21"` / `"Nov 23 at 16:21"`, bypassing `"juče"`), `@Test` coverage in `CalmCopyAndStaleHeroTests`, and `.title2` stale rendering in `HomeDanasBlock` (hiding the start/end qualifier, disabling `.numericText()` on stale dates across both hero and Rule R2 compact feed rows).
   - **D2 Zapisi care row localization:** Confirmed PR #78 already moved `"Privatno"` and `"Arhivirano"` into `Localizable.xcstrings`, localized the last two `pick(...)` strings (`history.care.verbGiving` / `history.care.verbApplying`) in `HistoryTimelineRows.swift`, and removed `HistoryTimelineRows.swift` from `pick_allowlist` in `scripts/lint-copy.py`.
   - **D3 Postcard punctuation:** Changed `"Pozdrav od nas!"` to `"Pozdrav od nas."` across all 3 branches of `FamilyPostcardFormatter.swift` (with SwiftLint-clean helpers), added `@Test` assertions in `CalmCopyAndStaleHeroTests`, and synced + flagged it for the Serbian proofreader in `ios/CLINICAL_AND_COPY_REVIEW_PACK.md` §5.3.
   - **D4 Single empty-Home line:** Removed duplicate `homeDanasEmptyHint` (`"Još nema unosa za danas."`) from `HomeDanasBlock.swift`, keeping the single actionable hint under `"Poslednji zapisi"` (preserving existing UI tests).
   - **PR-E Zapisi filter peek:** Dropped the outer clipping capsule in `HistoryFilterBar.swift`, gave each chip its own `surface` capsule + `strokeBorder` beneath the sliding accent pill, and added `.contentMargins` (`20 pt` leading / `32 pt` trailing) so the trailing chip visibly peeks.

## Verification

- **PASS (Linux devbox):** `./scripts/check.sh --base origin/main`, `python3 scripts/check-docs-drift.py --base origin/main`, and `swiftc -parse -swift-version 6` across all modified/added Swift files (run `./scripts/check.sh` for live counts).
- **PASS (Fresh-Context Account C `/independent-review` + `/premium-ui` rubric):** **`APPROVE WITH MINOR NOTES` (`40/40`)** — all 3 minor notes resolved (`CalmCopyAndStaleHeroTests` citations, pre-merge status wording, and Rule R2 compact-row stale `allowsNumericTransition` guard).
- **BLOCKED (no Mac — iPad/iPhone only):** `xcodebuild`, iOS Simulator `XCUITest`, `performAccessibilityAudit()`, Codemagic simulator captures, and macOS-only `RhythmBackup` / `CoreTestRunner`.
- **BLOCKED (needs TestFlight on iPhone):** Real-device 3 a.m. glare, haptic feel, and one-thumb ergonomics.

## Next Single Mission

1. **Docs PR:** Commit `docs/design/2026-11-28-premium-polish-wave-plan.md` and append Founder Decision #16 to `docs/FOUNDER_DECISIONS.md` once the file text is provided in chat.
2. **Pre-Pilot Queue (`Founder Decision #13`, items `#2`–`#5`):** See [`docs/TASK_BOARD.md`](TASK_BOARD.md). Also update `LittleRhythmVisualQATests.swift` lines 54 & 73 (`"Spavanje je u toku"` / `"Dojenje u toku"` removed by PR #72) before the next Codemagic visual QA capture run.
