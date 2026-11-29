# Per-Screen Feel Spec — Codebase Gap Audit (Mockup B, 2026-11-29)

> **Status:** Accepted gap audit (`Founder Decision #19`, [`ADR-031`](../../ios/DECISIONS.md)).
> **Release split (`Founder Decision #19` Call #13, amending `FD #13` light freeze & `ADR-030`):** A scoped **"Pastel skin"** (§3.1) is approved for **TestFlight Build #1** (zero DDL, SQLite `v3` intact). Every structural/feature gap (§3.2–§3.8: `"Zašto?"` ranges, `Uspomene`/photos, sleep-record celebration, weekly card, Concept C `Ritam`, `Noćni mir` screen, `Pitaj`) stays **out of Build #1** (`"Zašto?"` waits for pediatrician sign-off before Wave 2; the rest are post-pilot / `v1.1` / `v1.2`).
> **Read with:** [`FOUNDER_DECISIONS.md`](../FOUNDER_DECISIONS.md) · [`2026-11-29-product-vision-and-gap-analysis.md`](2026-11-29-product-vision-and-gap-analysis.md) (`FD #16`, `ADR-029`) · [`2026-11-29-delight-and-visual-direction.md`](2026-11-29-delight-and-visual-direction.md) (`FD #17`, `ADR-030`) · [`2026-11-28-calm-ux-audit-and-decisions.md`](2026-11-28-calm-ux-audit-and-decisions.md) (`FD #14`, `FD #15`)
> **Design canvas (private, claude.ai):** https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#page-pastelb

---

## 1. Locked 29 Nov Feel-Spec Decisions (`Founder Decision #19` · `ADR-031`)

*(Row `#18` in `FOUNDER_DECISIONS.md` stays reserved.)*

1. **Softened pastel all in (`#216052` retired):** Day UI commits completely to softened Cute Pastel (~10–15% desaturated peach for `Hranjenje`, mint for `Pelena`, lilac for `Spavanje`, butter accents, and deep plum primary/selection ink on warm cream). Botanical green `#216052` is retired across in-app UI (optional only on the app icon) and the two palettes are never mixed on one screen.
2. **Mom check = sanity check:** Showing Mockup B to the sister + 4 moms is a sanity check, not a blocking gate before building.
3. **Night stays Night v3 `#101413` + dusty accents:** Keep the verified Night v3 canvas `#101413` and primary ink `#E4E6E1` (`ADR-024`), remapping Night category/chart accents to dusty lavender (sleep), warm terracotta-sand (feed), and muted sage (diaper). No `#0B0907` obsidian remap and no `#D9B38C` Candlelight Sand shift.
4. **Home numbers only + ranges/sources in `"Zašto?"`:** `Početna` tiles and `"Od hranjenja"` show logged numbers only by default; published age ranges, plain-language context, and peer-reviewed sources live inside a `"Zašto?"` half-sheet (amends `ADR-029` §1; waits for pediatrician sign-off before Wave 2 — not in Build #1).
5. **Sources hidden only on Home, Ritam data, and Night summary:** Citations collapse behind a tap (`"Zašto?"` / `"Izvor"` / `ⓘ`) **only** on `Početna`, `Ritam` data surfaces, and the `Noćni mir` summary card. Every developmental card (`Nauka`, `Obrazac nedelje`, `Prvi put`, monthly photo, and `v1.2` `Pitaj`) keeps **one visible inline source line** plus the non-medical reminder (`AGENTS.md` Invariant #6).
6. **Sleep-record celebration kept with 4 guardrails (post-pilot):** `"Najduži san do sada"` (`Prvi put`) is permitted as a narrow exception to `Founder Decision #11`'s `"5+ hour stretch"` ban, gated by: (a) **daylight only** (`>= 07:00`, never in Night Calm), (b) **`<= 1` per `14` days**, (c) **`>= 30 min` longer** than the prior record, and (d) an **explicit off switch** in Settings. Celebrates the baby only — zero streaks or consistency verdicts.
7. **`Pitaj` = `v1.2` separate AI subscription:** Zero `"Pitaj Mali Ritam"` entry or teaser in `v1.0` or `v1.1`; ships in `v1.2.0` as a separate subscription (`ADR-028`, `ADR-029`).
8. **Night Calm = `21:00–07:00` by clock:** Night Calm remains strictly `21:00–07:00` local time as already implemented in `MotionResolver`.
9. **Static night ring:** The `Noćni mir` ring is a dim static ring with zero hourly/goal fill, pulse, or glow.
10. **Concept C governs `Ritam`:** The draft spec's weekly stacked bar-chart section is dropped; `Founder Decision #15` (Ritam Concept C: 24h ring + non-scrolling 7-row linear day-picker strip) governs `Ritam` post-pilot.
11. **Neutral weekly pattern card:** `Obrazac nedelje` appears only when `>= 5` days of stable data exist (no `"nema dovoljno podataka"` placeholder), stays strictly observational and non-alarmist (hidden when night sleep shortens or no calm pattern exists), and keeps one inline source line.
12. **Hedgehog allowed on widgets, StandBy, and Live Activities:** The gouache hedgehog mascot is permitted on Home Screen widgets, StandBy, and Lock Screen Live Activities within all `ADR-004` / `AGENTS.md` boundaries (amends `ADR-024` Row 11 and `Founder Decision #11`).
13. **Build #1 pilot scope — "Pastel skin" allowed (`amends FD #13` light freeze & `ADR-030`):** Ship the **Pastel skin** in TestFlight **Build #1**: softened Day pastel tokens (`#216052` retired in UI), dusty lavender/sand/sage accents on Night v3 `#101413` (`#E4E6E1` ink kept), night `"Hranjenje"` / `"Završi san"` `>= 4.5:1` contrast fix, and calm copy (no exclamation marks, one age format). **Explicitly NOT in Build #1:** `"Zašto?"` ranges (wait for pediatrician sign-off before Wave 2), `Uspomene`/photos, sleep-record celebration, weekly card, Concept C `Ritam`, and `Pitaj`.

---

## 2. Already Shipped on `main` (Dropped from Spec — Do Not Rebuild)

The draft feel spec listed global haptics, commit-first save, root Undo, leaf timers, Night Calm, and anti-smear dark canvas as unbuilt foundations. Those systems are **already shipped on `main`** (`ADR-024`–`ADR-027`, `CALM-UX-001`..`004`) and must be reused rather than rewritten:

| Spec Area | Already in Codebase (`main`) | What Exists Today |
|---|---|---|
| **Sculpted haptics & audio safety** (§1.2, §9.1 `H1`–`H4`) | `ios/LittleRhythmApp/Design/NurseryHaptics.swift`, `HapticMap.swift` | `@MainActor NurseryHaptics.shared` (no new `BedsideHaptics` class needed). `HapticEngineCore` sets `playsHapticsOnly = true` **before** `start()`, `isAutoShutdownEnabled = true`, `stoppedHandler`/`resetHandler`, and `prewarm(enabled:)` on `.task` + `scenePhase == .active`. Recipes `H1` (`playFeedSaved`), `H2` (`playDiaperSaved`), `H3a`/`H3b` (`playSleepStarted`/`playSleepStopped`), `H4` (`playUndoRewind`), and daytime-only pad pre-travel (`playPrimaryPadPressIn`, suppressed `21:00–07:00`) already match the spec's continuous/transient curves and Night Calm clamps (`sharpness <= 0.20–0.28`, `intensity × 0.58–0.62`, `0.24` floor). `.sensoryFeedback` uses quantized constants only (`FB21333309` lock). |
| **Commit-first save & root Undo capsule** (§1.5, §10 #1 & #3) | `ios/LittleRhythmApp/Views/Components/SaveMoment.swift`, `UndoBannerView.swift`, `UndoToastState.swift` | `SaveMomentButton` writes to SQLite at `0 ms` and calls `dismiss()` immediately (the old `420 ms` modal pause was removed in `ADR-025`). Single `UndoToastHost` at `RootView` `TabView` `.overlay(alignment: .bottom).zIndex(999)` using `#available(iOS 26, *)` `.glassEffect(.regular, in: .capsule)` with opaque hairline fallback on iOS 17–25, `>= 56 × 44 pt` Undo target, `4.5 s` (`9.0 s` VoiceOver/AX) timer paused on drag & background, upward rubber-band (`c = 0.55, d = 60 pt`), downward flick dismiss (`>= 24 pt` or `> 110 pt/s`), in-place coalescing (`1.035` pulse; suppressed for feed saves per `#77`), `playUndoRewind`, `+150 ms` `.high` VoiceOver announcement, and Home Undo rotor. |
| **Night Calm `21:00–07:00` & core motion tokens** (§1.1, §1.3, §1.4) | `ios/LittleRhythmCore/Sources/RhythmDomain/MotionResolver.swift`, `Motion.swift`, `LiveElapsedText.swift` | `MotionResolver.isNightCalm` (`21:00–07:00` local clock) damps spring bounce `× 0.5`, disables mascot `idle` breathe, and zeroes `appear` stagger. Scoped `.motion(_:value:)` enforces `press` (`easeOut 0.08`, `0.97`), `select` (`spring 0.22, bounce 0`), `number` (`spring 0.28, bounce 0` + `.numericText()`), `draw` (`easeOut 0.7`), and `0.16 s` Reduce Motion crossfades. `LiveElapsedText` isolates `1.0 s` ticks in leaf views (`HomeView` outer `ScrollView` runs at `60 s`) with width-safe `.contentTransition(.identity)` (`#69`) and static `LiveActiveReduceMotionBadge` (`#52`). |
| **Night v3 `#101413` & canvas-first Home** (§1.6, §1.7, §2) | `ios/LittleRhythmApp/Design/NurseryTheme.swift`, `HomeView.swift`, `HomeDanasBlock.swift`, `HomeRecentEntriesSection.swift`, `HomeLiveTimerSurface.swift` | `NurseryPalette.night` uses `#101413` canvas + `#E4E6E1` primary ink (`14.76:1`, OLED smear-safe, zero `#000000`/`#FFFFFF`). `Početna` already unboxes `Danas` and the 3-entry `Poslednji zapisi` ledger onto raw canvas with `1 / displayScale` hairlines, shows `"—"` + 1-line empty hint (`#80`), renders stale `> 24 h` feeds as a quiet absolute date instead of `"pre 4 dana"` (`#80`), unifies running timers inside `HomeLiveTimerSurface` + Rule R2 (`#72`), stacks pads at `AX5` via `ViewThatFits`, and plays a one-time `+120 ms` first-log hedgehog settle with zero extra haptic (`WOW-001`). |
| **Ritam stacked bar-chart section** (§3) | *Dropped* | Superseded by **Ritam Concept C** (`Founder Decision #15`). Only Concept C-compatible feel rules are retained in §3.4 below. |

---

## 3. Real Gaps (Split by Build #1 Pastel Skin vs. Post-Pilot)

### 3.1 Build #1 Scope — "Pastel Skin" (`FD #19` Call #13, Light-Freeze Exception)

Only these token, contrast, and copy changes ship before TestFlight **Build #1** (`0` DDL, `0` new features):

- **Day softened pastel tokens (`NurseryTheme.swift` + `LatestLedgerWidget.swift`):** Replace Day linen + `#216052` botanical green with warm cream + ~10–15% desaturated peach (`Hranjenje`), mint (`Pelena`), lilac (`Spavanje`), butter highlights, and deep plum primary/selection ink (`>= 4.5:1` text, `>= 3:1` non-text verified in `scripts/lint-copy.py`). Retire `#216052` across UI; drop decorative tints when `colorSchemeContrast == .increased`.
- **Night v3 `#101413` dusty accents (`NurseryTheme.swift` + `LatestLedgerWidget.swift`):** Keep `background #101413`, `surface #161B1A`, `elevatedSurface #1D2422`, `primaryText #E4E6E1`, and `secondaryText #A3AEA7`. Remap Night category/chart accents from cool mint/slate to dusty low-chroma lavender (sleep), warm terracotta-sand (feed), and muted sage (diaper), all verified in `scripts/lint-copy.py`.
- **Night `"Hranjenje"` / `"Završi san"` action contrast fix (`NurseryButtonStyles.swift`, `HomeActiveSleepStrip.swift`, `HomeActiveFeedStrip.swift`):** Ensure night tonal/filled live-timer buttons (`Hranjenje` / `Sačuvaj podoj` and `Zaustavi` / `Završi san`) pass `>= 4.5:1` text contrast on Night v3 `#101413` / `#1D2422` with the new dusty/warm accents.
- **Calm copy & age-format pass (`Localizable.xcstrings`, `L10n`, `SerbianFormatter.swift`):** Scrub any remaining exclamation marks in user-facing copy and unify age formatting to **one** compact form for pills (`"6 ned 2 d"`) and **one** long form for prose everywhere.

> **Hard Build #1 Exclusions:** Do **not** bundle `"Zašto?"` age ranges (gated on pediatrician sign-off before Wave 2), `Uspomene`/photos, sleep-record celebration, weekly Rhythm Card, Concept C `Ritam`, `Noćni mir` full screen, or `Pitaj` into the Pastel skin PR.

---

### 3.2 Post-Pilot Global Haptics & Motion Deltas

- **Haptics (`HapticMap.swift`, `RootView.swift`):**
  - Suppress `.selection` sensory feedback during Night Calm (`21:00–07:00`) inside `HapticTriggerModifier` (currently fires whenever `hapticsEnabled` is on).
  - Remove `.haptic(.tabChange, trigger: store.selectedTab)` in `RootView.swift` so tab switches are silent (keeping the single `.symbolEffect(.bounce)` icon transition).
  - Add quantized `H6` Milestone Soft constant feedback (`.impact(flexibility: .soft, intensity: 0.35)` by day, `0.22` in Night Calm, gated through `HapticTriggerModifier`) for `Sačuvaj u Uspomene` and monthly photo saves.
- **Motion tokens (`MotionResolver.swift`):** Add `pressSoft` (`easeOut 0.08`, scale `0.985`, opacity `0.92` for secondary rows/`"Zašto?"`), `expand` (`spring 0.28, bounce 0`), and `flourish` (`spring 0.45, bounce 0.15` for rare daylight moments only), and honor `\.accessibilityPrefersCrossFadeTransitions` alongside `\.accessibilityReduceMotion`.

### 3.3 `Početna` (Home) — Post-Pilot / Wave 2+

- **Numbers-only `Danas` tiles + `"Od hranjenja"` card:** Reshape `HomeDanasBlock` into numbers-only summary tiles (`San`, `Hranjenja`, `Mokre`) plus the `"Od hranjenja"` elapsed card (`TimelineView(.everyMinute)` leaf cadence, `numericText` roll at `+60 ms` post-commit, spoken full-word VoiceOver labels without range chatter). Zero range bars, dots, or inline citations on `Početna`.
- **`"Zašto?"` half-sheet (`ADR-031` amending `ADR-029` — after pediatrician sign-off before Wave 2):** Add a `>= 44 × 44 pt` `"Zašto?"` trigger (`pressSoft`, silent) opening a `.medium` `.sheet` (`.presentationDragIndicator(.visible)`) containing the clinically signed-off age range, plain-language explanation, passive `"when next?"` context, and peer-reviewed sources (AAP, NSF, AASM).
- **Navigation & ledger wiring:** Tapping a `Danas` tile navigates to `Ritam` filtered to that category (`pressSoft`, silent). Add tap-to-edit on `HomeRecentEntriesSection`'s 3 canvas rows and a `"Svi zapisi"` link routing into `Ritam`'s history list once `Uspomene` replaces the `Zapisi` tab (`ADR-030`).
- **Age pill & greeting bubble:** Add a read-only compact age pill (midnight update, zero animation/haptic) and a once-per-cold-launch gouache hedgehog (`Motion.arrive` + `40 ms` bubble stagger; opacity-only under Reduce Motion) with a static period-ended greeting bubble emphasizing at most one bold value.

### 3.4 `Ritam` — Post-Pilot (Governed by Concept C, `FD #15` + `FD #19`)

- **Layout:** Built on **Ritam Concept C** (`FD #15`: single 24h ring + non-scrolling 7-row linear day-picker strip; weekly stacked bar charts are not built).
- **Ranges & citations behind `ⓘ` / `"Zašto?"`:** No permanent `"Uobičajeno 14–17 h"` band on the ring/strip and no inline range/citation sublines on stat tiles; tapping `ⓘ` opens the `"Zašto?"` info sheet with clinically reviewed ranges and sources.
- **Neutral `Obrazac nedelje` card:** Rendered **only** when `>= 5` days of stable logged data exist (zero `"not enough data"` placeholder card). Copy stays strictly observational and neutral — never alarmist if night sleep shortens (omit the card when no calm pattern applies). Per `FD #19` and `AGENTS.md` Invariant #6, this developmental card **keeps one visible inline source line** plus the non-medical reminder.
- **Night & motion discipline:** Day-picker and arc selection fire `.selection` haptics in Day mode only (silent `21:00–07:00`); skip the initial `0.7 s` `draw` animation in Night Calm and under Reduce Motion.

### 3.5 `Nauka` (Library) — Post-Pilot

- **No `Pitaj` in `v1.0` / `v1.1`:** Keep `Nauka` free of any `"Pitaj Mali Ritam"` entry or teaser until `v1.2.0`.
- **Inline citations stay visible (`FD #19`):** Keep one concise source line directly visible on each `Nauka` card (`Barr, Dev Med Child Neurol, 1990`) plus one aligned footnote non-medical disclaimer at the bottom of the list (`AGENTS.md` Invariant #6).
- **`"Baš sada, za ovaj uzrast"` card & category filter chips:** Add the weekly age-matched top card (static reading hedgehog, updates weekly) and uniform horizontal filter chips (`Sve / San / Hranjenje / Plač / Za tebe`, `>= 44 pt` hit target, `.contentMargins(.horizontal, 20)`, flow-wrap custom `Layout` at AX sizes, `.isSelected` trait, scroll position preserved, Day-only `.selection` haptic, quiet `"Za ovu temu još nema tekstova."` empty filter state).

### 3.6 `Noćni mir` (Dedicated 3 a.m. Sleep Timer View) — Post-Pilot

Today `"Noćni mir"` is only the Night v3 theme name while active sleep renders inside `HomeLiveTimerSurface` + `SleepLiveActivityWidget`. Building the dedicated 3 a.m. screen post-pilot requires:

- **Palette & contrast:** Night v3 `#101413` canvas + `#E4E6E1` hero/primary ink + dusty lavender (`55–60%` opacity) and warm terracotta-sand surfaces (`>= 4.5:1` contrast verified on both `"Završi san"` and `"Hranjenje"` buttons; `>= 60 pt` height, stacked at AX sizes).
- **Static night ring (`FD #19`):** Single `Canvas` / `Circle` dim static ring (`~10%` track / muted dusty lavender stroke) with **zero hourly or goal-like fill**, zero glow, and zero pulse.
- **Minute-cadence hero:** Leaf `TimelineView(.everyMinute)` (`42 min` -> `1 h 05 min`, SF Pro Rounded Bold `.monospacedDigit()`, `ViewThatFits` anti-clip, static `"UŽIVO"` badge under Reduce Motion; elapsed computed from stored `startedAtUtc` across app relaunches).
- **Summary card (`"Noćas: X buđenja · Y sna od 21:00"`):** Tonal lift `<= 4–6%` on `#101413`; citation collapsed behind an `"Izvor"` tap (`FD #19`); explanatory reassurance prose shown on the first 3 nights only, then just the summary line.
- **`"Završi san"` commit:** Commits at `0 ms`, fires Night-clamped `H3b` (`playSleepStopped`), crossfades (`0.25 s`) to `Početna` with `numericText` roll and Undo capsule.

### 3.7 `"Prvi put"` Sleep Record & Monthly Photo Moment (`Uspomene`) — Post-Pilot

- **Guardrailed `"Najduži san do sada"` celebration (`FD #19`, `ADR-031` amending `FD #11`):**
  - **4 hard gates:** (1) **Daylight only** (`>= 07:00`, ideally `09:00–20:00`; never in Night Calm `21:00–07:00`; silently filed into `Uspomene` if unopened `> 48 h`), (2) **`<= 1` celebration per `14` days** (and max 1 celebration/day across all firsts), (3) **`>= 30 min` longer** than the baby's prior longest sleep, and (4) **explicit off switch** in Settings.
  - **Calm sheet & inline source:** Dismissible `.large` `.sheet` (`.interactiveDismissDisabled(false)`, zero `onAppear` haptic, `flourish` entrance once, whole duration rendered without slot-machine count-up, `6–8` static `Canvas` gouache shapes settling over `1.2 s` and omitted under Reduce Motion). Keeps **one visible inline source line** (`Rivkees, Pediatrics, 2003 · Svaka beba ima svoj tempo.`) plus the non-medical reminder (`AGENTS.md` Invariant #6).
  - **Actions:** `"Sačuvaj u Uspomene"` commits at `0 ms`, fires `H6`, dismisses, shows Undo (`"Sačuvano u Uspomene · Poništi"` — Undo removes it without re-presenting the sheet), and plays a single `.symbolEffect(.bounce)` on the `Uspomene` tab icon (zero badge count). `"Podeli karticu"` uses `ShareLink` + matte `ImageRenderer` (zero `.glassEffect()`, baby name off by default). `"Zatvori"` dismisses silently.
- **Monthly photo moment (`ADR-030` + Feel Spec §8):**
  - Shown once on the month-day during daylight (`09:00–20:00`) with `"Samo ako želiš."` copy; `"Zatvori"` (`>= 44 × 44 pt`) dismisses silently for the month with zero reminders.
  - Uses out-of-process `PhotosPicker` (zero photo-library permission prompt), `0.25 s` opacity fade-in, `H6` + Undo on save, Class A on-device + `BackupCrypto` storage (`ADR-030`), calm inline error copy on load failure, `0.85` photo brightness in Night v3, and a grid showing only captured months (never highlighting missed months). Any developmental line on the card keeps one visible inline source.

### 3.8 Widgets, StandBy & Live Activities Mascot (`FD #19` · `ADR-031`) — Post-Pilot

- Unlock static gouache hedgehog artwork on `LatestLedgerWidget`, `v1.1` StandBy (`B1`), `SleepLiveActivityWidget`, and `FeedLiveActivityWidget` using bundled widget-extension assets.
- Preserve every `ADR-004` / `AGENTS.md` boundary: Home Screen widgets read only sanitized opt-in `WidgetProjection.json` (zero baby name, zero notes, zero photos, zero `Dnevna nega`), Live Activity write intents keep `.requiresAuthentication`, timers keep native `Text(timerInterval:)`, payload stays `< 4 KB`, and Lock Screen height stays `<= 160 pt`.

### 3.9 `Pitaj` (`v1.2.0` — Separate AI Subscription)

Already architected in `ADR-028` and repriced in `ADR-029`; feel rules to fold into the `v1.2.0` build spec:

- Tappable pre-answer transparency chip (`"Čitam ritam: …"`), silent on tap; calm static hedgehog waiting state with **zero token-by-token typewriter streaming**.
- Ordered 3-part fade-in (`0.2 s` + `60 ms` stagger via `Motion.arrive`; simultaneous under Reduce Motion): *Šta je često*, *Male stvari za sada*, *Kada pozvati pedijatra*. ***"Kada pozvati pedijatra"* is never collapsed** in Day or Night mode.
- Keeps **one visible inline source line** + non-medical footer (`FD #19`), 1-tap `"Sačuvaj za pedijatra"` (`bookmark` -> `bookmark.fill` + Undo pill), calm inline retry on failure (zero error haptic), and `"AI · posebna pretplata"` pill with zero mid-answer paywalls.

---

## 4. Open Question & Proposed (Not Decided) Items

These items appeared in the draft feel spec but are **intentionally excluded from `Founder Decision #19` and `ADR-031`**. Do not implement them without an explicit Product Owner call during `/brainstorm`:

### 4.1 Open Question

- **Tapping `"Hranjenje"` on `Noćni mir` while sleep is running:** Choose between **(a)** ending the active sleep and starting the feed in one atomic commit with one Undo reversing both (requires extending `AppStore`'s single-target `undoBanner` to support compound Undo actions), or **(b)** keeping the sleep timer running alongside feed (matching today's dual-timer `HomeLiveTimerSurface` behavior).

### 4.2 Proposed, Not Decided

1. **Auto-opening `Noćni mir` (`21:00–07:00`):** Routing cold/foreground app opens straight into `Noćni mir` whenever a sleep timer is running at night.
2. **`> 6 h` active-sleep check:** Showing an inline `"Duže od 6 h. Da li je san i dalje u toku?"` (`Da` / `Završi`) prompt on `Noćni mir` (reconcile with `ADR-023` `P6a` forgotten-timer trim).
3. **Sleeping hedgehog tap sigh:** Optional unannounced tap reaction on `Noćni mir` (`<= 6 s` `PhaseAnimator` breath + two-beat whisper haptic + dim radial halo; compare against `ADR-027`'s `v1.2` daytime-only mascot tap slot).
4. **`"Tihe vibracije noću"` ("Silent night haptics") toggle:** Separate Settings switch muting `21:00–07:00` haptics while keeping daytime haptics enabled (today one `"Taktilni odziv"` switch + automatic Night Calm clamping governs all haptics).
5. **Swipe-to-delete on `Početna`'s 3-entry ledger:** Adding `.swipeActions` delete directly on `HomeRecentEntriesSection` (note `ADR-024` §j invariant: edit/delete must never be hidden *solely* behind swipe).
6. **Sleep-timer pad morph on `Početna`:** Morphing the `Spavanje` pad into an inline timer via `matchedGeometryEffect` while shrinking sibling pads (versus keeping `CALM-UX-003`'s unified `HomeLiveTimerSurface` shipped in `#72`).
7. **Read-article `60%` icon-tile tint in `Nauka`:** Dimming a read article's category icon tile to `60%` opacity (adds local read-state persistence).
8. **iOS 18+ `.navigationTransition(.zoom)` in `Nauka`:** Zoom push from `"Baš sada"` / article cards with standard push fallback on iOS 17.

---

## 5. Physical-iPhone Acceptance Checklist (Trimmed to Gaps)

*(Run via TestFlight on physical iPhones in Day and Night `21:00–07:00`, flat on a wooden nightstand and in hand; simulator cannot verify `CoreHaptics` acoustics or OLED dark luminance.)*

**Build #1 ("Pastel skin")**
- [ ] **Palette parity:** Day uses softened pastel fills + plum ink with `#216052` retired; Night uses `#101413` canvas + `#E4E6E1` ink + dusty lavender/sand/sage accents (`>= 4.5:1` on night `"Hranjenje"` and `"Završi san"`). `Increased Contrast` drops decorative tints cleanly.
- [ ] **Calm copy:** Zero exclamation marks in app copy; one compact pill age format and one prose age format everywhere.

**Post-Pilot / Wave 2+**
- [ ] **Haptic silence & night clamp:** Tab switches, sheet open/close, Cancel/`Zatvori`, and Night Calm (`21:00–07:00`) chip/day-picker selections are silent; nightstand commits at 1 m are inaudible while white-noise audio keeps playing untouched.
- [ ] **Citations & ranges rule:** `Početna` tiles, `Ritam` Concept C data surfaces, and the `Noćni mir` summary show numbers only by default and open ranges + sources via `"Zašto?"` / `"Izvor"` / `ⓘ`; `Nauka`, `Obrazac nedelje`, `Prvi put`, monthly photo, and `Pitaj` (`v1.2`) show one inline source line + non-medical reminder.
- [ ] **Ritam Concept C & pattern card:** `Obrazac nedelje` appears only with `>= 5` stable days, never alarms when night sleep shortens, and Night Calm skips the ring/strip grow/draw animation.
- [ ] **`Noćni mir` static ring:** Ring is dim and static (zero hourly/goal fill, zero pulse/glow); hero updates once per minute without clipping at `AX5`.
- [ ] **Sleep-record guardrails:** `"Najduži san do sada"` never fires in `21:00–07:00`, fires at most once per `14` days only when `>= 30 min` longer than the prior record, respects its Settings off switch, uses `<= 8` one-shot static shapes (none under Reduce Motion), and shares a matte baby-name-off card.
- [ ] **Widgets, StandBy & Live Activities:** Hedgehog renders cleanly within `<= 160 pt` / `< 4 KB` limits; `WidgetProjection.json` exposes zero baby name, notes, photos, or `Dnevna nega`.
