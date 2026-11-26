# Calm Premium (`ADR-024`) Release-Candidate Audit — Session 13 (`PREMIUM-QA-013`)

- **Audit Date (UTC):** `2026-11-26`
- **Audited `main` Baseline:** `90a95ea` (`#44` Session 12 Calm Premium sweep `a5d1201` + `#45` static `maliritam.com` site `90a95ea`)
- **Account / Lane:** `Account: C` (Governance / Independent QA Audit — `0` Swift changes)
- **Audit Mode:** **Code-Level Spec & Invariant Audit** (per Founder Decision on `2026-11-26`: monthly GitHub Actions `$0` quota has not reset yet, so **zero** Tier 4 macOS runs were triggered).
- **Honesty Gate:**
  - Every visual screenshot, Simulator `XCUITest`, `performAccessibilityAudit()`, Xcode 26.6 build, `RhythmBackup` test, `audit_copy_and_release.sh` Release binary check, and Simulator motion video item below is **`BLOCKED (no Mac — iPad/iPhone only)`** until the Actions quota resets (~1 December 2026, `Europe/Belgrade`).
  - Every real-hand tactile feel, 3 a.m. dark-room OLED glare comfort, and one-thumb reach check is **`BLOCKED (needs TestFlight on iPhone)`** (tracked in [`ios/QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md) §6).
- **Release Numbering Note:** Per `FOUNDER_DECISIONS.md` Row 7 & `ADR-024`, **Build #1** is Luka's first Calm Premium TestFlight build on physical iPhone (3–5 nights), feeding directly into **Session 14** ("last 40%" polish) before **Build #2** goes to the first 10–30 pilot mothers in Serbia.

---

## 1. Tier 4 Visual & Motion Video Evidence Matrix (`REQ-1`)

**Tier 4 Workflow Run:** **NOT TRIGGERED** (`$0` budget respected — monthly Actions quota exhausted; latest push run `45818696958` failed in `3s` on billing limit).

Once the Actions quota resets (~1 Dec 2026), run **ONE** manual dispatch and download artifacts:
```bash
gh workflow run ios-ci.yml -R kljajic-luka/MaliRitam --ref main -f run_simulator_qa=true
# After green completion:
gh run download <RUN_ID> -R kljajic-luka/MaliRitam -n little-rhythm-visual-qa-screenshots -D /tmp/tier4-rc
```

### 1.1 Screenshot Matrix (`ios/LittleRhythmUITests/LittleRhythmVisualQATests.swift` — 11 Scenarios / 13 PNGs)

| # | Scenario / Artifact Filename | Screen Covered | Visual Evidence Status |
|---:|---|---|---|
| 01a | `01-onboarding-light.png` | Onboarding Step 1 (`wave` mascot, Day) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 01b | `01-onboarding-dark.png` | Onboarding Step 1 (`wave` mascot, Night v3) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 02a | `02-home-empty-light.png` | `Početna` empty day (`HomeEmptyMascotSlot` + empty ledger, Day) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 02b | `02-home-3day-gap-light.png` | `Početna` sparse 3-day gap (no fake zeros, Day) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 03a | `03-home-populated-light.png` | `Početna` populated (`Danas` + 3 tinted tiles + 3-row ledger, Day) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 03b | `03-home-populated-dark.png` | `Početna` populated (Night v3 `#101413`) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 04 | `04-home-active-sleep-and-feed-dark.png` | `Početna` dual active Sleep + Breastfeeding timer strips (Night v3) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 05 | `05-home-ax5-accessibility-light.png` | `Početna` `AX5` Dynamic Type reflow (Day) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 06 | `06-feed-sheet-quick-and-timer-dark.png` | `FeedCaptureSheet` dual-side nursing timer (Night v3) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 07 | `07-home-saved-undo-and-error-states.png` | `Početna` post-save `UndoBannerView` (`Sačuvano · Poništi`) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 08a | `08-ritam-clock-and-charts-light.png` | `Ritam` 24h concentric clock + day strip + breakdown (Day) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 08b | `08-ritam-clock-dark.png` | `Ritam` 24h concentric clock (Night v3) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 09 | `09-nauka-decoder-and-cards-light.png` | `Nauka` Blumberg decoder + shared research ledger (Day) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 10 | `10-zapisi-day-grouped-and-care-light.png` | `Zapisi` sticky day-grouped ledger + filter bar + `Dnevna nega` (Day) | `BLOCKED (no Mac — iPad/iPhone only)` |
| 11 | `11-handoff-checkup-postcard-light.png` | `FamilyPostcardSheet` via `Pregledi` menu (Day) | `BLOCKED (no Mac — iPad/iPhone only)` |

### 1.2 Simulator Motion Video (`ios/LittleRhythmUITests/MotionTourUITests.swift` -> `tier4-<SHA>.mp4`)

| Tour / Segment | Interactions Recorded | Video Timestamp / Evidence Status |
|---|---|---|
| `testCalmPremiumMotionTourAndTabAccessibilityAudits` | Home launch `appear` stagger -> quick Feed 2-tap `press`/`celebrate` -> `UndoBannerView` -> nursing timer `matchedGeometryEffect` side switch + save -> 4 native Liquid Glass tab switches (`.fill` + `.symbolEffect(.bounce)`) -> `Ritam` clock `draw` + day strip + `RhythmDaySegmentsSheet` -> `Zapisi` sliding filter pill + row menu | `BLOCKED (no Mac — iPad/iPhone only)` |
| `testOnboardingAndEmptyStateMascotMotionTour` | Onboarding Steps 1->2->3 (`wave` -> `privacy` -> `idle` + `.tab` directional step transition) -> Skip -> empty `Početna` -> empty `Ritam` (`.sleeping`) -> empty `Zapisi` (`.resting`) | `BLOCKED (no Mac — iPad/iPhone only)` |
| Reduce Motion Video Pass | Verify zero springs, zero slides, static mascot, instant `draw`, `0.2 s` checkmark crossfade | `BLOCKED (no Mac — iPad/iPhone only)` *(Note: `MotionTourUITests` currently runs with Reduce Motion OFF only — see Fix #15 or verify physically on iPhone per `QA_DEVICE_RUNBOOK.md` §6.2.)* |

---

## 2. Screen-by-Screen Rubric Scoring & Anti-AI Audit (`REQ-2`)

**Scoring Rules (`premium-ui` skill):** `1–5` per dimension (`>= 4/5` passes; `<= 2/5` blocks launch).
- All scores below are **code-level spec audits** against `ADR-024`.
- **Visual rendering / pixel alignment / motion fluidity:** `BLOCKED (no Mac — iPad/iPhone only)` across all rows.
- **Physical haptics feel & 3 a.m. OLED comfort:** `BLOCKED (needs TestFlight on iPhone)` across all rows.

| Screen / Surface | Motion | Haptics *(spec only)* | Type | Color | Icons | Mascot / Illus. | Copy | A11y | Code-Level Notes & Key Gaps |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| **1. Shell, Bootstrap & Privacy Shield** (`RootView.swift`, `LittleRhythmApp.swift`) | 4 | 5 | 4 | 3 | 5 | 2 | 5 | 4 | Native iOS 26 Liquid Glass tab bar `.fill` + single bounce + `.haptic(.tabChange)` clean. **Gaps:** `RootView.swift:55` uses bare `ProgressView()` instead of `MascotView(.resting)`; `LittleRhythmApp.swift:26,31,36` `UISegmentedControl.appearance()` still has Night v2 RGB (`#121817`/`#E6EEE9`/`#9FD9C2`); native `TabView` omits custom `28 pt` page slide (idiomatic for iOS 26 Liquid Glass — document/accept). |
| **2. Onboarding (3 Steps)** (`OnboardingView.swift`, `OnboardingStepViews.swift`) | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | Strongest surface in the app: Ellie-style 3-step flow, `.wave` -> `.privacy` -> `.idle` gouache hedgehog 02, directional `.tab` transition with Reduce Motion `.opacity` fallback, `.haptic(.selection)`, optional nickname/birth date + clear Skip, `>= 44/52 pt` targets, full `AX5` reflow. |
| **3. `Početna` — Empty / First Day** (`HomeView.swift`, `HomeDanasBlock.swift`, `HomeRecentEntriesSection.swift`) | 4 | 5 | 4 | 5 | 5 | 3 | 3 | 5 | Respects clean 2-tap surface + `hasActiveTimer` single-continuous-animation guard. **Gaps:** `HomeEmptyMascotSlot` (`HomeDanasBlock.swift:216–263`) still uses bespoke pre-S11 `Image(assetName)` without `SleepingDriftDots` instead of `MascotView(.sleeping)`; day-1 screen echoes *"no entries yet"* twice (`HomeDanasBlock` + `HomeRecentEntriesSection`). |
| **4. `Početna` — Populated & Active Timers** (`HomeDanasBlock.swift`, `HomeQuickCaptureActions.swift`, `HomeActive*Strip.swift`) | 5 | 4 | 4 | 5 | 4 | 5 | 3 | 5 | First-appear-only stagger (`HomeLaunchAppearanceState`), max 1 pulsing `timerActive` dot (`allowPulse: activeSleep == nil`), `.heroNumber` timers, clean mascot-free logging surface. **Gaps:** `HomeDanasBlock.swift:84–93` renders `"Danas · 2 danas"` / `"Today · 2 today"` duplicate word; `HomeQuickCaptureActions.swift:108` mixes `.titleRounded` (Feed) with SF Pro `.headline` (Diaper/Sleep); `AppStore.swift:653,672,690` legacy `playSoftTick` overlaps with view haptics. |
| **5. Capture Sheets, `SaveMomentButton` & `UndoBannerView`** (`Feed/Diaper/Sleep/EditActiveSleep*.swift`, `SaveMoment.swift`, `UndoBannerView.swift`) | 5 | 3 | 5 | 5 | 5 | 5 | 5 | 5 | SQLite commits **before** `celebrate` (`plus -> checkmark`, `<= 0.7 s`, Night Calm damped, `0.2 s` Reduce Motion fallback); `UndoBannerView` uses `appear` slide-up cleanly. **Gaps:** Nursing timer side switch & pause fire both view `.haptic(.selection)` (`FeedNursingSideButtons.swift` / `FeedNursingTimerSection.swift`) and legacy `AppStore.swift:653,672,690` `playSoftTick`; `SaveMomentButton` `420 ms` hold needs real-thumb 3 a.m. feel test. |
| **6. `Ritam` (24h Clock, Day Strip, Segments & 7-Day Charts)** (`RitamView.swift`, `Rhythm*.swift`) | 4 | 5 | 5 | 5 | 5 | 5 | 4 | 5 | Hero 24h concentric clock uses `draw` trim (`0.7 s`, `0.03 s` stagger), circular hit-tested center button (`CircularPressableButtonStyle`), sliding `matchedGeometryEffect` day strip (`>= 44 pt`), `.sleeping` empty state, sparse `"—"` honesty. **Gaps:** 7-day Swift Charts (`RhythmWeeklyCharts.swift`, `RhythmFeedAndDiaperCharts.swift`) lack `draw` reveal; `RitamView.swift:116–118` legend uses inline `pick(...)` instead of `L10n`. |
| **7. `Zapisi` (Ledger, Filters & Empty States)** (`HistoryView.swift`, `HistoryFilterBar.swift`, `HistoryTimelineRows.swift`) | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | Sticky day-grouped `20 pt` ledger with hairline dividers, category-tinted circular chips, sliding `Capsule` filter pill (`select` + `.haptic(.selection)`), visible `ellipsis` menu + swipe shortcut + `.destructiveConfirm` haptic, and `.resting`/`.searching`/`.privacy` `EmptyStateView` states. |
| **8. `Nauka` (Blumberg Decoder & Research Cards)** (`NaukaView.swift`, `Nauka/*.swift`) | 4 | 5 | 5 | 5 | 5 | 3 | 4 | 5 | Clean Layer-2 separation, inline citations + disclaimer beside every card, `ScienceFlowLayout` + `AX5` vertical stack, rounded reading minutes. **Gaps:** `NaukaArticleCard.swift:83` uses `.buttonStyle(.plain)` (zero `press` scale feedback); `mascot_reading_day/night` assets sit unused in `Assets.xcassets/Mascot/`; inline `pick(...)` strings remain in `NaukaBlumbergDecoderSection.swift:35,92`. |
| **9. Settings, Feedback, Postcard, Backup & Care Sheets** (`UtilitySheets.swift`, `FeedbackSheet.swift`, `FamilyPostcardSheet.swift`, `BackupImportSheets.swift`, `CareTherapyViews.swift`) | 3 | 4 | 3 | 4 | 4 | 2 | 4 | 4 | `FeedbackSheet`, `FamilyPostcardSheet`, `SettingsNightHelpersSection`, `SettingsLegalLinksSection` are crisp (`press`, symbol replace on Copy, zero-PII). **Gaps:** `BackupImportSheets.swift:250,431,613,718` shows zero loading/mascot feedback during 600k-iteration PBKDF2 crypto; plain-text empty cards in `CareTherapyViews.swift:444` and `UtilitySheets.swift:106,372`; literal `cornerRadius: 8/10/12` in parked mega-files (`CareTherapyViews`, `UtilitySheets`, `BackupImportSheets`); non-rounded `.headline` section headings in `UtilitySheets.swift`. |
| **10. Widgets & Lock Screen Live Activities** (`LatestLedgerWidget.swift`, `FeedLiveActivityWidget.swift`, `SleepLiveActivityWidget.swift`) | 5 *(N/A)* | 5 *(N/A)* | 4 | 3 | 5 | 5 *(excluded per ADR-024)* | 5 | 5 | `LatestLedgerWidget.swift` matches Night v3 (`#101413`) and reads only sanitized `WidgetProjection.json`; Live Activities enforce `.requiresAuthentication`, `supportedModes = .background`, and native `Text(timerInterval:)`. **Gaps:** `FeedLiveActivityWidget.swift:59–64` and `SleepLiveActivityWidget.swift:44–47` still hardcode **Night v2** colors (`#121817`, `#171F1D`, `#E6EEE9`, `#A1B3AA`, `#9FD9C2`, `#2B3835`) and `cornerRadius: 10`. |

### 2.1 Anti-AI Checklist Audit (`premium-ui` Skill)

- [x] **Zero AI gradients, neon accents, or floating blur blobs:** `0` hits for `LinearGradient` / `RadialGradient` / `AngularGradient` / `MeshGradient` / custom `.material` blurs across `ios/LittleRhythmApp` and `ios/LittleRhythmWidgets` (only the native iOS 26 Liquid Glass tab bar).
- [x] **Zero card-wall / shadow spam:** `0` `.shadow(` calls; ledgers share one `20 pt` surface with `1 pt` hairlines.
- [x] **Zero bare `.animation(_:)` calls:** `0` un-valued `.animation(` modifiers across the entire app and widget targets.
- [x] **Zero fixed pixel fonts or ALL CAPS badges:** `0` `.font(.system(size:` or `.textCase(.uppercase)` hits.
- [x] **Zero third-party illustration/animation SDKs:** `0` Lottie/Rive/GIF dependencies; 100% SwiftUI + 16 Day/Night transparent gouache hedgehog 02 imagesets (`953.9 KB` / `1,152 KB` on disk).
- [ ] **Remaining polish gaps:** Literal `8`/`10` pt corner radii in legacy sheets & Live Activities, Night v2 hex drift in Live Activities + `UISegmentedControl`, and bare system waiting/empty states (listed below).

### 2.2 The 3 Most Template-Like / Unfinished Things Left

1. **Bare system waiting & flat plain-text empty states where Founder Decision #11 explicitly calls for our animated hedgehog:**
   - `RootView.swift:55` displays a bare stock `ProgressView()` while bootstrapping instead of `MascotView(state: .resting, ...)`.
   - `BackupImportSheets.swift:250,431,613,718` silently disables buttons during slow `PBKDF2-HMAC-SHA256` (`600,000` iterations) encryption/decryption with zero calm progress indicator or `.resting` hedgehog.
   - `CareTherapyViews.swift:444`, `UtilitySheets.swift:106` (`ShiftHandoffSheet`), and `UtilitySheets.swift:372` (`CheckupSheet`) render plain unadorned text cards instead of `EmptyStateView`, while `mascot_reading_day`/`mascot_reading_night` sit bundled in `Assets.xcassets/Mascot/` completely unused (`0` view references).
2. **First-day `Početna` feels slightly stitched-together rather than crafted as one moment:**
   - `HomeDanasBlock.swift:84–93` prints `"Danas · 2 danas"` / `"Today · 2 today"` once entries exist (awkward repeated word).
   - On day 1 (zero entries), `HomeDanasBlock.swift:216–263` renders a bespoke pre-Session-11 `HomeEmptyMascotSlot` (center-scaled, missing `SleepingDriftDots`) instead of `MascotView(state: .sleeping, ...)`, AND right below the 3 quick-capture tiles `HomeRecentEntriesSection.swift:57–64` repeats a second *"Još nema zapisa"* box — saying *"nothing logged yet"* twice on the same viewport.
3. **Residual v2 "prototype seams" across Live Activities, segmented controls, and legacy sheets:**
   - Lock Screen Live Activities (`FeedLiveActivityWidget.swift:59–64`, `SleepLiveActivityWidget.swift:44–47`) and `UISegmentedControl.appearance()` (`LittleRhythmApp.swift:26,31,36`) still carry cooler/brighter **Night v2** hex colors (`#121817`/`#9FD9C2`) instead of **Night v3** (`#101413`/`#98D1BA`), creating a visible tone jump at 3 a.m. between Lock Screen / segmented pickers and the rest of the app.
   - Parked legacy sheets (`CareTherapyViews.swift`, `UtilitySheets.swift`, `BackupImportSheets.swift`) still mix literal `cornerRadius: 8/10/12`, standard SF Pro `.headline` titles, and plain `NaukaArticleCard` taps (`.buttonStyle(.plain)` instead of `press`), making secondary surfaces feel subtly older than `Početna`/`Ritam`/`Zapisi`.

---

## 3. Prioritized "Last 40%" Fix List for Session 14 (`REQ-3` — 16 Items, Ordered by Impact)

> **Budget & Scope:** `16 <= 20` items, ordered strictly by parent-facing 3 a.m. impact. Combine with Luka's 3–5 night physical-iPhone notes (`ios/QA_DEVICE_RUNBOOK.md` §6) at the start of Session 14.

| # | Screen / Surface | Exact Change (File + Lines) | `ADR-024` Token / Invariant | Acceptance Check |
|---:|---|---|---|---|
| **1 ✅** | `Početna` — `"Danas"` header copy | `HomeDanasBlock.swift` + `L10n.swift` (`homeDanasFeedCount`) + `Localizable.xcstrings`: replaced `"\(count) \(l10n.homeDanasTodaySuffix)"` with proper `sr-Latn` plural (`"1 podoj"`, `"2 podoja"`, `"5 podoja"`) and `en` (`"1 feed"`, `"2 feeds"`). | Bilingual copy clarity (`sr-Latn` Ekavica + `en`) | `python3 scripts/lint-copy.py` PASS (`368/368` keys); zero repeated `"danas"`/`"today"` in header. |
| **2 ✅** | Lock Screen Live Activities (`Feed` & `Sleep`) | `FeedLiveActivityWidget.swift` & `SleepLiveActivityWidget.swift`: updated Night v2 RGB literals (`#121817`, `#171F1D`, `#E6EEE9`, `#A1B3AA`, `#9FD9C2`, `#2B3835`) to Night v3 (`#101413`, `#161B1A`, `#E4E6E1`, `#A3AEA7`, `#98D1BA`, `#2C3532`), and replaced `cornerRadius: 10` with `12`. | Night v3 palette parity + `12 pt` control radius | `rg '#121817\|#9FD9C2\|#E6EEE9' ios/LittleRhythmWidgets` returns `0` matches; dark-room test `BLOCKED (needs TestFlight on iPhone)`. |
| **3 ✅** | `UISegmentedControl` (Feed / Sleep / Settings pickers) | `LittleRhythmApp.swift:26,31,36`: updated dark-mode `UIColor` literals from Night v2 (`#E6EEE9`/`#121817`/`#9FD9C2`) to Night v3 (`#E4E6E1`/`#101413`/`#98D1BA`). | Night v3 palette parity | `rg '#121817\|#9FD9C2\|#E6EEE9' ios/LittleRhythmApp` returns `0` matches; 3 a.m. render `BLOCKED (needs TestFlight on iPhone)`. |
| **4 ⏭️ *(Account B)*** | Nursing Timer & Active Feed Haptics | `AppStore.swift:653,672,690`: align `startFeedTimer` to `playSleepStarted` (matching ADR-024 timer start) and remove legacy `haptics.playSoftTick(...)` in `switchFeedTimerSide` (`672`) & `togglePauseFeedTimer` (`690`) where view-level `.haptic(.selection)` already fires. *(Deferred out of Session 14 Account A PR because `ios/LittleRhythmApp/State/**` is in Account B's lane.)* | Haptic map (`Taktilni odziv` single-fire) | Deferred to Account B follow-up PR. |
| **5 ✅** | `Početna` — Empty Day Mascot Slot | `HomeDanasBlock.swift`: deleted bespoke `HomeEmptyMascotSlot` and rendered `MascotView(state: .sleeping, palette: palette, size: 56, suppressContinuousMotion: hasActiveTimer)` directly for `SleepingDriftDots`, `.bottom` breathe anchor, and Night Calm gating. | `idle` mascot token + Founder Decision #11 (`sleeping` signature pose) | `rg 'HomeEmptyMascotSlot' ios/` returns `0`; Simulator/device visual `BLOCKED (no Mac — iPad/iPhone only)`. |
| **6 ✅** | App Bootstrap Waiting Screen | `RootView.swift:54–62`: replaced bare `ProgressView().tint(palette.primaryText)` with centered `MascotView(state: .resting, palette: palette, size: 96)` + `l10n.appName` caption (respecting Reduce Motion & Night Calm). | Founder Decision #11 (no boring waiting screens) + `idle` token | `accessibilityHidden(true)` on mascot verified; visual `BLOCKED (no Mac — iPad/iPhone only)`. |
| **7 ✅** | Backup / Restore Crypto Progress State | `BackupImportSheets.swift`: added calm `cryptoWorkingRow` (`MascotView(state: .resting, palette: palette, size: 48)` + localized `l10n.backupPreparingStatus` / `l10n.backupImportingStatus`) whenever `store.isSubmitting` is `true` across export/restore/import cards. | Founder Decision #11 (backup/export progress mascot) + `idle` token | `lint-copy.py` PASS (`368/368`); live PBKDF2 progress `BLOCKED (needs TestFlight on iPhone)`. |
| **8 ✅** | `Početna` — Day-1 Empty Echo Reduction | `HomeRecentEntriesSection.swift` + `LittleRhythmAppUITests.swift`: collapsed duplicate day-1 empty card (`"Još nema zabeleženih unosa."`) when `store.homeDanasSummary.isEmpty` into a quiet 1-line `l10n.homeEmptyLedgerHint` footnote, and synced UITest assertions. | Single focal element + Anti-AI restraint | Day-1 `Početna` removes duplicate empty title; UITest run `BLOCKED (no Mac — iPad/iPhone only)`. |
| **9 ✅** | `Početna` — Quick-Capture Tile Typography & Balance | `HomeQuickCaptureActions.swift`: applied `.titleRounded(.headline, weight: .semibold)` consistently across all 3 quick-capture tiles while keeping `Hranjenje` visually primary via `60 pt` height, `1.5 pt` border, and `+` cue. | Typography (`SF Pro Rounded` titles) + disciplined hierarchy | All 3 tile titles share rounded font design; `AX5` render `BLOCKED (no Mac — iPad/iPhone only)`. |
| **10 ✅** | `Nauka` — Article Row `press` Feedback & `.reading` Mascot | `NaukaArticleCard.swift:83` & `NaukaView.swift:63–83`: swapped `.buttonStyle(.plain)` to `.buttonStyle(PressableButtonStyle())` and placed `MascotView(state: .reading, palette: palette, size: 52)` beside the Layer-2 disclaimer (hidden at `AX5`). | `press` motion token + Founder Decision #11 (`reading` asset hygiene) | All `Assets.xcassets/Mascot` states now wired; visual/press feel `BLOCKED (no Mac — iPad/iPhone only)`. |
| **11 ✅** | `Ritam` — 7-Day Swift Charts `draw` Motion | `RhythmWeeklyCharts.swift` & `RhythmFeedAndDiaperCharts.swift`: animated bar height once on first appear and day-range change via `MotionResolver.resolve(.draw, reduceMotion: reduceMotion, clock: clock)` with fixed Y domain and instant Reduce Motion fallback. | `draw` motion token | Code-level `.draw` parity verified; motion video `BLOCKED (no Mac — iPad/iPhone only)`. |
| **12 ✅** | Empty States in `CareTherapyViews` & `UtilitySheets` | `CareTherapyViews.swift` (`activeCareItems.isEmpty`), `UtilitySheets.swift` (`ShiftHandoffSheet`, `CheckupSheet`): replaced plain-text empty cards with `EmptyStateView(state: .privacy / .resting, ..., compact: true)`. | Founder Decision #11 (every empty state uses `EmptyStateView` + mascot) | Zero bare text-only empty cards left in sheets; `Dnevna nega` isolation preserved. |
| **13 ✅** | Nested Sheet Environment Parity (`hapticsEnabled` & `motionClock`) | `HomeView.swift`, `RitamView.swift`, `HistoryView.swift`: attached `.hapticsEnabled(store.preferences.hapticsEnabled)` and `.motionClock(store.clock)` onto custom care/tummy/segments/edit sheets. | Single `Taktilni odziv` gate + `MotionClock` consistency | Nested sheets match `RootView.styledSheet`; physical test `BLOCKED (needs TestFlight on iPhone)`. |
| **14 ✅** | Legacy Corner Radius & Heading Token Sweep (Light Touch) | `CareTherapyViews.swift`, `UtilitySheets.swift`, `BackupImportSheets.swift`: replaced literal `cornerRadius: 8/10/12` with `Capsule` / `NotebookSpacing.controlCornerRadius` (`12 pt`) and updated sheet headings/timestamps to `.titleRounded(.headline)` / `.number(.headline)`. | `20 pt / 12 pt` radii + `SF Pro Rounded` titles | `rg 'cornerRadius:\s*[0-9]+' ios/LittleRhythmApp` returns `0` matches. |
| **15 ✅** | `MotionTourUITests` — Reduce Motion Verification Pass | `ios/LittleRhythmUITests/MotionTourUITests.swift`: added `testReduceMotionCalmFallback()` launching with `-UIAccessibilityReduceMotionEnabled 1` across Onboarding and empty Home + accessibility audits. | `ADR-024` Reduce Motion invariant | SwiftLint/parse PASS; Simulator run `BLOCKED (no Mac — iPad/iPhone only)`. |
| **16 ✅** | Centralize Remaining Inline `pick(...)` Strings into `Localizable.xcstrings` | `FamilyPostcardSheet.swift`, `RitamView.swift`, `NaukaBlumbergDecoderSection.swift` -> `L10n` + `Localizable.xcstrings` (`356 -> 368` keys): migrated remaining inline `pick(...)` strings into the centralized bilingual catalog. | Bilingual `sr-Latn` + `en` maintainability | `python3 scripts/lint-copy.py` PASS (`368/368` keys). |

*(Optional iPhone-feedback tuning knob for Session 14 — **not** forced unless Luka feels it during nights 1–5: shorten `SaveMomentButton` post-commit hold at `SaveMoment.swift:150` from `420 ms` to `260–320 ms`, and evaluate whether `UndoBannerView` at `RootView.swift:274` feels more one-thumb reachable at the bottom above the tab bar vs. top below navigation bar.)*

---

## 4. Invariant Re-Check & App Store Pre-Submit Readiness (`REQ-4`)

### 4.1 Automated Local Verification Commands & Verified Outputs (`2026-11-26`, Linux Devbox)

#### A. Unified Local Gate (`./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main`)
```text
PASS [lint-copy]: 356/356 bilingual keys, 100 copy Swift files, 189 5.1.3(ii) Swift files, 136 test functions, 54 WCAG Day/Night contrast pairs, PrivacyInfo.xcprivacy, Info.plist (ITSAppUsesNonExemptEncryption=NO), and secret hygiene clean.
PASS [check-site]: 5 HTML pages, 3/3 PublicSiteLinks routes, 4/4 legal pack blocks exact-matched, 20/20 Day/Night WCAG AA pairs, strict _headers & zero-JS/zero-CDN clean.
PASS [hooks]: guard-paths.py (35/35), stop-handoff.py (7/7), check.sh --quiet (1/1) & static sensors (19/19) verified.
✔ Test run with 111 tests in 20 suites passed after 3.671 seconds.
PASS [swift test]: LittleRhythmCore Linux suite (RhythmDomain, RhythmContent, RhythmSharedBridge, RhythmStorage) green.
BLOCKED (needs Mac/device): RhythmBackup (CryptoKit/CommonCrypto) and xcodebuild require macOS/Xcode.
```

#### B. Zero Third-Party SDKs Proof
```bash
find ios -name 'Package.resolved' -o -name 'Podfile*' -o -name 'Cartfile*' | wc -l
# -> 0

rg -I --no-line-number '^import ' ios/LittleRhythmCore/Sources ios/LittleRhythmApp ios/LittleRhythmWidgets | sort -u
```
Output (100% Apple frameworks, libc, and internal `LittleRhythmCore` targets — **zero** third-party SDKs):
```text
import ActivityKit
import AppIntents
import Charts
import CommonCrypto
import CoreHaptics
import CryptoKit
import CSQLite
import Darwin
import Foundation
import Glibc
import LittleRhythmCore
import MetricKit
import Musl
import Observation
import OSLog
import RhythmContent
import RhythmDomain
import RhythmSharedBridge
import Security
import SQLite3
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import WidgetKit
```

#### C. 2-Tap Save Path & Reduce Motion Proof
- **2-Tap Feed (Code Verified):** Tap 1 = `HomeQuickCaptureActions.swift:14–23` (`home.action.feed`) opens `FeedCaptureSheet` -> Tap 2 = `FeedCaptureSheet.swift:94,171–202` (`SaveMomentButton`, `Zabeleži sada`) awaits `store.logFeed(...)` (durable SQLite commit) **before** playing `celebrate` and dismissing. Zero interstitials, zero animation delay before commit.
- **2-Tap Diaper (Code Verified):** Tap 1 = `HomeQuickCaptureActions.swift:25–34` (`home.action.diaper`) opens `DiaperCaptureSheet` -> Tap 2 = any of the 4 instant buttons (`DiaperCaptureSheet.swift:64–83`, `SaveMomentButton`) commits `store.logDiaper(...)` immediately and dismisses.
- **Reduce Motion (Core Unit Tests Verified / Video `BLOCKED`):**
  - Core `MotionResolver` Linux `@Test` suite: **PASS** (`"Reduce Motion uses exact ADR-024 fallbacks and suppresses bounce"`, `"Global ADR-024 bounce cap (<= 0.35) and repeating period (>= 2.0 s) hold across all states"`, `"Night Calm (21:00-07:00) halves bounce and disables idle breathe and appear stagger"`).
  - Simulator video & live Reduce Motion walkthrough: **`BLOCKED (no Mac — iPad/iPhone only)`** / **`BLOCKED (needs TestFlight on iPhone)`**.

#### D. `ZERO_LEAKS` Release Isolation Check
```bash
rg -n 'LR_ALLOW_SYNTHETIC_FIXTURES|LR_BETA_SYNTHETIC|SyntheticFixtures|UITestScenarioSeeder' ios/LittleRhythmApp ios/LittleRhythmCore/Sources ios/project.yml
```
Verified static output (all 7 lines sit strictly inside `#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES` guards):
```text
ios/LittleRhythmApp/State/UITestScenarioSeeder.swift:1:#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
ios/LittleRhythmApp/State/UITestScenarioSeeder.swift:6:/// Completely compiled out in `Release` (`LR_ALLOW_SYNTHETIC_FIXTURES` undefined).
ios/LittleRhythmApp/State/UITestScenarioSeeder.swift:7:enum UITestScenarioSeeder {
ios/LittleRhythmApp/State/AppStore.swift:255:        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
ios/LittleRhythmApp/State/AppStore.swift:260:        var pendingSeedOutcome: UITestScenarioSeeder.SeedOutcome?
ios/LittleRhythmApp/State/AppStore.swift:266:            pendingSeedOutcome = try? await UITestScenarioSeeder.seed(
ios/LittleRhythmApp/State/AppStore.swift:275:        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
```
And `ios/Config/Release.xcconfig` sets `SWIFT_ACTIVE_COMPILATION_CONDITIONS = $(inherited)` with zero `DEBUG` / `LR_ALLOW_SYNTHETIC_FIXTURES` / `LR_BETA_SYNTHETIC` flags.
- Compiled Mach-O `strings` binary scan (`ios/scripts/audit_copy_and_release.sh` -> `ZERO_LEAKS`): **`BLOCKED (no Mac — iPad/iPhone only)`** (automatically enforced inside `.github/workflows/ios-ci.yml` Tier 3 and `.github/workflows/testflight-upload.yml` before any TestFlight upload).

#### E. `performAccessibilityAudit()` & Code Hygiene Check
- `XCUITest` `performAccessibilityAudit()` across Light/Dark & `MotionTourUITests`: **`BLOCKED (no Mac — iPad/iPhone only)`**.
- Static hygiene scans: `0` bare `.animation(_:)`, `0` fixed font sizes, `0` gradients/shadows, `0` production force unwraps/`try!`, `0` `print`/`debugPrint`/`dump`, `0` `swiftlint:disable`, `0` unredacted numeric `os.Logger` values, `0` Swift files modified in this PR (`git diff --stat origin/main -- 'ios/**/*.swift'` empty).

### 4.2 App Store Pre-Submission Rubric (`.agents/rules/app-store-pre-submit.md`)

| # | Audit Area | Status | Evidence / Next Action |
|---:|---|---|---|
| 1 | **Privacy Manifest & `"Data Not Collected"`** | **PASS (static) / `BLOCKED` (Xcode report)** | `ios/PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, empty collected types, `CA92.1` + `C617.1` in app & widget) verified by `scripts/lint-copy.py`. Xcode Privacy Report export: `BLOCKED (no Mac — iPad/iPhone only)`. |
| 2 | **Export Compliance & SDK Floor** | **PASS (static) / `BLOCKED` (Xcode builds)** | `ITSAppUsesNonExemptEncryption = NO` verified by `lint-copy.py`; `macos-26` + Xcode `26.6` pinned in `ios-ci.yml` & `testflight-upload.yml`; manual `xcode27-readiness.yml` ready. Actual builds: `BLOCKED (no Mac — iPad/iPhone only)`. |
| 3 | **Zero Third-Party SDKs, `ZERO_LEAKS` & Zero-PII Logging** | **PASS (static) / `BLOCKED` (Mach-O scan)** | `0` external SPM/Pod/Cartfile dependencies; `0` `print`/`debugPrint`/`dump`; `0` unredacted `os.Logger` numerics; `Release.xcconfig` & `#if` guards verified. Compiled Release `ZERO_LEAKS` scan: `BLOCKED (no Mac — iPad/iPhone only)`. |
| 4 | **Guideline 1.4.1 & Non-Medical Posture** | **PASS (automated)** | `356/356` bilingual `sr-Latn`/`en` keys + `100` Swift copy files clean (`0` clinical/gendered/guilt/terapija/medication UI strings); inline citations + disclaimers in `NaukaArticleCard`; `Regulated Medical Device Status = No` & Age Rating `9+` locked in `FOUNDER_DECISIONS.md`. |
| 5 | **Backup Crypto, A11y Audit & Strict Linters** | **PARTIAL (`111/111` Linux PASS; macOS `BLOCKED`)** | `111/111` Linux `LittleRhythmCore` tests + `62/62` hook/sensor tests + `54/54` WCAG pairs PASS. `RhythmBackup` (`CryptoKit`/`CommonCrypto`), `performAccessibilityAudit()`, `swiftlint --strict`, `swift format`, `outskirts`: `BLOCKED (no Mac — iPad/iPhone only)`. |
| 6 | **Physical iPhone Hardware & 3 a.m. Verification** | **`BLOCKED (needs TestFlight on iPhone)`** (`MANUAL-DEVICE-REQUIRED`) | Complete [`ios/QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md) §§2–6 over 3–5 nights on Build #1 before Build #2 pilot invites. |
| 7 | **Human Clinical/Copy Sign-Offs & Live Public URLs** | **`MANUAL-HUMAN-REQUIRED`** | Pediatrician, *patronažna sestra*, and Serbian proofreader sign-offs (`ios/CLINICAL_AND_COPY_REVIEW_PACK.md`) + 5-min iPad Safari Cloudflare Pages deploy of `site/` (`site/README.md`) so `https://maliritam.com/{privacy,terms,feedback}` resolve live. |

---

## 5. Build #1 -> Session 14 -> Build #2 Go/No-Go Summary

- **Code-Level Verdict:** **PASS WITH 16 POLISH ITEMS FOR SESSION 14** — Zero privacy, SQLite, export-compliance, bilingual-parity, or 2-tap-save blockers. Core architecture (`111/111` tests, `356/356` keys, `54/54` WCAG pairs, zero SDKs) is rock-solid.
- **What Still Blocks Inviting External Moms (Build #2):**
  1. **Actions Quota Reset (~1 Dec 2026) -> 1 Manual Tier 4 Run:** Visually inspect the 11 screenshots + `MotionTour` video and verify green `performAccessibilityAudit()` + `ZERO_LEAKS` on `macos-26` / Xcode `26.6`.
  2. **TestFlight Build #1 on Luka's iPhone (3–5 Nights):** Complete [`ios/QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md) §6 (haptics feel, 3 a.m. Night Calm + OLED glare, one-thumb reach, hedgehog charm vs. noise, AI-tell scratch log).
  3. **Session 14 (`Account: A`):** Land the highest-impact items from Section 3 (#1–#16) + Luka's real iPhone notes -> upload **Build #2** for the 10–30 family Serbia pilot.
