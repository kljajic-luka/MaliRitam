# Signature "WOW Effect", Craft Guardrails & SemVer Versioning Specification (`ADR-027`)

> **Normative Decision:** [`ios/DECISIONS.md`](../../ios/DECISIONS.md) (`ADR-027`) · **Founder Call:** [`docs/FOUNDER_DECISIONS.md`](../FOUNDER_DECISIONS.md) (Row 11) · **Archived Research Input:** [`docs/research/2026-11-27-mali-ritam-wow-effect-research.md`](../research/2026-11-27-mali-ritam-wow-effect-research.md)
> **Harmonized With:** `ADR-024` (Calm Premium v3), `ADR-025` (Tactile Craft v4 — [`TACTILE_CRAFT_V4_ROADMAP.md`](TACTILE_CRAFT_V4_ROADMAP.md)), `ADR-026` (3 a.m. Forgiveness & Lifecycle — [`2026-11-26-next-gen-craft-and-lifecycle-roadmap.md`](2026-11-26-next-gen-craft-and-lifecycle-roadmap.md)), and [`ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`](../../ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md)
> **Status:** Builder-Checked Specification Ready for Product Owner Sign-Off (`2026-11-27`) · **Zero SQLite DDL (`SQLite v3`, `Backup v2` intact)**

---

## 1. Intent & 3 a.m. Caregiver Why

Mali Ritam already nails local-first privacy, 2-tap speed, audio-safe haptics, and 3 a.m. forgiveness (`ADR-024`–`ADR-026`). What separates a respected utility from an unforgettable indie heirloom a mother turns toward her partner at breakfast (*"Look who made this"*) is **three quiet, non-gimmicky moments** spanning the complete emotional arc:

1. **First 60 Seconds (Onboarding -> Very First Log):** At 3:17 a.m. the app lowers its voice in hushed Serbian (`ti`-form Ekavica) / English adult prose, frames newborn age in human days (*"Dan 14 na ovom svetu"* / *"Day 14 in this world"*), and lets the gouache hedgehog on `Početna`'s empty state settle gently into `.resting` once right after the very first durable commit—never blocking or delaying logging, and stepping quietly aside from log #2 onward.
2. **Every Day on the 24-Hour Clock (`Ritam`):** A zero-permission, pure-Swift offline NOAA / Jean Meeus **Solar Twilight Rim** paints real local dawn, daylight, golden twilight, and night around the outer ring of `RhythmRadialClockView` using `TimeZone.current.identifier` (no CoreLocation prompt, no moon phase) so mothers literally watch winter nights shorten toward spring.
3. **First Organic Share (Instagram Stories, Viber & WhatsApp):** Inside `FamilyPostcardSheet`, one tap exports either a **Transparent `"Ritam Sticker"` PNG** (`isOpaque = false`, ring + human day line + small static gouache hedgehog + tiny `mali ritam` wordmark, zero counts by default) to paste over a faceless photo of tiny socks or morning coffee, or a matte **Concentric `"Ritam Razglednica"` Image Postcard** (counts on by default, nickname off by default) for Viber/WhatsApp family threads—sharing one unified `Canvas` ring-drawing pipeline with the `Ritam` clock so every export inherits the real local solar twilight rim automatically.

---

## 2. Goals, Non-Goals & Anti-Goals (5-Rule Taste Filter & `ADR-027` Rejections)

### Goals
- Ship **3 tightly scoped, zero-DDL WOW moments (`WOW-001` .. `WOW-004`)** in **Build #1** (~1 week slip accepted by Founder; target **~8 December 2026**), verified via a mandatory **Codemagic simulator motion/visual video** reviewed on iPad before TestFlight upload.
- Build **one shared pure-SwiftUI `Canvas` ring-drawing primitive** (`RhythmRingRenderer`) reused across `RhythmClockCanvas` (Build #1), `RitamStickerExportView` & `RitamPostcardExportView` (Build #1), and `v1.1.0` `GrowthRingsView` (`FEAT-110-GROWTH-RINGS`).
- Preserve **100% Linux-testable core logic** for circadian welcome resolution, human day-scale formatting, NOAA solar twilight math, and export privacy filtering.
- Cleanly slot every remaining research candidate into `v1.1.0` / `v1.2.0` and permanently ban high-risk or duplicate gimmicks.

### Non-Goals (Strictly Out of Build #1)
- **Zero SQLite DDL changes:** Stay on `PRAGMA user_version = 3` and `JSONBackupCodec.schemaVersion = 2`.
- **Zero Day/Night v3 palette rewrites in Build #1:** Night v3 (`#101413`, relative luminance `0.0066`) already exceeds anti-smear thresholds (`#0B0907` = `0.0028`), and Day `#F7F4EF` stays locked (`ADR-024`, `54/54` WCAG pairs). Candlelight Amber + optional static Day cotton-paper Metal shader belong in `v1.1.0` `ProFeature.extraCraftThemes` (`FEAT-110-P6b`).
- **Zero new third-party SDKs, permissions, or URL schemes:** No CoreLocation, no `NSPhotoLibraryAddUsageDescription` (use native `ShareLink` + `UIPasteboard.general.image`), no `instagram-stories://` Meta App ID, no Lottie/Rive, no `SwiftData`.

### Permanently Rejected Anti-Goals (`ADR-027` Anti-Gimmick Registry)
Any future PR introducing the following must be rejected during `/independent-review`:
1. **Liquid Glass Quick-Log Morph (`#6`):** Collapses 2-tap capture into a 3-tap flow, replaces the `ADR-025` 3-pad Bedside Instrument Deck, and violates `ADR-026`'s matte-home rule.
2. **Tactile *"Ušuškavanje"* Hold-to-Sleep Gesture (`#10`):** Directly collides with `CRAFT-007`'s Hold-for-Timer `.contextMenu` on the Sleep pad and risks misread slow 3 a.m. taps.
3. **Direct `instagram-stories://` Deep Link / Meta App ID (`#3` trim):** Introduces Meta platform registration coupling and `LSApplicationQueriesSchemes` surface area; native `Copy PNG` + `ShareLink` achieves the exact Strava transparent-sticker workflow with zero Meta dependency.
4. **Lunar / Moon Phase Display on the 24h Clock (`#4` trim):** Balkan folk beliefs blaming full moons for disrupted infant sleep edge dangerously close to Mali Ritam's permanent ban on "stormy leap" pseudoscience (`ADR-023` §3 #4).
5. **`"First 5+ Hour Stretch"` Milestone Keepsake (`#7` trim):** Acts as a sleep-performance achievement that induces guilt for parents of frequent-waking infants (`ADR-006`, `ADR-023`).
6. **Duplicate First-Log Haptic (`#1` trim):** First commit already triggers `NurseryHaptics.playFeedSaved` / `playDiaperSaved` / `playSleepStarted`; firing a second `.sensoryFeedback` would cause an unwanted double-buzz.

---

## 3. Non-Negotiable Technical & Platform Guardrails (iOS 17–26)

1. **`ImageRenderer` Matte-Only Rule (iOS 26 `.glassEffect()` Drop):** Because iOS 26 `ImageRenderer` omits GPU-composited `.glassEffect()` layers in exported bitmaps, `RitamStickerExportView` and `RitamPostcardExportView` MUST be standalone pure SwiftUI + `Canvas` views with **zero `.glassEffect()` modifiers** (and zero `.ultraThinMaterial`), rendered on demand at `scale = 3.0` (`1080 × 1080` or `1080 × 1350` px target) and `colorMode = .nonLinear`.
2. **`.sensoryFeedback` Quantization Rule (`FB21333309` Prevention):** Passing continuously varying `intensity:` floats into `.sensoryFeedback` leaks cached `UIImpactFeedbackGenerator` instances on iOS 17–26 (fixed in iOS 27). `HapticMap.swift` MUST continue passing only fixed quantized constants (`.selection`, `.impact(weight: .light)`, `.warning`, `.error`) and route all sculpted/variable tactile feedback exclusively through `NurseryHaptics`'s single `playsHapticsOnly = true` `CHHapticEngine`.
3. **OLED Anti-Smear & Dark-Nursery Photometry Lock:** Retain Night v3 `#101413` (`L = 0.0066 > 0.0028` smear floor) as the free default. Never introduce pure `#000000` backgrounds without a future opt-in toggle. Share-preview sheets MUST default to the active Night v3 palette during `21:00–07:00` (or when Night theme is active) with a 1-tap toggle to Warm Linen (`#F7F4EF`) so tapping Share at 3 a.m. never flashes a bright white card into a dark nursery.
4. **Narrow Mascot-on-Export Amendment (`ADR-027` amending `ADR-024` / Founder Row 11):** Permit a small, **static** (zero animation) gouache hedgehog (`MascotView` / asset `mascot_resting` or `mascot_sleeping`) **strictly on user-initiated visual exports** (`RitamStickerExportView` and `RitamPostcardExportView`). Widgets, Live Activities, CSV exports, Checkup PDFs, and plain-text `Za smenu` remain strictly mascot-free.
5. **Zero-PII Privacy Vault & Logging Lock (`ADR-023` §7–§8):** `RitamExportSanitizer` (pure `RhythmDomain` model) MUST guarantee that `Dnevna nega` (`care_items`/`care_entries`), free-text `events.note`, raw birth date ISO, baby nickname (unless explicitly toggled on in Postcard), and city/timezone names NEVER enter Sticker or Postcard payloads. `DiagnosticsManager` logs only static `privacy: .public` operation tokens (`op=render_ritam_sticker`, `op=render_ritam_postcard`, `op=copy_ritam_sticker`)—never counts, day numbers, or render text.
6. **120 Hz ProMotion & Battery Discipline:** Zero new `TimelineView(.animation)` loops. Solar twilight angles compute once per `(dateKey, timeZone.identifier)` and cache in memory (`O(1)` lookup on `Canvas` redraw). On-demand `ImageRenderer` runs only when the user taps Copy/Share (never live on every scroll tick); if rendering exceeds `300 ms`, display the existing static/waiting hedgehog cue until the PNG is ready.
7. **Hardware Reality (`iPad + iPhone Only`):** All pure logic (`SolarEphemeris`, `CircadianWelcomeResolver`, `RitamExportBuilder`, `HumanAgeFormatter`) compiles and tests at `$0` on Linux (`./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main`). Visual/motion verification of the 3 WOW moments runs via **`codemagic.yaml` simulator screen recording** reviewed by the Product Owner on iPad **before** triggering `.github/workflows/testflight-upload.yml` Build #1.

---

## 4. Top-10 Research Candidate Verdict & SemVer Harmonization Matrix

| # | Research Candidate | Final Verdict | Target Release | Entitlement | Critical Repo Reconciliation |
|---:|---|---|---|---|---|
| **1** | Circadian Welcome & First-Log Hedgehog Settling | **BUILD (Adapted)** | **Build #1 (`v1.0.0`)** | `FreeCore` | Onboarding lands on `Početna` (not `Ritam` clock), so the empty-state hedgehog in `HomeDanasBlock` settles once into `.resting` after first durable commit (`<= 450 ms`, zero extra haptic). Uses existing `ti`-form Serbian Ekavica + `"Dan N na ovom svetu"` in `HomeDanasBlock` header. |
| **2** | Smear-Free Candlelight Obsidian & Static Cotton-Paper Shader | **DEFER & MERGE** | **`v1.1.0`** | `ProFeature.extraCraftThemes` | Night v3 `#101413` (`L=0.0066`) is already smear-free; Day `#F7F4EF` stays locked (`ADR-024`). Fold calibrated Candlelight Amber + optional static Day `[[stitchable]]` Metal `.colorEffect` grain (disabled under `colorSchemeContrast == .increased`) into existing `FEAT-110-P6b`. |
| **3** | Privacy-Safe `"Ritam Sticker"` & Concentric Family Postcard | **BUILD (Trimmed & Unified)** | **Build #1 (`v1.0.0`)** | `FreeCore` | Unifies & ships `ADR-026` `FEAT-110-BABINE` early inside `FamilyPostcardSheet` alongside plain-text fallback. Drops `instagram-stories://` Meta deep link; uses pure `Canvas` + `ImageRenderer` (`0` `.glassEffect()`) + static hedgehog (`ADR-027` amendment). |
| **4** | Living Astronomical Rim & Tactile Day-Scrubbing Clock | **SPLIT (Solar Rim Only in B1)** | **Rim: Build #1 · Scrub: `v1.1.0`** | `FreeCore` | Pure Swift NOAA solar twilight rim ships in Build #1 (zero Location prompt, shared with Sticker/Postcard). **Moon phase permanently cut.** Rotary day-scrubbing with discrete per-day `NurseryHaptics` detent ships in `v1.1.0` (`FEAT-110-CLOCK-SCRUB`). |
| **5** | 30-Day `"Growth-Ring"` Tapestry (Tree-Ring Zoom) | **PROMOTE & REPLACE** | **`v1.1.0`** | `7d` `FreeCore` · `30d+` & Art Print `ProFeature.longRangeRhythm` | **Supersedes `ADR-026` `v1.3.0` `FEAT-130-SOFT-RIBBON`.** Reuses Build #1 `RhythmRingRenderer` for 7 free rings and 30–365d Pro botanical growth rings + `4:5`/`9:16` framed `ImageRenderer` export. |
| **6** | Liquid Glass `"Breathing"` Quick-Log Morph (iOS 26) | **PERMANENT REJECT** | — | *Cut* | Breaks 2-tap rule (adds 3rd tap), replaces `ADR-025` 3-pad deck, violates `ADR-026` controlled Liquid Glass scope. |
| **7** | Quiet `"40 Dana"` & `"100 Podoja"` Unfolding Keepsakes | **BUILD (Trimmed, Zero-DDL)** | **`v1.1.0`** | `FreeCore` | Computed from birth date & native events (`legacySourceId == nil`); strictly *7 noći*, *Prvih 40 dana* (secular optional chapter), *100 podoja zajedno*. **Cut `"First 5+ hour stretch"`** (sleep-performance guilt). Daytime-only `09:00–20:00`, dismissible header badge, retroactive. |
| **8** | 3 a.m. Night Lantern & Sleepy Hedgehog Tap Sigh | **REDESIGN & MERGE** | **`v1.2.0`** | `FreeCore` | Merged into `ADR-026` `FEAT-120-MASCOT-STATES`. **Cut night lantern glow** (adds 3 a.m. light) and keep mascot off `Početna` once entries exist (`ADR-024` Row 11); allow silent daytime-only tap ear-twitch/sigh on empty/onboarding/waiting surfaces. |
| **9** | Folded-Note `"Smena"` (Partner Shift Handoff Flip) | **DEFER (Optional)** | **`v1.2.0`** | `FreeCore` | Optional `300 ms` Y-axis card flip into `Za smenu` (`FEAT-120-SMENA-FLIP`), `.opacity` fade under `Reduce Motion`, never obscuring primary logging. |
| **10** | Tactile `"Ušuškavanje"` (Reversible Tuck-In Hold) | **PERMANENT REJECT** | — | *Cut* | Directly collides with `CRAFT-007` Hold-for-Timer on the Sleep pad and risks 3 a.m. misfires. |

---

## 5. Approaches Considered & Locked Execution Choice

| Approach | Shape | Trade-Offs | Verdict |
|---|---|---|---|
| **`(Locked)` Approach A — 4 Lane-Pure Slices (`WOW-001` .. `WOW-004`, `<= 400` net Swift LOC each) in 1 Autonomous Subagent Session + Codemagic Video Gate** | Sequential `self` builders (`Account B` Core -> `Account A` Welcome/Clock -> `Account A` Sticker/Postcard -> `Account C` CLI/UITests/Docs) with fresh read-only `research` `/independent-review` after each slice, then Codemagic simulator video review on iPad before TestFlight Build #1. | Preserves strict lane ownership and `<= 400` LOC audit clarity, keeps all math/sanitization Linux-testable, eliminates cross-chat doc drift, and catches visual defects on iPad before Build #1 upload. | **Selected** |
| **Approach B — 4 Separate Fresh Chats** | One manual chat per PR (`WOW-001` .. `WOW-004`). | Same code hygiene, but adds 4× founder kickoff overhead across the ~1 week Build #1 window. | Rejected |
| **Approach C — 2 Large Mixed PRs** | Combines all Core + UI + Export + Tests into two `> 600` LOC diffs. | Violates `<= 400` LOC review budget and mixes pure domain math with SwiftUI rendering changes. | Rejected |

---

## 6. Locked Build #1 Design Contract (`WOW-001` → `WOW-004`, `SQLite v3` Zero-DDL)

### 6.1 Shared Ring Drawing Pipeline (`RhythmRingRenderer.swift`)
- **Location:** `ios/LittleRhythmApp/Views/Ritam/RhythmRingRenderer.swift` (`<= 220` lines, pure SwiftUI `Canvas` / `GraphicsContext` drawing helpers, zero `.glassEffect()`, zero `AppStore` dependency).
- **Responsibilities:**
  1. `drawSolarTwilightRim(in:center:innerRadius:outerRadius:solarTimes:palette:increasedContrast:)` — draws real dusk->night->dawn arc + subtle golden/blue twilight transition feathering **exclusively on the outer `3.5 pt` (`4.5 pt` Increased Contrast) perimeter rim** outside `bandOuter` (omitted silently when `solarTimes == nil` or polar day/night yields no crossing). **Builder-Check Call #7:** The inner shaded `drawNightBand` wedge remains strictly fixed at `20:00–06:30` so it always agrees with `RhythmEngine`'s green Day / blue Night sleep arc classification (`arc.isNight`) and `RhythmDaySegmentsSheet` `"Dan"`/`"Noć"` tags — preventing December Belgrade 16:00–20:00 green day-sleep arcs from sitting inside a dark night wedge.
  2. `drawSingleDayRing(in:center:radius:lineWidth:day:palette:isSelected:)` — draws track, sleep arcs (`chartDaySleep`/`chartNightSleep`), and feed dots (`chartFeedMarker`) using `RhythmClockGeometry`.
  3. `drawConcentricRings(...)` — used by `RhythmClockCanvas` today (7 days) and designed with an explicit `days: [RhythmDaySummary]` + `ringStyle` parameter so `v1.1.0` `GrowthRingsView` (`7` free / `30+` Pro) plugs in without rewriting geometry.

### 6.2 WOW #1 — Circadian Welcome, Human Day-Scale Age & First-Log Hedgehog Settling
- **Domain (`RhythmDomain/CircadianWelcomeResolver.swift`, `<= 120` lines):**
  - `enum CircadianPeriod: String, Equatable, Sendable { case lateNight, morning, day, evening }`
    - `lateNight`: `23:00 ..< 05:00` local time
    - `morning`: `05:00 ..< 11:00`
    - `day`: `11:00 ..< 19:00`
    - `evening`: `19:00 ..< 23:00`
  - Pure resolver `CircadianWelcomeResolver.period(for: Date, in: TimeZone) -> CircadianPeriod` + formatted `HH:mm` string for `lateNight`.
  - **Human Day-Scale Age (`SerbianFormatter.formatWorldDayLabel(birthDateIso:now:timeZone:locale:)`):**
    - Day `0` (`days == 0`): `"Dan 1 na ovom svetu"` / `"Day 1 in this world"` (human 1-indexed day count: birth day = Day 1, consistent with `"Dan 14 na ovom svetu"` on day 14).
    - Days `0 ..< 100` (human Day `1 ... 100`): `"Dan \(days + 1) na ovom svetu"` / `"Day \(days + 1) in this world"` (cleanly covering newborn *Prvih 40 dana* and global *First 100 Days* without clinical decimals or cultural prescriptions).
    - Days `>= 100`: falls back cleanly to existing `SerbianFormatter.formatBabyAge(...)` (`"4 meseca"`, `"4 months"`, etc.).
    - Negative/invalid dates return `nil` (never crash, never show `0` or negative days).
- **Onboarding Welcome Copy & Zero-Flash 3 a.m. Entry (`OnboardingView.swift`, `OnboardingStepViews.swift`, `RootView.swift`, `ThemeResolver.swift`, `L10n.swift`, `Localizable.xcstrings`):**
  - **Founder Builder-Check Call #1 (Zero-Flash 3 a.m. Onboarding on Light Mode iPhones):** When `!hasCompletedOnboarding` AND `themePreference == .system` AND `CircadianWelcomeResolver.period(for: now, in: timeZone) == .lateNight` (`23:00–05:00`), `RootView` (including `!store.isBootstrapped` pre-load state) resolves straight into **Night v3 `#101413`** automatically — without changing `UserPreferences.autoNightHoursEnabled`'s post-onboarding default (`false`), preserving 100% of existing `ThemeResolver` / `CoreTestRunner` tests while eliminating any bright white flash at 3:17 a.m.
  - Strictly **gender-neutral informal `ti`-form Serbian Ekavica** (matching 100% of existing `L10n` strings like `"Zapiši samo ono što želiš da zapamtiš."`), zero exclamation marks, zero *"mama"* pet names, zero toxic positivity:
    - `lateNight` (`23:00–05:00`):
      - **`sr-Latn`:** `"Tišina u \(time). Ne moraš ništa da držiš u glavi — samo ostavi ovaj trenutak ovde."`
      - **`en`:** `"Awake at \(time). You don't need to hold it all in your head — just leave this moment here."`
    - `morning` (`05:00–11:00`):
      - `sr-Latn`: `"Dobro jutro. Tvoja mirna sveska za prve mesece."`
      - `en`: `"Good morning. A calm notebook for the first months."`
    - `day` (`11:00–19:00`):
      - `sr-Latn`: `"Mirna sveska za prve mesece. Bez naloga, bez pritiska."`
      - `en`: `"A calm notebook for the first months. No account, no pressure."`
    - `evening` (`19:00–23:00`):
      - `sr-Latn`: `"Mirno veče. Zapiši samo ono što želiš da zapamtiš."`
      - `en`: `"Quiet evening. Record only what you want to remember."`
  - During `lateNight` (`23:00–05:00`), `OnboardingWelcomeStep` switches the mascot pose from `.wave` to `.sleeping`.
  - Preserves all existing `onboarding.*` accessibility identifiers (`onboarding.next`, `onboarding.back`, `onboarding.start`, `onboarding.skip`, `onboarding.nickname`, `onboarding.birthDateToggle`, `onboarding.importCSV`).
- **Home Human-Day Header & One-Time First-Log Hedgehog Settling (`HomeView.swift`, `HomeDanasBlock.swift`, `RootView.swift`, `AppStore.swift`):**
  - `HomeView.optionalHeaderSubtitle` uses `formatWorldDayLabel` (when `birthDateIso` is within the first 100 days, else `formatBabyAge`), preserving optional nickname prefix (`"Ana · Dan 14 na ovom svetu"` or `"Dan 14 na ovom svetu"`).
  - **First-Log Settling State (`UserPreferences.hasPlayedFirstLogSettle: Bool = false`, zero SQLite DDL via `decodeIfPresent`) — Builder-Check Call #6:**
    - `hasPlayedFirstLogSettle` gates **strictly the one-time settling animation**; Home's empty-state `56 pt` `MascotView` MUST remain visible whenever `summary.isEmpty == true` (including after Undo or deleting all records, preserving `ADR-024` Row 11).
    - Any CSV import (`commitExternalCSVImport`) or backup restore (`restoreJSONBackup`) importing **`>= 1` event** sets `hasPlayedFirstLogSettle = true` immediately so returning refugees never see a spurious first-log settle. `eraseAllLocalData()` resets `hasPlayedFirstLogSettle = false`.
    - When `summary.isEmpty` transitions `true -> false` via **either** the first native durable event commit (`legacySourceId == nil`) OR the first live-timer start (`startSleep()` / `startFeedTimer()`) while `!hasPlayedFirstLogSettle`:
      1. Saving/starting commits immediately at `0 ms` (zero blocking delay, zero extra haptic beyond existing `NurseryHaptics.playFeedSaved`/`playDiaperSaved`/`playSleepStarted`).
      2. If a capture sheet was open, `RootView` / `HomeView` coordinates settling to start **`+120 ms` after sheet dismissal** (matching `UndoToastHost`'s `+110 ms` arrival so the caregiver actually sees the settle instead of it playing invisibly behind a dismissing sheet). If triggered directly from a Home long-press timer start with no sheet, it starts immediately.
      3. `HomeDanasBlock` displays the `56 pt` mascot for **`1.1 s` total** (`0.45 s` transition into `.resting` via `MotionResolver.resolve(.select, ...)` + `0.65 s` calm hold, then fades cleanly out with `.opacity` in `0.25 s`) and marks `hasPlayedFirstLogSettle = true`.
      4. Under `accessibilityReduceMotion`, swaps directly to `.resting` with `.opacity` (`0.16 s`), holds `0.65 s`, fades out cleanly.
      5. From log #2 onward, the mascot never occupies `Početna`'s active logging surface (`ADR-024` Row 11 preserved 100%). At `AX5` (`dynamicTypeSize.isAccessibilitySize`), the `56 pt` mascot stays hidden as today so hero typography never clips.

### 6.3 WOW #2 — Zero-Permission Solar Twilight Rim (`SolarEphemeris.swift`)
- **Domain (`RhythmDomain/SolarEphemeris.swift`, `<= 280` lines):**
  - Pure Swift NOAA / Jean Meeus solar declination + equation of time + hour-angle solver (zero `CoreLocation`, zero permissions, zero lunar/moon phase).
  - Returns `struct SolarDaylightWindow: Equatable, Sendable`:
    - `civilDawnMinute: Double` (`-6°` solar elevation)
    - `sunriseMinute: Double` (`-0.833°` standard refraction)
    - `sunsetMinute: Double` (`-0.833°`)
    - `civilDuskMinute: Double` (`-6°`)
    - `kind: SolarDayKind` (`.normal`, `.polarDay`, `.polarNight`)
  - **Static Embedded IANA Timezone Coordinate Dictionary (`SolarTimezoneCoordinates.swift`, `<= 160` lines):**
    - Covers `~90` canonical IANA identifiers including all Balkans/Europe (`Europe/Belgrade`, `Europe/Zagreb`, `Europe/Sarajevo`, `Europe/Podgorica`, `Europe/Skopje`, `Europe/Ljubljana`, `Europe/Vienna`, `Europe/Zurich`, `Europe/Berlin`, `Europe/London`, `Europe/Stockholm`, `Europe/Oslo`, `Arctic/Longyearbyen`), Americas (`America/Chicago`, `America/New_York`, `America/Toronto`, `America/Los_Angeles`, `America/Denver`), Oceania (`Australia/Sydney`, `Australia/Melbourne`, `Pacific/Auckland`), and major Asian/MENA hubs.
    - Unrecognized or fixed-offset timezones (`GMT+2`, `UTC`) return `nil` -> UI omits the outer astronomical rim gracefully and keeps the calm default `chartNightBand`.
  - **Caching & Performance:** `SolarEphemerisCache` (keyed by `(dateKey, timeZone.identifier)`) guarantees calculation runs **at most once per calendar day / timezone change**—never inside `Canvas` frames or scroll ticks.
- **Visual Rendering (`RhythmRingRenderer.swift` + `RhythmClockCanvas.swift`):**
  - Thin **`3.5 pt`** (`4.5 pt` under `colorSchemeContrast == .increased`) outer perimeter rim just outside `bandOuter` showing:
    - Night segment (`civilDusk -> civilDawn`): `palette.chartNightSleep` (`opacity 0.35` standard / `0.60` increased contrast)
    - Civil twilight arcs (`civilDawn -> sunrise` and `sunset -> civilDusk`): `palette.chartFeedMarker` warm terracotta/amber glow (`opacity 0.45` standard / `0.70` increased contrast)
    - Daylight arc (`sunrise -> sunset`): subtle `palette.border` (`opacity 0.25` standard / `0.50` increased contrast)
  - Inner `drawNightBand` shaded wedge stays fixed at `20:00–06:30` (Builder-Check Call #7).
  - Zero moon icon, zero lunar text, zero extra labels cluttering the 00..21 dial.

### 6.4 WOW #3 — Privacy-Safe Transparent `"Ritam Sticker"` & Matte `"Ritam Razglednica"` Image Export
- **Clean SwiftPM Boundary (`Builder-Check Call #3`):**
  - Pure data types (`RitamExportFormat`, `RitamExportOptions`, `RitamExportPayload`) live in **`RhythmDomain/RitamExportModels.swift`** (`<= 120` lines, zero localized prose, zero `RhythmContent` import).
  - Localized builder (`RitamExportBuilder.swift`, `<= 180` lines) lives in **`RhythmContent/`** (mirroring `FamilyPostcardSnapshot` + `FamilyPostcardFormatter` so there is zero circular dependency) and MUST be added to the scanned file list in both **`scripts/lint-copy.py`** and **`ios/scripts/audit_copy_and_release.sh`** (while `RhythmDomain/SolarEphemeris.swift` stays out of Serbian word scans so Swift trig `sin()` never collides with the forbidden Serbian word `"sin"`).
- **Privacy & Content Rules (`RitamExportBuilder.build(day:babyProfile:timeZone:locale:options:) -> RitamExportPayload`):**
  - `RitamExportOptions`:
    - `format: RitamExportFormat` (`.sticker` | `.postcard` | `.text`)
    - `theme: ResolvedTheme` (defaults to **active app theme**, so Night v3 `#101413` during `21:00–07:00` or Night mode; user can flip to Warm Linen `#F7F4EF` with 1 tap)
    - `includeCounts: Bool` (**`false` by default for `.sticker`**, **`true` by default for `.postcard`**)
    - `includeNickname: Bool` (**`false` by default** on both; **strictly forced `false` / ignored on `.sticker`** so public Stories stay anonymous!)
  - `RitamExportPayload`:
    - `sleepArcs: [RhythmSleepArc]` & `feedPoints: [RhythmFeedPoint]` (copied strictly from `RhythmDaySummary` — zero `care_entries`, zero `events.note`)
    - `solarWindow: SolarDaylightWindow?` (computed for `day.date`, zero city/timezone text)
    - `headlineLine: String?` (computed as of **`day.date`** — not `now` — via `SerbianFormatter.formatWorldDayLabel` when birth date exists and `<= 100d`, `formatBabyAge` if `> 100d`, `nil` if no birth date set)
    - `countsLine: String?` (populated ONLY when `includeCounts == true` AND `day.hasAnyRecords`, e.g. `"4 podoja · 9 h 40 min sna"` / `"4 feeds · 9 h 40 min sleep"`, strictly sparse-safe — omits zero categories)
    - `displayHeader: String?` (populated ONLY for `.postcard` when `includeNickname == true` and nickname is non-empty; **always `nil` for `.sticker`**)
    - `watermarkText: String` (`"mali ritam"` in `sr-Latn`, `"little rhythm"` in `en`)
- **Entry Defaults & Empty-Day Handling (`Founder Builder-Check Call #2`):**
  - **From `Ritam` clock (`ritam.share` button on `RitamView`):** Opens `FamilyPostcardSheet(store:palette:initialDay:selectedDay, initialFormat: .sticker)` — defaults to **`Stiker`** for that selected calendar day (`"Dan N"` computed as of `day.date`; switching to `Tekst` summarizes that selected day's factual entries).
  - **From `Pregledi` / `Podešavanja` (`Dnevna razglednica`):** Opens `FamilyPostcardSheet(store:palette:initialDay: nil, initialFormat: .text)` — defaults to **`Tekst`** (rolling 24h, preserving 100% of existing XCUITests `"Pregled poruke za poslednja 24 sata"`), with 1 tap to `Stiker` or `Razglednica` using Today's `RhythmDaySummary` — or falling back automatically to the **most recent logged day** if Today at 3:17 a.m. has zero logs yet.
  - **Zero Logged Days Anywhere (`!activeDay.hasAnyRecords`):** Disables Copy/Share buttons on `Stiker` and `Razglednica` tabs and shows a calm bilingual sparse note (`"Zabeleži prvi unos da napraviš karticu ritma."` / `"Log your first entry to create a rhythm card."`).
- **UI, On-Demand Rendering & Viber/WhatsApp Temp-File Lifecycle (`Builder-Check Call #1`):**
  - **`RitamStickerExportView` (Transparent PNG, `1080 × 1080` px at `scale = 3.0`, `isOpaque = false`)** & **`RitamPostcardExportView` (Opaque Matte Card, `1080 × 1350` px 4:5 at `scale = 3.0`, `isOpaque = true`)** live in `Views/Ritam/RitamExportCanvasViews.swift` (`<= 240` lines), strictly **zero `.glassEffect()`**, **zero `.ultraThinMaterial`**, sharing `RhythmRingRenderer` and tucking a small static gouache hedgehog (`44 pt` logical size, `ADR-027` narrow amendment) beside `mali ritam`.
  - **1-Tap Async `@MainActor` Render + `UIActivityViewController` Bridge (`Views/Ritam/RitamExportRenderer.swift`, `<= 140` lines):**
    - Both **Copy Transparent PNG** and **Share** are standard `Button` actions executing an `@MainActor` render on tap (never eager on scroll; zero Swift 6 `Transferable` actor-hop traps).
    - If rendering exceeds `300 ms`, displays a quiet waiting state (`MascotView(state: .resting, ...)`) until ready.
    - **Copy Transparent PNG** encodes `UIImage.pngData()` and writes via `UIPasteboard.general.setData(pngData, forPasteboardType: UTType.png.identifier)` so iOS preserves full alpha transparency when pasting into Instagram Stories.
    - **Share** writes the PNG to a dedicated `DatabaseLocator.visualExportTempDirectoryURL()` (`FileProtectionType.completeUntilFirstUserAuthentication`) and presents native `UIActivityViewController` (zero `NSPhotoLibraryAddUsageDescription` needed — iOS's Share Sheet handles Save to Photos, Viber, WhatsApp, Messages, and Stories natively).
    - **Temp-File Cleanup:** `visual-exports/` is purged on sheet `onDisappear` (after share sheet finishes), on next app launch, and inside `eraseAllLocalData()` — **intentionally NOT purged on `scenePhase == .background` in `RootView`** so switching to Viber/WhatsApp/Instagram mid-share never deletes the handed-off PNG!

---

## 7. Build #1 Acceptance Criteria, Frame Budgets & Accessibility Matrix

| Dimension | Concrete Acceptance Gate | Verification Method |
|---|---|---|
| **3 a.m. Speed & Save Path** | Modal save remains `0 ms` post-commit dismiss; first-log hedgehog settle runs **`+120 ms` after sheet dismissal** (or immediately on direct Home long-press timer start) without blocking any button tap; `0` extra haptics on first log; `0` `TimelineView(.animation)` loops added; 3 a.m. fresh-install onboarding opens directly in Night v3 `#101413`. | Linux unit tests + `research` `/independent-review` + Codemagic simulator video |
| **Solar Math Accuracy** | Pure Swift NOAA solver verified within **`±10 min`** against reference equinox/solstice sunrise & sunset tables for **Belgrade, Užice (`Europe/Belgrade`), Vienna, Zurich, Chicago, and Sydney**; handles EU/US spring/fall DST transitions and polar day/night (`Arctic/Longyearbyen` / Tromsø) without `NaN` or crash; unknown timezone returns `nil`; inner `drawNightBand` remains `20:00–06:30`. | Linux `Swift Testing` `@Test` (`SolarEphemerisTests.swift`) |
| **Export Privacy & Transparency** | Automated `RitamExportBuilderTests` prove `Dnevna nega`, `events.note`, raw `birthDateIso`, city/timezone strings, and un-opted `nickname` NEVER appear in any payload; Sticker forces `includeNickname == false` and defaults `includeCounts == false`; `RitamExportBuilder.swift` registered in `scripts/lint-copy.py` & `audit_copy_and_release.sh`; PNG clipboard write uses `UTType.png.identifier`; zero `.glassEffect()` in export views; `visual-exports/` survives `.background` handoff and purges on dismiss/launch/erase. | Linux `@Test` (`RitamExportBuilderTests.swift`) + `scripts/lint-copy.py` + `audit_copy_and_release.sh` + Codemagic/iPhone check |
| **Accessibility (`AX5`, Reduce Motion, Contrast, VoiceOver)** | `OnboardingWelcomeStep`, `HomeDanasBlock`, `RitamView`, and `FamilyPostcardSheet` reflow cleanly at `AX5` (`dynamicTypeSize.isAccessibilitySize`) with `>= 44 pt` targets; `Reduce Motion` converts first-log settle to `0.16 s` `.opacity` and keeps hedgehog static; `Increased Contrast` widens solar rim (`4.5 pt`) and boosts opacity; `ritam.share` + Sticker/Postcard actions carry full bilingual VoiceOver labels; mascot stays `.accessibilityHidden(true)`. | `scripts/lint-copy.py` (`100%` bilingual parity, `54/54` WCAG pairs) + `XCUITest` + Codemagic video |
| **Zero-PII Diagnostics** | Only static `privacy: .public` tokens (`op=render_ritam_sticker`, `op=render_ritam_postcard`, `op=copy_ritam_sticker`) logged via `DiagnosticsManager`; zero numeric/text PII. | `scripts/check.sh` static sensor + `/independent-review` |
| **Deterministic Codemagic Video Gate (No MacBook)** | `#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES`-only `-UITestClockISO` + `-UITestTimeZone` launch flags (verified absent from `Release` in `audit_copy_and_release.sh`) drive a mandatory **Codemagic simulator video** capturing (1) 03:17 Belgrade Night Welcome, (2) First-Log Hedgehog Settling, (3) 24h Clock with Belgrade Solar Twilight Rim, and (4) `FamilyPostcardSheet` Sticker & Postcard preview in Night & Day — reviewed by Product Owner on iPad **before** Build #1 TestFlight upload. | `codemagic.yaml` artifact reviewed on iPad |

---

## 8. SemVer Post-`v1.0` Harmonized Roadmap Updates (`v1.1.0` & `v1.2.0`)

All post-Build-#1 WOW concepts slot cleanly into [`ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`](../../ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md) without adding new releases or bloating scope:

### Wave 1 (`v1.1.0` — Bedside Mastery, Growth Rings, Keepsakes & `Mali Ritam Pro`)
1. **`FEAT-110-GROWTH-RINGS` (Replaces `ADR-026` `v1.3.0` `FEAT-130-SOFT-RIBBON`):**
   - **Entitlement:** Last **7 days** concentric botanical growth rings `100% FreeCore` (matching free 7-day `Ritam`); **30–365 day** Growth-Ring Tapestry + framed `4:5` / `9:16` `ImageRenderer` art-print export in **`ProFeature.longRangeRhythm`**.
   - **Architecture:** Reuses Build #1 `RhythmRingRenderer` + `RhythmEngine` (excluding `away_windows`), wrapped in `.drawingGroup()` when static for `120 Hz` scrolling; optional `#available(iOS 18, *)` `.navigationTransition(.zoom(...))` with `.opacity` fallback on iOS 17 / `Reduce Motion`. Zero "Sleep Score" or target bands.
2. **`FEAT-110-CLOCK-SCRUB` (`100% FreeCore`):**
   - Horizontal day-strip / bezel scrub across logged days on `RhythmRadialClockView` with smooth arc transition (instant `.opacity` crossfade under `Reduce Motion`) and strictly **one discrete soft `NurseryHaptics` detent per day crossed** (never continuous buzz; `>= 45 ms` Night-clamped; zero `.sensoryFeedback` variable intensity per `FB21333309`).
3. **`FEAT-110-KEEPSAKES` (`100% FreeCore`, Zero SQLite DDL):**
   - Evaluates **3 human milestones** strictly on daytime foreground (`09:00–20:00` local time) from existing `babyProfile.birthDateIso` and native events (`legacySourceId == nil`): **`7 noći zajedno`** (7th Night Together), **`Prvih 40 dana`** (framed warmly as an optional secular chapter, never a cultural prescription), and **`100 podoja zajedno`** (100 Feeds Together). **`"First 5+ hour stretch"` is permanently banned.**
   - Non-interrupting dismissible folded-envelope badge in `Početna` / `Ritam` header; works retroactively; unfolds via `rotation3DEffect` (`.opacity` under `Reduce Motion`) into a matte `ImageRenderer` keepsake card (`0` `.glassEffect()`, `0` confetti). Dismissal state stored as a compact `[String]` set in `UserPreferences`.
4. **`FEAT-110-P6b` Upgrade (`ProFeature.extraCraftThemes`):**
   - Pairs the already-specced `>= 7:1` WCAG *Warm Candlelight Amber* theme (`#14100E` / `#F3E5D5`) with an optional **Day Cotton-Paper Fiber Grain** (`[[stitchable]]` static pixel-hash Metal `.colorEffect` applied *only* to the fixed background `Rectangle()`, RGB premultiplied by `color.a`, zero `TimelineView`, automatically disabled when `colorSchemeContrast == .increased` or in Night mode). Day `#F7F4EF` and Night v3 `#101413` stay free and untouched forever.
5. **`ADR-026` `FEAT-110-BABINE` Reconciled:** Marked **shipped early & unified** into Build #1 `WOW-003` (`FamilyPostcardSheet` Transparent Sticker + Matte Family Postcard) so `v1.1.0` carries zero duplicate image-card work.

### Wave 2 (`v1.2.0` — Midnight Science Moat, Mother's Care & Living Hedgehog States, `100% FreeCore`)
1. **`FEAT-120-MASCOT-STATES` Upgrade (`ADR-026` + Redesigned #8):**
   - Keeps `morningStretch` and `tuckedLeaf` (`<= 2.0 MB` total PNG budget) and folds in a redesigned **daytime-only (`07:00–21:00`) gentle hedgehog tap reaction** (subtle two-phase ear-twitch/sigh `1.0 -> 1.03 -> 1.0` + soft `NurseryHaptics` double pulse on onboarding, empty, and waiting surfaces only). **No 3 a.m. Night Lantern glow** and **no mascot on active `Početna`** once entries exist (`ADR-024` Row 11).
2. **`FEAT-120-SMENA-FLIP` (Optional `100% FreeCore`):**
   - Optional subtle `300 ms` Y-axis `.rotation3DEffect` corner flip on today's summary header into the existing `Za smenu` shift handoff view (`.opacity` under `Reduce Motion`, never hiding `Za smenu`'s explicit button).

---

## 9. Atomic Build #1 Execution Breakdown (`WOW-001` → `WOW-004`, Approach A)

Executed sequentially inside **1 autonomous subagent orchestrator session** (`Workspace: "inherit"`, `Model: "inherit"` — sequential `self` builders + fresh read-only `research` `/independent-review` after each slice; **zero parallel write subagents**):

| Slice | Lane | Authorized Blast-Radius Paths (`<= 400` net Swift LOC each) | Core Deliverables & Verification |
|---|---|---|---|
| **`WOW-001`** | `Account: B` *(Core Domain, Content Builder & Tests)* | `ios/LittleRhythmCore/Sources/RhythmDomain/{CircadianWelcomeResolver,SolarEphemeris,SolarTimezoneCoordinates,RitamExportModels,Models,ThemeResolver}.swift`, `ios/LittleRhythmCore/Sources/RhythmContent/{SerbianFormatter,RitamExportBuilder}.swift`, `ios/LittleRhythmCore/Sources/RhythmSharedBridge/DatabaseLocator.swift`, `ios/LittleRhythmCore/Tests/**`, `ios/LittleRhythmApp/State/{AppStore,AppStore+IntentSpool,AppStore+Persistence}.swift`, `scripts/lint-copy.py`, `ios/scripts/audit_copy_and_release.sh` | `CircadianWelcomeResolver`; `ThemeResolver` onboarding `lateNight` helper; `SerbianFormatter.formatWorldDayLabel`; `SolarEphemeris` + static IANA table (`±10 min` tests across Belgrade, Užice, Vienna, Zurich, Chicago, Sydney + DST + polar + unknown `nil`); pure `RitamExportModels` (`RhythmDomain`) + localized `RitamExportBuilder` (`RhythmContent`, registered in `lint-copy.py` & `audit_copy_and_release.sh`); `UserPreferences.hasPlayedFirstLogSettle` (`decodeIfPresent`, set `true` on `>= 1` imported/restored event, reset on `eraseAllLocalData()`); `DatabaseLocator.visualExportTempDirectoryURL()` + purge on launch/erase; `#if DEBUG \|\| LR_ALLOW_SYNTHETIC_FIXTURES` `-UITestClockISO` / `-UITestTimeZone` launch flags + `ZERO_LEAKS` audit tokens; `+22` Linux `@Test` cases. |
| **`WOW-002`** | `Account: A` *(Circadian Welcome, First-Log Settle & Shared Ring + Solar Rim)* | `ios/LittleRhythmApp/Views/{RootView.swift,OnboardingView.swift,Onboarding/OnboardingStepViews.swift,HomeView.swift,Home/HomeDanasBlock.swift,RhythmRadialClockView.swift,Ritam/RhythmClockCanvas.swift,Ritam/RhythmRingRenderer.swift,RitamView.swift}`, `ios/LittleRhythmApp/Design/{L10n*.swift}`, `ios/LittleRhythmApp/Resources/Localizable.xcstrings` | Zero-flash 3 a.m. Night v3 onboarding resolution in `RootView`; gender-neutral `ti`-form circadian welcome + late-night `.sleeping` mascot on `OnboardingWelcomeStep`; `"Dan N na ovom svetu"` header + one-time `1.1 s` non-blocking first-log hedgehog settle (triggered `+120 ms` after capture-sheet dismiss or direct Home long-press timer start, `.resting`, zero extra haptic, `Reduce Motion` `.opacity`, empty-state mascot preserved after Undo) in `HomeDanasBlock`/`RootView`; shared `RhythmRingRenderer` + cached daily `SolarEphemeris` outer `3.5 pt` (`4.5 pt` Increased Contrast) twilight rim keeping inner `drawNightBand` fixed at `20:00–06:30`; `ritam.share` button on `RitamView` opening `FamilyPostcardSheet` on `Stiker`; `100%` bilingual parity. |
| **`WOW-003`** | `Account: A` *(Ritam Sticker & Matte Family Postcard Export)* | `ios/LittleRhythmApp/Views/{FamilyPostcardSheet.swift,Ritam/RitamExportCanvasViews.swift,Ritam/RitamExportRenderer.swift,UtilitySheets.swift}`, `ios/LittleRhythmApp/Design/L10n*.swift`, `ios/LittleRhythmApp/Diagnostics/DiagnosticsManager.swift`, `ios/LittleRhythmApp/Resources/Localizable.xcstrings` | Pure SwiftUI + `Canvas` `RitamStickerExportView` (`isOpaque = false`, `0` `.glassEffect()`, ring + solar rim + optional day line as of `day.date` + static hedgehog + `mali ritam` wordmark, counts OFF by default, nickname strictly excluded) & `RitamPostcardExportView` (`isOpaque = true`, counts ON / nickname OFF by default) sharing `RhythmRingRenderer`; smart entry defaults (`Stiker` from `Ritam`, `Tekst` from `Pregledi`/`Podešavanja`, fallback to latest logged day at 3 a.m., calm disabled state when 0 logs exist); Night-safe default preview with 1-tap Night/Paper switch; 1-tap `@MainActor` async `ImageRenderer` (`scale = 3.0`, `.nonLinear`, `> 300 ms` waiting mascot, `UTType.png.identifier` clipboard alpha + `visual-exports/` `UIActivityViewController` bridge, zero Photos permission, zero `instagram-stories://`); static zero-PII diagnostic tokens; `100%` bilingual parity. |
| **`WOW-004`** | `Account: C` *(CLI Harness, XCUITests, Codemagic Video Tour & Docs Sync)* | `ios/LittleRhythmCore/Tools/CoreTestRunner/main.swift`, `ios/LittleRhythmUITests/**`, `codemagic.yaml`, `ios/CHANGELOG.md`, `docs/{HANDOFF,PROJECT_STATE,TASK_BOARD}.md`, `ios/GLAVNI_KOMPAS.md` | Add CLI harness checks for `SolarEphemeris`, `CircadianWelcomeResolver`, `formatWorldDayLabel`, and `RitamExportBuilder` privacy invariants; add XCUITest coverage for `ritam.share`, Sticker/Postcard toggles, empty-day state, and existing selector preservation; update `MotionTourUITests` using `-UITestClockISO` + `-UITestTimeZone Europe/Belgrade` so Codemagic video records (1) 03:17 Welcome, (2) First-Log Settle, (3) Belgrade Solar Twilight Rim, and (4) Night/Day Sticker & Postcard preview; run `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main` + final `40/40` `research` RC review -> open & merge PR -> run Codemagic simulator video review on iPad -> cut **TestFlight Build #1 (~8 Dec)**. |

---

## 10. Builder-Check Resolution Log (`2026-11-27`)

Fresh read-only `research` subagent builder check surfaced **7 concrete findings**, all resolved before sign-off:

### Product Owner Calls (`Theirs` — Locked by Luka)
1. **3 a.m. Fresh-Install Onboarding Night Entry:** Open straight into Night v3 `#101413` automatically during `23:00–05:00` **only while `!hasCompletedOnboarding`** (when `themePreference == .system`), keeping post-onboarding `autoNightHoursEnabled = false` untouched so zero existing tests break and Light Mode iPhones never flash white at 3:17 a.m.
2. **Smart `FamilyPostcardSheet` Entry Defaults & Empty-Day Behavior:** Opening Share from `Ritam` defaults to `Stiker` for that selected day (`"Dan N"` computed as of `day.date`); opening `Dnevna razglednica` from `Pregledi`/`Podešavanja` defaults to `Tekst` (rolling 24h, preserving existing XCUITests) with 1 tap to `Stiker`/`Razglednica` (falling back to the latest logged day if Today at 3 a.m. is empty; disabling Copy/Share with a quiet note if zero logs exist anywhere).

### Explicit Engineering / Spec Calls (`Minor` — Locked for Zero Guesswork)
3. **1-Tap Async `ImageRenderer` + `UIActivityViewController` + Dedicated `visual-exports/` Temp Subdirectory:** Avoids Swift 6 `Transferable` actor-hop traps, enables the `> 300 ms` waiting hedgehog, needs zero Photos permission, and prevents `RootView`'s `.background` temp-file purge from deleting a PNG mid-handoff to Viber/WhatsApp/Instagram (purged on sheet dismiss / app launch / `eraseAllLocalData()`).
4. **SwiftPM Module Separation & `lint-copy.py` Registration:** Pure models & `SolarEphemeris` in `RhythmDomain`; localized `RitamExportBuilder` in `RhythmContent` (preventing circular dependency and preventing Swift `sin()` from colliding with forbidden Serbian `"sin"`), explicitly registered in `scripts/lint-copy.py` and `ios/scripts/audit_copy_and_release.sh`.
5. **Deterministic Codemagic Video Flags:** `#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES`-guarded `-UITestClockISO` + `-UITestTimeZone` launch flags in `AppStore+IntentSpool.swift`, guarded in `audit_copy_and_release.sh`'s `Release` `ZERO_LEAKS` audit.
6. **First-Log Settle Timing & Lifecycle:** Fires `+120 ms` after capture-sheet dismissal (or immediately on direct Home long-press timer start), triggers on either first save or first timer start, preserves empty-state mascot whenever `summary.isEmpty == true` (including post-Undo), marks `true` on `>= 1` imported/restored event, and resets on `eraseAllLocalData()`.
7. **Inner `drawNightBand` Fixed at `20:00–06:30`:** Matches `RhythmEngine` day/night sleep arc colors year-round (avoiding December Belgrade 16:00–20:00 green day-sleep arcs sitting inside a dark night wedge); real local sunrise/sunset/twilight paints exclusively on the outer `3.5 pt` Solar Twilight Rim.

