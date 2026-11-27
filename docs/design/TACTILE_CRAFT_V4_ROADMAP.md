# Tactile, Haptic & Canvas Craft v4 — Pre-Build-#1 Execution Roadmap (`ADR-025`)

> **Normative Contract:** [`ios/DECISIONS.md`](../../ios/DECISIONS.md) (`ADR-025`) · **Founder Call:** [`docs/FOUNDER_DECISIONS.md`](../FOUNDER_DECISIONS.md) (Row 9) · **Board:** [`docs/TASK_BOARD.md`](../TASK_BOARD.md)

This document translates the `ADR-025` Design Engineering & Indie Craft standard into **5 lane-pure, `<= 400` net-Swift-LOC PR specs (`CRAFT-001` .. `CRAFT-005`)** to execute sequentially (`1 Goal = Hard Stop` per chat, fresh `Account C` review on each UI PR) **before cutting TestFlight Build #1**.

---

## 1. Master Parameter Reference (`ADR-025` Exact Numbers)

### 1.1 Kowalski Frequency-Gated Motion Tokens (`MotionResolver` v4)

| Token | Daytime (`07:00–21:00`) Curve & Values | Night Calm (`21:00–07:00`) | `Reduce Motion` (`accessibilityReduceMotion`) |
|---|---|---|---|
| `press` | `.easeOut(duration: 0.08)`, `scaleOnPress = 0.97` | Same (`0.08 s`, `scale 0.97`; **suppress** haptic pre-travel) | `.none`, `scale 1.0`, `opacityOnPress = 0.85` |
| `select` *(chips, side switch, filter pills)* | `.spring(duration: 0.22, bounce: 0.0)` | `.spring(duration: 0.22, bounce: 0.0)` | `.crossfade(duration: 0.16)` |
| `number` *(`.numericText(countsDown:)`)* | `.spring(duration: 0.28, bounce: 0.0)` | `.spring(duration: 0.28, bounce: 0.0)` | `.none` (instant digit update, `.identity`) |
| `tab` *(onboarding step / tab switch)* | `.spring(duration: 0.42, bounce: 0.22)`, single symbol `.bounce` | `bounce = 0.11` (`× 0.5`) | `.crossfade(duration: 0.16)`, no bounce |
| `appear` *(launch stagger / toast enter)* | Launch: `.spring(duration: 0.42, bounce: 0.18)`, stagger `0.04 s` (`<= 5` items); Toast enter (`+110 ms`): `.spring(duration: 0.35, bounce: 0.16)`, `y: 28->0`, `scale: 0.94->1.0` (`.bottom`) | `bounce × 0.5`, launch stagger `0 s` | `.crossfade(duration: 0.16)`, `y: 0`, `scale: 1.0` |
| `celebrate` *(non-dismissing inline confirm; modal sheets `dismiss()` at `0 ms`)* | `.spring(duration: 0.35, bounce: 0.22)`, `.symbolEffect(.replace.downUp.byLayer)` | `bounce = 0.11` | `.crossfade(duration: 0.16)` |
| `draw` *(24h clock & 7d charts)* | `.easeOut(duration: 0.70)`, stagger `0.03 s` | `.easeOut(duration: 0.70)`, stagger `0.03 s` | `.none` (instant full trim/bars) |
| `idle` *(mascot breathe/drift)* | `.easeInOut(duration: 3.2)`, `scale 1.02` | `.none` (blink-only `4–7 s`) | `.none` (static frame) |
| `timerActive` *(leaf active indicator)* | `.easeInOut(duration: 2.4)`, `opacity 1.0 <-> 0.75` | Same (`opacity 1.0 <-> 0.75`) | `.none` + **static semantic `"U TOKU"` / `"LIVE"` pill** |

- **Toast Exit (Asymmetric):** Always `.easeOut(duration: 0.18)` (`0` bounce) on auto-dismiss or button tap; velocity-seeded `.spring(duration: 0.22, bounce: 0.0)` on downward flick dismiss; `.spring(duration: 0.25, bounce: 0.15)` snap-back when drag misses threshold (`< 24 pt` AND `<= 110 pt/s`). Upward drag rubber-bands via `y' = -(d * (1 - exp(-abs(y) * c / d)))` with `c = 0.55`, `d = 60 pt`.

### 1.2 Sculpted Audio-Safe `CoreHaptics` Envelopes (`playsHapticsOnly = true`)

| Event (`HapticEvent`) | Daytime Events `(type, t, dur, I, S)` | `CHHapticParameterCurve` `(param, t -> val)` | Night Calm (`21:00–07:00`) Transform |
|---|---|---|---|
| `.feedSaved` *(Warm Cushioned Lock)* | 1. `.hapticContinuous` `t=0.000, dur=0.055, I=0.38, S=0.18`<br>2. `.hapticTransient` `t=0.060, I=0.64, S=0.28` | `.hapticIntensityControl`: `(0.000->0.35), (0.030->1.00), (0.055->0.20)` | Clamp `S <= 0.22`; `I = max(0.24, I * 0.62)` |
| `.diaperSaved` *(Cat-Paw Twin Detent)* | 1. `.hapticTransient` `t=0.000, I=0.46, S=0.32`<br>2. `.hapticTransient` `t=0.072, I=0.62, S=0.45` | None | Clamp `S <= 0.25`; `I = max(0.24, I * 0.60)`; `t2 = 0.078` |
| `.sleepStarted` *(Exhale Settle)* | 1. `.hapticContinuous` `t=0.000, dur=0.135, I=0.44, S=0.24` | `.hapticIntensityControl`: `(0.000->0.95), (0.060->0.60), (0.135->0.00)`<br>`.hapticSharpnessControl`: `(0.000->0.00), (0.135->-0.16)` | Clamp base `S <= 0.20`; `I = max(0.24, I * 0.58)` |
| `.sleepStopped` *(Gentle Wake Lift)* | 1. `.hapticContinuous` `t=0.000, dur=0.070, I=0.36, S=0.20`<br>2. `.hapticTransient` `t=0.076, I=0.58, S=0.42` | `.hapticIntensityControl`: `(0.000->0.30), (0.070->1.00)`<br>`.hapticSharpnessControl`: `(0.000->0.00), (0.070->+0.18)` | Clamp peak `S <= 0.26` (`curve +0.06`); `I = max(0.24, I * 0.62)` |
| `.undo` *(Reverse Pull-Back)* | 1. `.hapticTransient` `t=0.000, I=0.52, S=0.46`<br>2. `.hapticContinuous` `t=0.024, dur=0.088, I=0.42, S=0.34` | `.hapticIntensityControl`: `(0.024->1.00), (0.112->0.10)`<br>`.hapticSharpnessControl`: `(0.024->0.00), (0.112->-0.24)` | Clamp `S <= 0.28` (`curve -0.16`); `I = max(0.24, I * 0.62)` |
| `.padPressIn` *(Primary Bedside Pads ONLY)* | 1. `.hapticTransient` `t=0.000, I=0.26, S=0.18` | None | **Suppressed (`no-op`) during `21:00–07:00`** |

- **Engine Invariants:** Always set `created.playsHapticsOnly = true` and `created.isAutoShutdownEnabled = true` **before** `try created.start()`; pre-warm on `scenePhase == .active`; route 100% of custom & `.sensoryFeedback` triggers through the single `"Taktilni odziv"` (`hapticsEnabled`) gate.

---

## 2. Five Lane-Pure PR Specifications (`CRAFT-001` .. `CRAFT-005`)

### `CRAFT-001` — Core v4 Motion, Coalescing Toast State, Friction/Review Domain & `AppStore` Cleanup
- **Account / Lane:** **`Account: B`** (`ios/LittleRhythmCore/**`, `ios/LittleRhythmApp/State/**`)
- **Blast-Radius Fence:** Zero edits to `Views/**`, `Design/**`, `Widgets/**`, or `UITests/**`. Net Swift LOC `<= 400`.
- **Deliverables:**
  1. **`MotionResolver` v4 (`RhythmDomain`):** Update `press` (`0.08 s`, `scaleOnPress = 0.97`), `select` (`0.22 s, bounce: 0`), `number` (`0.28 s, bounce: 0`), `celebrate` (`0.35 s, bounce: 0.22`), `160 ms` Reduce Motion crossfades, and add toast enter/exit helper specs; update `MotionResolverTests`.
  2. **Coalescing `UndoToastState` & Pauseable Timer (`RhythmDomain` + `AppStore`):** Support rapid-fire coalescing (`coalescedCount`, `pulseRevision`, LIFO or latest-action undo target, `4.5 s` standard / `9.0 s` VoiceOver-or-AX timeout, `pauseUndoTimer()` / `resumeUndoTimer()` for touch/drag and background).
  3. **Smart Bottle `mL` Default (`UserPreferences` + `AppStore`):** Persist `lastBottleVolumeMl: Double?` (clamped `10...350`, default `90` when `nil`) updated on bottle feed save so 2-tap bottle logging adapts automatically.
  4. **Zero-PII 14-Day `UXFrictionTracker` & `ReviewPromptEligibility` (`RhythmDomain` + `AppStore+Feedback`):**
     - Rolling 14-day bucketed local counters (`rapidUndoCount`, `sheetAbandonCount`, `immediateEditCount`, `doubleTapDebounceCount`, `nightFrictionCount`, `lastFrictionDayEpoch` — zero baby IDs, zero notes, zero exact timestamps) stored compactly in local preferences/SQLite metadata and wiped on `eraseAllData()`.
     - Extend `AnonymousFeatureSummary` + `FeedbackMessageBuilder` with a concise, human-readable UX Health line (`0` PII) when the user opts into attaching the summary.
     - Pure `ReviewPromptEligibility.isEligible(...)`: requires `activeLoggedDays >= 7`, `totalActiveEvents >= 15`, daytime hour `09:00..<19:00`, `hasActiveTimers == false`, `hoursSinceLastFrictionOrError >= 48`, `daysSinceLastPrompt >= 90`, `lastPromptedVersion != currentVersion`, and `isTestFlightOrDebug == false`.
  5. **`AppStore.swift` Haptic Deduplication & `.high` VoiceOver Announcement:** Fix S14 deferred item `#4` (align `startFeedTimer` to `playSleepStarted`, remove duplicate `playSoftTick` in `switchFeedTimerSide` & `togglePauseFeedTimer`, route `performUndo()` to `playUndoRewind`), and post VoiceOver post-save announcement after `+150 ms` using iOS 17+ `AccessibilityNotification.Announcement` with `.high` priority so sheet dismissal never truncates speech.
- **Verification:** `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main` (`100%` green `@Test` coverage for v4 motion, toast coalescing, friction suppression, smart bottle `mL`, and review eligibility).

---

### `CRAFT-002` — Sculpted Audio-Safe `CoreHaptics` Engine & Nightstand Clamp
- **Account / Lane:** **`Account: A`** (`ios/LittleRhythmApp/Design/{NurseryHaptics,HapticMap}.swift` + clock/foreground wiring in `RootView.swift`)
- **Blast-Radius Fence:** Touch only `NurseryHaptics.swift`, `HapticMap.swift`, and `RootView.swift` (`prewarm` + night-calm hour injection). Net Swift LOC `<= 250`.
- **Deliverables:**
  1. Set `created.playsHapticsOnly = true` and `created.isAutoShutdownEnabled = true` before `start()` in `NurseryHaptics`; add `prewarm(enabled:)` called when `scenePhase == .active`.
  2. Implement all **6 `ADR-025` recipes** (`playFeedSaved`, `playDiaperSaved`, `playSleepStarted`, `playSleepStopped`, `playUndoRewind`, `playPrimaryPadPressIn`) using `CHHapticEvent` (`.hapticContinuous` + `.hapticTransient` with `>= 5 ms` clearance) + `CHHapticParameterCurve`.
  3. Apply automatic **Dual-Axis Night Calm (`21:00–07:00`)** damping (`MotionResolver.isNightCalm(clock:)`) clamping `sharpness <= 0.20–0.28`, scaling `intensity * 0.58–0.62` (floor `0.24`), and silencing `.padPressIn` overnight.
- **Verification:** `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main` + `swiftc -parse -swift-version 6` + fresh `Account C` `/independent-review`.

---

### `CRAFT-003` — `0 ms` Save Choreography, Floating Liquid-Glass Undo Capsule & `120 Hz` Leaf Timers
- **Account / Lane:** **`Account: A`** (`ios/LittleRhythmApp/Views/**`, `ios/LittleRhythmUITests/**`)
- **Blast-Radius Fence:** Zero `LittleRhythmCore` or `State/` edits. Keep `"Sačuvano"` and `"Poništi"` / `"Undo"` accessibility labels intact so all XCUITests stay green. Net Swift LOC `<= 400`.
- **Deliverables:**
  1. **Zero-Hold Modal Save (`SaveMoment.swift`, Capture Sheets):** When `SaveMomentButton` is used inside a dismissing capture sheet (`dismissOnCommit: true`), commit to SQLite -> immediately call `onCommittedDismiss()` at `0 ms` (zero `420 ms` sleep!). Wire `store.preferences.lastBottleVolumeMl` default in `FeedCaptureSheet` and sheet-abandonment (`> 2.5 s` dwell without save) notification on sheet dismiss.
  2. **Floating Thumb-Zone `UndoToastHost` (`UndoBannerView.swift`, `RootView.swift`):**
     - Remove `UndoBannerView` from `RootView`'s top `VStack` `statusBanners` so scroll views never jump vertically on save/dismiss.
     - Mount `UndoToastHost` via `.overlay(alignment: .bottom)` + `.zIndex(999)` above the native tab bar (`+110 ms` entry delay after sheet dismiss, `.spring(duration: 0.35, bounce: 0.16)` enter, `.easeOut(duration: 0.18)` exit, `160 ms` `.opacity` under `Reduce Motion`).
     - Surface: `if #available(iOS 26, *) { .glassEffect(.regular, in: .capsule) } else { capsule fill palette.elevatedSurface + 0.5pt border }`.
     - Add upward rubber-banding (`c = 0.55, d = 60 pt`), downward drag/flick dismiss (`>= 24 pt` OR `> 110 pt/s`), pause-on-drag hooks, in-place rapid-fire morphing (`1.035x` pulse + `.symbolEffect(.replace.downUp.byLayer)` + `.numericText()`), `>= 56 × 44 pt` Undo button target, and `.accessibilityAction(named:)` on Home.
  3. **`120 Hz` ProMotion Leaf Timer Isolation (`HomeView.swift`, `HomeActiveSleepStrip.swift`, `HomeActiveFeedStrip.swift`, `FeedNursingTimerSection.swift`):**
     - Extract a lightweight `LiveElapsedText` leaf view owning `TimelineView(.periodic(from: .now, by: 1.0))` so `HomeView`'s parent `ScrollView` ticks only every `60.0 s` instead of redrawing the whole screen every second.
     - Add a clear static semantic active badge when `accessibilityReduceMotion` is enabled and adopt `.symbolEffect(.replace.downUp.byLayer)` on Play/Pause & Copy->Checkmark icons.
- **Verification:** `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main` + `Account C` review.

---

### `CRAFT-004` — Canvas-First `Početna` De-Boxing & Tactile 3-Pad Bedside Instrument Deck
- **Account / Lane:** **`Account: A`** (`ios/LittleRhythmApp/Views/Home/**`, `ios/LittleRhythmApp/Design/NurseryComponents.swift`, `ios/LittleRhythmUITests/**`)
- **Blast-Radius Fence:** Preserve `home.danas`, `home.action.feed`, `home.action.diaper`, `home.action.sleep` identifiers and all `54/54` WCAG contrast pairs. Net Swift LOC `<= 400`.
- **Deliverables:**
  1. **Unbox `"Danas"` (`HomeDanasBlock.swift`):** Remove `.notebookLedgerSurface` outer box; place a quiet `.subheadline` label (`Poslednji podoj` / `Last feed`) above a bold `.largeTitle` SF Pro Rounded `.monospacedDigit()` hero elapsed readout (`pre 1 h 20 min` or `"—"` on raw canvas), followed by quiet `0.5 pt` (`1 / displayScale`) hairline-separated Diaper and Sleep rows.
  2. **Tactile 3-Pad Bedside Instrument Deck (`HomeQuickCaptureActions.swift`):**
     - Prominent full-width `Hranjenje` pad (`minHeight: 68`) above a symmetrical 2-up `HStack(spacing: 12)` for `Pelena` and `Spavanje` (`minHeight: 68`), automatically switching to `VStack` via `ViewThatFits` / `dynamicTypeSize.isAccessibilitySize` at `AX5`.
     - Category-tinted surface (`tintFeed`/`tintDiaper`/`tintSleep`), subtle `0.5 pt` top-edge inner specular highlight in Night mode (`Color.white.opacity(0.08)` top rim, zero full-card gradient), `80 ms` `0.97` press compression (`PressableButtonStyle`), and daytime-only `.haptic(.padPressIn, ...)` on touch-down.
  3. **Calm Canvas Ledger & Companion Restraint (`HomeRecentEntriesSection.swift`, `HomeOptionalCareSection.swift`, `HomeView.swift`):** Soften `"Poslednji zapisi"` and below-the-fold sections using `24–32 pt` vertical whitespace and `0.5 pt` hairlines (`NotebookHairlineDivider` using `1 / displayScale`) so `Početna` reads like calm paper/obsidian rather than 7 stacked `1 pt` boxes.
- **Verification:** `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main` + `Account C` review (and optional Codemagic screenshot/video check via `codemagic.yaml`).

---

### `CRAFT-005` — Zero-SDK Pilot UX Health UI & Ethical `4.9★` `StoreKit` Review Engine
- **Account / Lane:** **`Account: A`** (`ios/LittleRhythmApp/Views/{FeedbackSheet,UtilitySheets,Settings*,RootView,RitamView}.swift`, `Design/L10n*.swift`, `Resources/Localizable.xcstrings`)
- **Blast-Radius Fence:** Zero sentiment gating (`Guidelines 5.6.1 / 3.2.2 / 5.6.3`), 100% `sr-Latn` (Ekavica) + `en` parity (`scripts/lint-copy.py`). Net Swift LOC `<= 350`.
- **Deliverables:**
  1. **Settings Dual Un-Gated Support Rows:** Keep `"Pošalji utisak autoru"` / `"Write to the maker"` (`FeedbackSheet`) and add a sibling `"Oceni aplikaciju u App Store-u"` / `"Rate on the App Store"` row opening `LittleRhythmPublicLinks.appStoreWriteReviewURL` (`?action=write-review` when configured, hidden cleanly until App Store ID is set in `Info.plist`/`Release.xcconfig` so TestFlight never shows a dead link).
  2. **Calm Daytime `@Environment(\.requestReview)` Trigger:** Observe calm completion triggers (e.g., visiting settled `Ritam` or completing a daytime log when `store.shouldRequestAppStoreReview(at:)` is `true`), wait `try? await Task.sleep(for: .seconds(2))`, verify scene is still active and no sheet/timer opened, invoke `requestReview()`, and record prompt metadata.
  3. **`FeedbackSheet` UX Health Preview:** Ensure the opt-in `AnonymousFeatureSummary` preview in `FeedbackSheet` cleanly displays the localized/human-readable 14-day UX friction counters (`0` PII) for the 10–30 family Serbia TestFlight pilot.
- **Verification:** `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main` (`lint-copy.py` 100% bilingual parity) + `Account C` review.

---

## 3. Pre-Build-#1 Continuation Status (`ADR-026` & `ADR-027` — Zero SQLite DDL)

All five `ADR-025` PRs (`CRAFT-001` .. `CRAFT-005`, `#50–#56`) and all four `ADR-026` Chapter 1 3 a.m. Forgiveness & Nara Refugee slices (`CRAFT-006` .. `CRAFT-009`, `#58`, [`2026-11-26-next-gen-craft-and-lifecycle-roadmap.md`](2026-11-26-next-gen-craft-and-lifecycle-roadmap.md)) are **100% merged on `main`**.

Per **Founder Decision #11 (`ADR-027`)**, one final zero-DDL Pre-Build-#1 craft wave (**`WOW-001` .. `WOW-004`**, canonical spec in [`2026-11-27-wow-effect-and-versioning-spec.md`](2026-11-27-wow-effect-and-versioning-spec.md), research input in [`../research/2026-11-27-mali-ritam-wow-effect-research.md`](../research/2026-11-27-mali-ritam-wow-effect-research.md)) executes sequentially in 1 autonomous subagent session (`B -> A -> A -> C`, `<= 400` net Swift LOC/slice, keeping `SQLite v3` / `Backup v2` untouched), followed by a **mandatory Codemagic simulator video review on iPad** before cutting **TestFlight Build #1 (target ~8 December 2026)**:

| Slice | Lane | Build #1 Deliverable Summary (`ADR-027`) |
|---|---|---|
| **`WOW-001`** | `Account: B` | `CircadianWelcomeResolver`, onboarding `lateNight` Night v3 helper, `SerbianFormatter.formatWorldDayLabel`, zero-permission `SolarEphemeris` + static IANA table (`±10 min` tests, zero moon phase), `RitamExportModels` (`RhythmDomain`) + localized `RitamExportBuilder` (`RhythmContent`, wired into `lint-copy.py` & `audit_copy_and_release.sh`), `UserPreferences.hasPlayedFirstLogSettle`, `visual-exports/` temp dir, and `#if DEBUG \|\| LR_ALLOW_SYNTHETIC_FIXTURES` `-UITestClockISO`/`-UITestTimeZone` flags. |
| **`WOW-002`** | `Account: A` | Zero-flash 3 a.m. Night v3 onboarding + gender-neutral `ti`-form circadian welcome, `"Dan N na ovom svetu"` header + one-time `+120 ms` post-dismiss `1.1 s` first-log hedgehog settle (`.resting`, zero extra haptic, Undo-safe), shared pure-SwiftUI `RhythmRingRenderer` + outer `3.5 pt` (`4.5 pt` Increased Contrast) Solar Twilight Rim (inner `drawNightBand` fixed `20:00–06:30`), and `ritam.share` button on `RitamView`. |
| **`WOW-003`** | `Account: A` | Matte pure-`Canvas` `RitamStickerExportView` (transparent PNG, zero `.glassEffect()`, ring + solar rim + optional day line + static hedgehog + `mali ritam`, counts OFF / nickname excluded) & `RitamPostcardExportView` (counts ON / nickname OFF) inside `FamilyPostcardSheet` (smart entry defaults, Night-safe preview + Night/Paper switch, 1-tap async `@MainActor` `ImageRenderer` + `UTType.png.identifier` clipboard alpha + `UIActivityViewController` bridge, `> 300 ms` waiting mascot, zero Photos permission, zero `instagram-stories://`). |
| **`WOW-004`** | `Account: C` | `CoreTestRunner` CLI contract checks, XCUITest coverage + deterministic Belgrade `03:17` `MotionTourUITests` for Codemagic simulator video, living docs sync, and final `40/40` `research` RC review -> **Codemagic video review on iPad -> Cut TestFlight Build #1 (~8 Dec)**. |

