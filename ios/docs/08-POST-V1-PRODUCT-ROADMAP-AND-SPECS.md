# 08 — Post-v1.0 Maternal UX Feature Rationing, 4-Wave Roadmap & Engineering Specifications

**Status:** Approved Product & Software Architecture Specification (`ADR-023`, Harmonized with `ADR-022`, Extended by `ADR-026` & `ADR-027` — Nov 2026)  
**Target Platform:** Native iOS 17.0+ (`@available(iOS 18.0, *)` / `iOS 26` progressive extensions; Swift 6 strict concurrency)  
**Scope:** **`v1.1.0` through `v2.0.0+`** — see [`../../docs/design/2026-11-26-next-gen-craft-and-lifecycle-roadmap.md`](../../docs/design/2026-11-26-next-gen-craft-and-lifecycle-roadmap.md) (`ADR-026`) and [`../../docs/design/2026-11-27-wow-effect-and-versioning-spec.md`](../../docs/design/2026-11-27-wow-effect-and-versioning-spec.md) (`ADR-027`) for the zero-DDL Pre-Build-#1 waves (`CRAFT-006`..`009` merged `#58` + `WOW-001`..`004` queued before Build #1, staying on `SQLite v3` / `Backup v2`) and the harmonized `v1.1`–`v1.4` extensions (`INTENTS-NFC`, `FOCUS`, `AWAY`, `SHIFT-BEACON`, `TARE`, `GROWTH-RINGS` superseding `SOFT-RIBBON`, `CLOCK-SCRUB`, `KEEPSAKES`, `MASCOT-STATES`, `SMENA-FLIP`, `LIQUID-GLASS-TIMER`, `GRADUATION`, `WATCH-GESTURES`, and `ARCHIVE-BABY2` + Class A `KeepsakeMedia/`; `BABINE` shipped early in Build #1 `WOW-003`).  
**Evidence Basis:** Synthesized and rationed from the 146-source Global Maternal UX Deep Research audit + November 2026 Maternal Psychology, Paywall-Rupture & Ambient iOS 17–26 Deep Research audit + archived WOW Effect Craft Research ([`../../docs/research/2026-11-27-mali-ritam-wow-effect-research.md`](../../docs/research/2026-11-27-mali-ritam-wow-effect-research.md)) cross-checked against our live `LittleRhythmCore` / `LittleRhythmApp` codebase and `ADR-001`..`ADR-027` invariants.

---

## 1. Rationing Principles & Alignment With `v1.0.0` Schema Lock, `ADR-022`, `ADR-026` & `ADR-027`

1. **`v1.0.0` Zero-DDL Schema Lock (`SQLite v3`, `Backup v2`):** Zero schema migrations touch `v1.0.0`. Pre-Build-#1 `v1.0.0` scope concludes with `ADR-024` (`#31–#47`), `ADR-025` (`CRAFT-001`..`005`, `#49–#56`), `ADR-026` Chapter 1 (`CRAFT-006`..`009`, `#58`), and `ADR-027` (`WOW-001`..`004` + mandatory Codemagic simulator video review on iPad), followed by the `4–6 Week` free TestFlight + Serbia launch window.
2. **Codebase Truth Over Generic Recommendations:**
   - **Already Shipped on `main` (`v1.0.0`):** Universal 8-second 1-tap Undo (`UndoBannerState`), 6 authenticated Siri & Action Button `AppIntents` (`LittleRhythmShortcuts.swift`), compiler-isolated `RhythmSharedBridge` (`WidgetProjectionStore`), 5-item Blumberg sleep decoder (`ScienceCatalog`), monotonic active timers (`ADR-021`, SQLite `v3`), and WAL-safe pre-migration snapshots (`ADR-020`). Specifications below extend—never duplicate—these primitives.
   - **Hardware & OS Security Physics (`ADR-004`, `ADR-017`, `ADR-022`):** Primary SQLite stays in private Application Support (`0o700`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Locked nightstand taps (`LiveActivityIntent`, Siri, Action Button, `iOS 18+` Control Center) write only structural non-PII operations to `ADR-022`'s Class C (`completeUntilFirstUserAuthentication`) `PendingIntentOps.jsonl` spool when `isProtectedDataAvailable == false`, replaying atomically on unlock.
   - **App Review `1.4.1` / `5.1.3(ii)` Armor (`ADR-022`):** All post-`v1.0` modules inherit `Age Rating 9+`, Category `Lifestyle` / `Reference`, `Regulated Medical Device = No`, non-clinical `"Dnevna nega"` / `"Daily care notes"` copy (never `"lek"`, `"terapija"`, `"doza"`, or `"dijagnoza"`), and **physical exclusion of all private maternal/care/comfort/question vaults from `v1.1.0` Routine-Only CloudKit `CKShare`**.
3. **Strict Anti-Bloat Cap:** Every minor release caps new scope to **4–6 cohesive engineering cards**, keeps all new/refactored Swift files `<= 300` lines soft / `<= 400` lines hard, and preserves 100% bilingual `sr-Latn` (Ekavica) + `en` parity and 36+ pair WCAG 2.1 contrast verification (`scripts/lint-copy.py`).

---

## 2. Complete 1–20 Worth-Building Ranking & Surgical Rationing Matrix

Every proposal from the Global Maternal UX audit (`P1–P10` Pragmatic Wins and `B1–B10` Breakthrough Concepts) is scored on a **100-point engineering & product rubric**:
- **3 a.m. & Real Maternal Relief (`30`)** · **Strategic Moat & Retention (`25`)** · **Architectural & UX Fit (`20`)** · **Guideline `1.4.1` Non-Medical Safety (`15`)** · **Solo-Founder Engineering ROI (`10`)**

| Rank | Audit ID & Proposal | Score | Rationing Verdict | Target Release | Entitlement (`Free` vs `Pro`) | Surgical Engineering & Product Decision |
|---:|---|---:|---|---|---|---|
| **#1** | **`B1`** · iPhone StandBy Nightstand Companion | **96** | **MUST BUILD** | `v1.1.0` | `FreeCore` | Extends `LatestLedgerWidget` via `RhythmSharedBridge` (`iOS 17.0+`). iOS automatically applies hardware OLED Red Night Mode on a horizontal charger. Adds only sanitized `lastBreastSide` & monotonic active timer anchor to `WidgetProjection.json` (`< 4 KB`, zero PII). |
| **#2** | **`P1`** · 1-Tap & Context-Menu *"Repeat Last Entry"* *(8s Undo already in `v1.0`)* | **94** | **MUST BUILD** | `v1.1.0` | `FreeCore` | Eliminates re-entering identical `120 ml · Formula` feeds 8x/night. **AX5 Rule:** Surface both as an explicit `>= 52 pt` top row in capture sheets AND Home context-menu + VoiceOver custom action (never hidden *only* behind long-press). Zero schema bump. |
| **#3** | **`B2`** · 15-Second 3 a.m. Panic Decoder *(Top 24 Peer-Reviewed Midnight Searches)* | **93** | **MUST BUILD** | `v1.2.0` | `FreeCore` *(Safety)* | Replaces 2 a.m. doom-googling and depression-linked chatbots (`JMIR 2025`) with 24 offline, cited `ScienceCatalog` cards (`1. Normal Biology`, `2. Calm Check`, `3. AAP/Halo Beba Red Flags`). Zero SQLite DDL. Batched in `v1.2.0` for Pediatrician + *Patronažna* sign-off. |
| **#4** | **`P6`** · *"Forgotten Timer"* Gentle Trim (`P6a`) + WCAG Warm Amber Ink Theme (`P6b`) | **91** | **BUILD (TRIM `P6b`)** | `v1.1.0` | `P6a` `FreeCore` · `P6b` `ProFeature.extraCraftThemes` | **`P6a`:** Calm in-app 1-tap trim prompt when nursing (`>45m`) or sleep (`>14h`) runs long (**zero push alarms** that risk waking mom/baby). **`P6b` Trim:** Replace WCAG-failing pure dark red with a `>= 7:1` contrast-verified *Warm Candlelight Amber* palette (`#121817` Night stays free forever). |
| **#5** | **`P3`** · *"Ask Pediatrician / Patronažna"* 3 a.m. Brain-Dump Pad | **90** | **MUST BUILD** | `v1.1.0` | Pad `FreeCore` · Auto-Section in `ProFeature.checkupPDF` | Captures 3 a.m. questions + optional pinned `event_id` before rushed 10-min clinic/home visits. Renders automatically inside the `v1.1.0` 1-Page Checkup PDF (including the 1 free sample PDF). Stored in `checkup_questions` (`v3 -> v4`), physically excluded from `CKShare`. |
| **#6** | **`B3`** · *"Gentle Science Cards for Family"* *(Bilingual Myth-Bridging Postcards)* | **89** | **MUST BUILD** | `v1.2.0` | `FreeCore` *(Organic Loop)* | Primary `€0` WhatsApp/Viber organic loop across Serbia, Balkans, Diaspora & globally. Respectful WHO/AAP/Halo Beba cards (*water/tea `<6m`, promaja/overbundling, široki povoj, crib blankets, "spoiling"*) let science take the blame instead of Mom fighting *Baka*. Local `ImageRenderer` + text fallback. |
| **#7** | **`B6`** · 1-Tap *"Rough Night / Quiet Mode"* (`B6a`) *(**CUT** `B6b` 25-Open Popup)* | **88** | **SPLIT (`B6a` ONLY)** | `v1.1.0` | `FreeCore` | **`B6a` Build:** Parent-tapped 24–48h chart/count pause (`quietModeUntilUtc` in `UserPreferences`) while keeping 2-tap capture active. **`B6b` Permanent Cut:** Never count app opens to trigger OCD "skip a log" popups—patronizing and unsafe for medically monitored jaundiced infants. |
| **#8** | **`P2`** · Custom Logical *"Day-Start"* Hour (`06:00`/`07:00`) & Partial-Day Avg Exclusion | **86** | **MUST BUILD** | `v1.1.0` | `FreeCore` + `ProFeature.longRangeRhythm` | Stops daily stacked bars from slicing overnight sleep at `00:00` and excludes incomplete `today` from `30/90/365d` summaries. Enforces `23h`/`25h` EU/US DST determinism tests in `RhythmEngine`. |
| **#9** | **`B5`** · PURPLE Crying / Witching Hour Grounding Companion | **85** | **MUST BUILD** | `v1.1.0` | `FreeCore` *(Safety)* | Weeks 2–12 co-regulation screen: 1 validating sentence, optional 10-min AAP/NICU bare-crib caregiver reset timer, and eyes-closed `CoreHaptics` breathing pulses (honoring `accessibilityReduceMotion`). 100% offline, zero database writes required. |
| **#10** | **`P9`** · Calm Category Visibility Toggles *(Hide Diapers/Feeds as Baby Grows)* | **83** | **BUILD (CUT POPUP)** | `v1.1.0` | `FreeCore` | Extends `showTummyTimeOnHome` in `UserPreferences` so Month 4–9 moms can tuck away `Pelena` or `Hranjenje` while preserving history. **Trim:** Omit the 7-day inactivity popup nudge to uphold Sparse-First Silence. |
| **#11** | **`P8`** · Caregiver *"House Manual"* & Breastmilk Safety Quick Card | **82** | **MERGE INTO `Za smenu`** | `v1.1.0` | Milk Card `FreeCore` · Role Templates `ProFeature.multiBabyAndHandoffLayouts` | Embeds a static WHO/CDC/Halo Beba **Expressed Milk Safety Box** (`4h room · 4d fridge · 24h thawed · no microwave`) + 1 household note free inside `Za smenu`, while custom `Tata`/`Baka`/`Dadilja` templates ship in `Mali Ritam Pro`. |
| **#12** | **`B8`** · Temporary Extra Comfort & Observation Mode *(48–72h, Months 6–18+)* | **80** | **BUILD ARMORED** | `v1.3.0` | `FreeCore` *(Safety)* | Re-engages graduated Month 6–24 families during fevers/viral nights. UI titled `"Pojačano praćenje i udobnost"` (`ADR-022` lexical armor): factual temp (`°C`/`°F` + axillary/rectal/ear site), wet diapers/fluids, and `Dnevna nega` personal note timestamps. **Zero dosing math, zero schedules, zero alarms; excluded from `CKShare`.** |
| **#13** | **`B4`** · *"Mother's Quiet Corner"* (`Mamin mirni kutak` — *Wochenbett* & Partner Signal) | **79** | **BUILD IN VAULT** | `v1.2.0` | `FreeCore` | Answers *"6 apps tracking baby, 0 caring for me."* Zero-streak comfort chips, C-section/recovery `Nauka` cards, and 1-tap *"Send a Quiet Signal"* text to partner. **Hard Rule:** Isolated inside the local Privacy Vault alongside `Dnevna nega` (excluded from all baby exports, widgets, and `CKShare`). |
| **#14** | **`B7`** · Calm First Foods & Top-9 Allergen Ladder *(with Hard Reaction Lock)* | **77** | **BUILD LEAN LEDGER** | `v1.3.0` | Core Ledger `FreeCore` · Allergist PDF `ProFeature.allergistPDF` | Captures Solid Starts (`$135/yr`) churners at Months 5–12. Serene Big-9 Allergen + unlimited custom food exposure log with **Hard Reaction Exclusion Lock** (never build a 400-food cutting-video library). Core log free forever; 1-Page Allergist Summary PDF in `Pro`. |
| **#15** | **`P7a`** · 1-Tap Quick-Memo Chips (`Brze beleške`) *(Split from `P7b` Tooth Map)* | **76** | **BUILD `P7a` ONLY** | `v1.2.0` | `FreeCore` | Tapping `[Bljuckanje]`, `[Gasovi]`, `[Nemirno]` appends directly to existing `events.note` (`<= 160` chars) without 3 a.m. typing. Stored in `UserPreferences` (`<= 8` custom chips); zero SQLite migration. |
| **#16** | **`P5`** · `iOS 18+` Control Center Controls & Action Button *(Via Class C Spool)* | **74** | **BUILD SCOPED** | `v1.1.0` | `FreeCore` | Extends `v1.0`'s 6 `AppIntents` with `@available(iOS 18.0, *)` `ControlWidget` buttons in `LittleRhythmWidgets` (keeping `iOS 17.0+` floor), routing locked-phone invocations cleanly through `ADR-022`'s Class C `PendingIntentOps.jsonl` spool. |
| **#17** | **`P4`** · Chained Triple-Feeding Episode & Minimalist FIFO Milk Stash Ledger | **71** | **BUILD OPT-IN** | `v1.1` / `v1.3` | Chained Log + Basic FIFO `FreeCore` · Trends `Pro` (`ADR-022`) | Hidden unless enabled in `FeedingMode` so non-pumping parents see zero clutter. Reconciles `ADR-022` Pillar 2 (`v1.1.0` Pumping/Stash countdown + Newborn Weight in `Pro`) with `v1.3.0` free Chained Triple-Feed `episode_id` grouping (`Breast + Top-Up + Pump` = 1 episode) + single FIFO freezer cue (replacing standalone `B9`). |
| **#18** | **`P10`** · Twin Split-Bar (`v1.1`), Watch UUID Idempotency (`v1.3`), & `PiyoSup` Sync (`v2.0`) | **69** | **SPLIT BY HORIZON** | `v1.1` / `v1.3` / `v2.0` | `Pro` (`v1.1`/`v1.3`) · `SyncPass` (`v2.0`) | Architectural safeguards bound to roadmap pillars: (`P10a`) Side-by-side twin bar + *"Move to other twin"* in `v1.1.0`; (`P10b`) UUID-idempotent `WatchConnectivity` queue when optional `watchOS` ships in `v1.3.0+`; (`P10c`) Zero-email scoped caregiver codes stripping Mom/Care vaults in hard-gated `v2.0.0`. |
| **#19** | **`B10` + `P7b`** · Digital *Boshi Techo* Printable Year-One Keepsake Book PDF + Memory Weaving (`ADR-026`) | **61** | **DEFER TO `v1.4.0`** | `v1.4.0` | `ProFeature.yearOneKeepsakePDF` *(Archive & Baby #2 `FreeCore`)* | High Month-12 heirloom value for `Mali Ritam Pro`. **Storage Invariant (`ADR-026`):** Never store raw photo bytes inside primary SQLite or `.mrbak` (`< 25 MB`); `JournalingSuggestionsPicker` stores `<= 250 KB` HEIC thumbnails inside an isolated Class A `0o700` `KeepsakeMedia/` folder backed up via `BackupCrypto`-encrypted `.mrkpk` companion archives (`PhotosPicker` transient rendering also supported). |
| **#20** | **`B9`** · Standalone Return-to-Work & Commute Pumping Kit | **52** | **PERMANENT CUT** *(1 FIFO cue folded into `P4`)* | — | *Cut* | Low fit in 12–24m European/Serbian maternity leave markets, duplicates iOS Reminders, and *"Work Output vs. Daycare Intake"* charts risk triggering supply-math anxiety. |

---

## 3. Permanent `NEVER BUILD` Anti-Feature & Anti-Gimmick Registry (`ADR-023` + `ADR-027`)

Any future PR, spec, or agent proposal introducing any of the following **15 permanently banned traps** must be rejected automatically during `/independent-review`:

1. **Predictive Nap / Wake-Window Countdown Alarms (*SweetSpot* clones)** — Primary driver of tracker-induced postpartum anxiety/OCD and maternal intuition erosion.
2. **Generative "AI Doctor / Parenting" Chatbots** — Correlated with elevated postpartum depression (`JMIR 2025`), prone to clinical hallucination, and incompatible with offline `Data Not Collected`.
3. **Social Feeds, Public Diaries, or "Mom Matching" Communities** — Unmoderated medical misinformation and child digital-footprint exposure.
4. **"Stormy Leap" Horoscope Countdowns (*Wonder Weeks* clones)** — Unreplicated pseudoscience generating anticipatory dread.
5. **"100 Foods Before 1" Checklists, Streaks & Completion Rings** — Diet-culture guilt and perfectionist compulsion.
6. **Core-Log Hostage Paywalls or Per-Parent Subscriptions** — Core logging, dark mode, safety science, Siri shortcuts, and raw CSV/JSON/`.mrbak` exports remain free forever.
7. **Medication Dosing Calculators, `mg/ml` Presets, or Missed-Dose Alarms** — Crosses into regulated medical-device liability (`Guideline 1.4.1`).
8. **Rigid Mandatory Clinical Forms or Mandatory Cloud Accounts** — Sparse, partial, 100% offline entries are always first-class.
9. **Algorithmic App-Open Compulsion Popups (`B6b` *"25+ Opens Deliberate Skip Prompt"*) & 7-Day Inactivity Nags (`P9` popup)** — Behavioral surveillance violates Quiet Bedside Notebook trust and risks harming families under pediatric monitoring for newborn jaundice or weight gain.
10. **Liquid Glass Quick-Log Morph (`ADR-027`)** — Collapses 2-tap capture into a 3-tap flow, replaces the `ADR-025` 3-pad Bedside Instrument Deck, and breaks `ADR-026`'s matte-home rule.
11. **Tactile *"Ušuškavanje"* Hold-to-Sleep Gesture (`ADR-027`)** — Collides directly with `CRAFT-007`'s Hold-for-Timer `.contextMenu` on the Sleep pad and risks misread groggy 3 a.m. taps.
12. **Direct `instagram-stories://` Deep Link / Meta App ID (`ADR-027`)** — Introduces Meta platform registration coupling and `LSApplicationQueriesSchemes` surface area; native `Copy Transparent PNG` (`UTType.png.identifier`) + `UIActivityViewController` achieves the full Strava sticker workflow with zero Meta dependency.
13. **Lunar / Moon Phase Display on the 24h Clock (`ADR-027`)** — Balkan full-moon sleep folklore edges too close to our permanent ban on "stormy leap" pseudoscience.
14. **`"First 5+ Hour Stretch"` Sleep-Performance Milestone (`ADR-027`)** — Creates achievement guilt for parents of frequent-waking infants (`ADR-006`).
15. **Duplicate First-Log Haptic (`ADR-027`)** — First commit already plays `NurseryHaptics.playFeedSaved`/`playDiaperSaved`/`playSleepStarted`; firing a second `.sensoryFeedback` causes an unwanted double-buzz.

---

## 4. Four-Wave SemVer Roadmap & `EntitlementProviding` Contract

```mermaid
flowchart LR
    V10["v1.0.0 (Build #1 ~8 Dec)\nSQLite v3 · Backup v2\nCRAFT-001..009 + WOW-001..004\n4-6 wk Free RS/Balkans Launch"] --> V11["v1.1.0 (Bedside Mastery & Pro)\nSQLite v4 · Backup v3\nStandBy B1 · Repeat P1 · Trim P6a\nGrowth Rings (7d Free / 30d+ Pro) · Scrub · Keepsakes\nStoreKit 2 Pro + Routine CKShare + Twins P10a"]
    V11 --> V12["v1.2.0 (Science Moat & Mom Care)\nSQLite v5 · Backup v3\nTop-24 Panic Decoder B2 · Family Cards B3\nMamin Mirni Kutak B4 · Quick-Memos P7a\nMascot States + Daytime Tap · Optional Smena Flip"]
    V12 --> V13["v1.3.0 (Months 5-18 & Watch)\nSQLite v6 · Backup v4\nComfort/Temp Mode B8 · Big-9 Allergens B7\nChained Triple-Feed P4 · Optional watchOS P10b"]
    V13 --> V14_20["v1.4.0 Boshi Techo PDF (B10)\n-> v2.0.0 Stage D Scoped Sync (P10c)\n(Hard-Gated: >=12k-15k MAU + d.o.o.)"]
```

### `EntitlementProviding` (`ProFeature`) Evolution (`RhythmDomain/Entitlements.swift`)

Per Product Owner lock (`ADR-022`, `ADR-023` & `ADR-027`), **all 3 a.m. safety tools, Panic Decoder (`B2`), Family Science Cards (`B3`), Mother's Quiet Corner (`B4`), Grounding/Quiet modes (`B5`, `B6a`), 7-day Growth Rings & Clock Scrubbing, Daytime Keepsakes (*7 noći / Prvih 40 dana / 100 podoja*), Extra Comfort/Temp core logs (`B8`), and Big-9 Allergen core logs (`B7`) remain `FreeCore` forever**. `Mali Ritam Pro` (`isFamilyShareable = true`, one-time native StoreKit 2 unlock at `$9.99 USD` RS / `€12.99` HR·ME / `€24.99` EU·DACH / `£21.99` UK / `CHF 24–25` CH / `$24.99` US) unlocks strictly high-craft household, export, and hardware extensions:

| `ProFeature` Enum Case | Introduced | Exact Gated Capability (`FreeCore` Baseline Never Locked) |
|---|---|---|
| `routineCloudKitSync` | `v1.1.0` | Opt-in iPhone-to-iPhone `CKShare` for routine Feed/Sleep/Diaper timestamps (`Dnevna nega`, `Mamin mirni kutak`, `P3`/`B7`/`B8` notes physically excluded). |
| `pumpingAndWeightPro` | `v1.1.0` | Pumping supply trend view, Freezer Stash countdown overview & non-percentile Newborn Weight Log (`ADR-022`; basic bottle/breast & `v1.3` chained `episode_id` remain free). |
| `longRangeRhythm` | `v1.1.0` | `30 / 90 / 365`-day Rhythm archive + **30–365d Botanical Growth-Ring Tapestry & framed `4:5`/`9:16` `ImageRenderer` art-print export** (`ADR-027`, superseding `v1.3` Soft Ribbon; 7-day Rhythm, 7-day Growth Rings, & custom day-start remain free). |
| `checkupPDF` | `v1.1.0` | Printable bilingual 1-Page Pediatrician Visit PDF incorporating open `P3` questions (**1 free sample PDF included**; `P3` question pad & 24h/3d text/CSV remain free). |
| `multiBabyAndHandoffLayouts` | `v1.1.0` | Multi-Baby switcher + `P10a` Side-by-Side Twin Bar + custom `Tata`/`Baka`/`Dadilja` handoff templates (`P8` Milk Safety Box + 1 household note remain free; created babies never locked on refund). |
| `extraCraftThemes` | `v1.1.0` | `P6b` WCAG-verified *Warm Candlelight Amber* bedside palette + **optional Day static cotton-paper `[[stitchable]]` Metal `.colorEffect` grain** (`ADR-027`, disabled under `Increased Contrast`) + alternate paper/ink themes & app icons (`#F7F4EF` Day & `#101413` Night v3 remain free). |
| `allergistPDF` | `v1.3.0` | Printable 1-Page Pediatrician / Allergist Exposure & Reaction Summary PDF (`B7` Big-9 Allergen & custom food core ledger + Reaction Lock remain free). |
| `appleWatchCompanion` | `v1.3.0` | Native `watchOS` wrist companion with `P10b` UUID-idempotent offline queue (deferred out of `v1.1.0` per `ADR-022`). |
| `yearOneKeepsakePDF` | `v1.4.0` | On-device printable *Boshi Techo* Year-One Keepsake Book PDF (`B10`). |
| `hostedCrossPlatformSync` | `v2.0.0` | Hard-gated `Stage D` iOS + Android PWA E2EE sync + `P10c` `PiyoSup` zero-email sitter codes (`>= 12k–15k MAU` + priced smoke test + Serbian `d.o.o.`). |

---

## 5. Deterministic 8-Block Engineering Specification Cards

Every feature wave must satisfy its canonical specification card below before opening an implementation PR.

### Wave 1 (`v1.1.0`): 3 a.m. Bedside Mastery & `Mali Ritam Pro`

#### `FEAT-110-B1` — iPhone StandBy Nightstand Companion (`Rank #1 · FreeCore`)
- **Targets & Budget (`ADR-018`):** `RhythmSharedBridge` (`WidgetProjection.swift` `<= 120` lines) + `LittleRhythmWidgets` (`StandByNightstandWidgetView.swift` `<= 220` lines; zero `SQLite3` linkage).
- **Schema & Bridge Contract:** Extend `WidgetProjection` JSON (`completeUntilFirstUserAuthentication`, `isExcludedFromBackup = true`, `< 4 KB`) with optional `lastBreastSide: BreastSide?`, `activeSleepStartedAtUtc: Date?`, and `activeFeedStartedAtUtc: Date?` (using `decodeIfPresent` so `v1.0` projections decode cleanly). Zero baby name, zero notes, zero `Dnevna nega`.
- **UX, AX5 & Contrast:** Two-column `.systemSmall` / StandBy layout using `.containerBackground(for: .widget)` and `@Environment(\.widgetRenderingMode)` (`.vibrant` monochromatic hierarchy for hardware OLED Red Night Mode). Uses native `Text(timerInterval:)` (zero 1s wakes) and `.monospacedDigit()`.
- **Verification:** `WidgetProjectionTests` backward-decode test + simulator StandBy `.vibrant` & `.fullColor` visual QA snapshots.

#### `FEAT-110-P1` — 1-Tap & Context-Menu "Repeat Last Entry" (`Rank #2 · FreeCore`)
- **Targets & Budget:** `RhythmDomain` (`RepeatEntryResolver.swift` `<= 140` lines) + `LittleRhythmApp/Views` (`RepeatLastActionRow.swift` `<= 160` lines).
- **Schema Contract:** Zero SQLite DDL changes; resolves latest non-deleted `feed` or `diaper` for active `babyId` in `HomeSnapshot`.
- **UX, AX5 & Copy:** Displays explicit `>= 52 pt` button (`Ponovi poslednje · 120 ml` / `Repeat last · 120 ml`) at top of `FeedCaptureSheet` / `DiaperCaptureSheet` when prior details exist, plus optional `.contextMenu` and `.accessibilityAction` on `Početna` action rows. Commits with current `clock.now`, triggers existing 8s `UndoBannerState` + soft haptic pulse, and respects the 2.5s double-tap guard.
- **Verification:** Unit tests for empty state, breast-side swap vs. bottle volume repeat, multi-baby isolation (`babyId`), and `AX5` Dynamic Type audit.

#### `FEAT-110-P6` — Forgotten Timer Gentle Trim (`P6a · FreeCore`) & Warm Candlelight Amber + Static Cotton-Paper Shader (`P6b · Pro`)
- **Targets & Budget:** `RhythmDomain` (`TimerTrimAdvisor.swift` `<= 120` lines) + `LittleRhythmApp/Views/TrimTimerSheet.swift` (`<= 220` lines) + `LittleRhythmApp/Design/NurseryTheme+CraftPalettes.swift` (`<= 180` lines) + `LittleRhythmApp/Design/PaperGrain.metal` (`<= 40` lines).
- **UX, Copy & WCAG Contract:**
  - **`P6a`:** Purely in-app banner when active feed `> 45 min` or active sleep `> 14 h` (**zero background push notifications/alarms**). Offers 1-tap `Skrati na 15 / 20 / 30 min` or custom end-time picker before committing to SQLite.
  - **`P6b` (`ADR-027` harmonized):** Warm Candlelight Amber Night theme (`background #14100E`, `surface #1C1613`, `primaryText #F3E5D5`, `secondaryText #C8B29B`, `accent #F0B87A`, decorative `1 pt` hairline `border #3A2E28`, interactive/chart `activeBorder #7D6759` at `3.45:1` on `#1C1613`) — **every text pair verified `>= 7.0:1` and interactive/chart non-text token `>= 3.2:1` inside `scripts/lint-copy.py`** — paired with an optional Day static `[[stitchable]]` Metal `.colorEffect` cotton-paper fiber grain applied strictly to the fixed background `Rectangle()` (RGB premultiplied by `color.a`, zero `TimelineView`, automatically disabled on `colorSchemeContrast == .increased` or in Night mode). Day `#F7F4EF` and Night v3 `#101413` stay free forever.
- **Verification:** Monotonic-clock trim boundary tests (`ADR-021`) + Tier 1 `lint-copy.py` contrast expansion (`54 -> 72` pairs) + Codemagic/iPhone shader check.

#### `FEAT-110-P3` — "Ask Pediatrician / Patronažna" 3 a.m. Pad (`Rank #5 · Pad FreeCore + Checkup PDF Pro`)
- **Targets & Budget:** `RhythmDomain` (`CheckupQuestion.swift`), `RhythmStorage` (`SQLiteEventStore+Questions.swift` `<= 240` lines), `LittleRhythmApp/Views/CheckupQuestionsSection.swift` (`<= 240` lines), `PDFCheckupRenderer.swift` (`<= 280` lines).
- **Schema & Privacy Contract:** SQLite `v3 -> v4` table `checkup_questions` (`id`, `baby_id`, `question_text <= 280 chars`, `linked_event_id NULL`, `is_resolved`, `created_at_utc`, `updated_at_utc`, `deleted_at_utc`). **Physically excluded from `Za smenu`, `Razglednica`, `WidgetProjection`, and `v1.1` CloudKit `CKShare`**; included in `Za pregled` and `Za pregled Pro` 1-Page PDF (including the 1 free sample PDF).
- **Verification:** `SQLiteV3ToV4MigrationTests` (verifying `pre-v3.bak` snapshot creation per `ADR-020`), `CKShare` exclusion test, and `AX5` audit.

#### `FEAT-110-B6a-B5-P9` — Calm Controls Bundle: Rough Night Quiet Mode (`B6a`), PURPLE Crying Grounding (`B5`), & Category Visibility (`P9`) (`Ranks #7, #9, #10 · FreeCore`)
- **Targets & Budget:** `UserPreferences` JSON extension (`quietModeUntilUtc: Date?`, `showFeedOnHome: Bool = true`, `showDiaperOnHome: Bool = true` — backward-compatible `decodeIfPresent`, zero table DDL) + `CryingSpellGroundingSheet.swift` (`<= 240` lines).
- **Clinical & Safety Contract:**
  - **`B6a`:** Parent-initiated 24h/48h toggle hiding `Ritam` charts and summary counts while keeping 2-tap capture live (`"Brojevi su pauzirani danas"`). **Zero app-open counting (`B6b` banned).**
  - **`B5`:** Ultra-dark `#101413` grounding sheet with non-diagnostic PURPLE crying reassurance, local monotonic 10-minute safe bare-crib reset countdown, and `CoreHaptics` slow breathing (auto-falls back to calm visual opacity steps when `accessibilityReduceMotion` is on).
  - **`P9`:** Explicit toggles in `Podešavanja` (**zero 7-day inactivity popups**).

#### `FEAT-110-P2-P8-P5-P10a` — Logical Day-Start (`P2`), Milk Safety & Handoff Templates (`P8`), `iOS 18+` ControlWidget (`P5`), & Twin Split-Bar (`P10a`)
- **`P2` (`RhythmEngine`):** Adds `logicalDayStartHour: Int = 0` (`0..12`, e.g., `6` or `7`) to `UserPreferences` for daily bar grouping and excludes partial `today` from `30/90/365d` averages; requires `Europe/Belgrade` & `America/New_York` `23h`/`25h` DST tests.
- **`P8` (`Za smenu`):** Static WHO/CDC/Halo Beba Expressed Milk Safety card + 1 free household note in `Za smenu`; multi-role `handoff_templates` (`Tata`, `Baka`, `Dadilja`) in `Pro` (`v3 -> v4`).
- **`P5` (`LittleRhythmWidgets` + `LittleRhythmApp`):** `@available(iOS 18.0, *)` `ControlWidget` buttons bound to dual-targeted `AppIntent` types compiled into `LittleRhythmApp` so execution runs inside the main app process (not the widget sandbox), routing locked-phone invocations cleanly through `ADR-022`'s Class C `PendingIntentOps.jsonl` spool.
- **`P10a` (`Multi-Baby Pro`):** Simultaneous 2-baby header pill bar (`<= 2` taps to switch or log, distinct accessible shape + color token) + 1-tap `Premesti unos na drugu bebu` in `EventEditSheet`.

#### `FEAT-110-GROWTH-RINGS` — Botanical Growth-Ring Tapestry (`ADR-027` · Replaces `v1.3` `FEAT-130-SOFT-RIBBON` · `7d FreeCore` + `30–365d & Art Print Pro`)
- **Targets & Budget:** Reuses Build #1 `RhythmRingRenderer.swift` + `LittleRhythmApp/Views/Ritam/GrowthRingsView.swift` (`<= 240` lines) + `GrowthRingsExportView.swift` (`<= 180` lines).
- **Contract:** Last **7 days** concentric botanical rings ship `100% FreeCore` (matching free 7-day `Ritam`); **30–365 day** Growth-Ring Tapestry + framed `4:5`/`9:16` matte `ImageRenderer` art-print export (`0` `.glassEffect()`) unlock in `ProFeature.longRangeRhythm`. Uses `.drawingGroup()` when static for `120 Hz` scrolling, optional `#available(iOS 18, *)` `.navigationTransition(.zoom(...))` with `.opacity` fallback on iOS 17 / `Reduce Motion`, excludes `away_windows`, and displays **zero Sleep Score or target bands**.

#### `FEAT-110-CLOCK-SCRUB` & `FEAT-110-KEEPSAKES` — Tactile Clock Day-Scrubbing & Daytime Unfolding Keepsakes (`ADR-027` · `100% FreeCore`, Zero SQLite DDL)
- **`FEAT-110-CLOCK-SCRUB` (`RhythmRadialClockView` + `RhythmDaySelector`):** Horizontal day-strip / bezel scrubbing across logged days with smooth arc transition (instant `.opacity` under `Reduce Motion`) and strictly **one discrete Night-clamped `NurseryHaptics` detent per day crossed** (never continuous buzz; zero variable `.sensoryFeedback` intensity per `FB21333309`).
- **`FEAT-110-KEEPSAKES` (`RhythmDomain/MilestoneKeepsakeEvaluator.swift` `<= 140` lines + `Views/Components/KeepsakeEnvelopeView.swift` `<= 220` lines):** Pure zero-DDL evaluator computing **3 human milestones** on daytime foreground (`09:00–20:00` local time) from `babyProfile.birthDateIso` and native events (`legacySourceId == nil`): **`7 noći zajedno`** (7th Night Together), **`Prvih 40 dana`** (framed as an optional secular chapter), and **`100 podoja zajedno`** (100 Feeds Together). **`"First 5+ hour stretch"` is permanently banned.** Renders as a dismissible folded-envelope header badge (works retroactively; dismissed keys saved in `UserPreferences`), unfolding via `rotation3DEffect` (`.opacity` under `Reduce Motion`) into a matte `ImageRenderer` keepsake card (`0` `.glassEffect()`, `0` confetti).
- *Note on `ADR-026` `FEAT-110-BABINE`:* Shipped early and unified inside Build #1 `WOW-003` (`FamilyPostcardSheet` Transparent Sticker + Matte Family Postcard).

---

### Wave 2 (`v1.2.0`): Midnight Science Moat, Mother's Care & Living Hedgehog States (`100% FreeCore`)

#### `FEAT-120-B2` — 15-Second 3 a.m. Panic Decoder (Top 24 Searches) (`Rank #3 · FreeCore`)
- **Targets & Budget:** `RhythmContent/PanicDecoderCatalog` (split across 4 topic files `<= 260` lines each: *Breathing & Sleep*, *Feeding & Spit-Up*, *Diapers & Fever*, *Solids & Maternal Recovery*) + `LittleRhythmApp/Views/PanicDecoderView.swift` (`<= 260` lines).
- **3-Layer Copy Contract:** Offline instant token filter (`zero` network calls, `zero` search-query logging). Every item enforces 3 fixed fields: `normalBiology` (peer-reviewed citation), `calmCheck` (factual observation), and `pediatricRedFlags` (AAP / UNICEF / Halo Beba emergency thresholds) + non-medical disclaimer. **Requires full Pediatrician + *Patronažna sestra* + Lektor sign-off.**

#### `FEAT-120-B3` — "Gentle Science Cards for Family" (`Rank #6 · FreeCore`)
- **Targets & Budget:** `RhythmContent/FamilyScienceCatalog.swift` (`<= 260` lines) + `FamilyScienceCardRenderer.swift` (`<= 240` lines).
- **Scope:** Initial 8 bilingual (`sr-Latn` + `en`) cards (*Water/herbal tea `<6m`*, *Overbundling & `promaja`*, *`Široki povoj` orthopedic evidence*, *Bare crib safe sleep*, *Holding cannot spoil a newborn*, *Rice cereal in bottles*, *3-month soft-breast supply regulation*, *Contact naps*). Exports high-DPI PNG via on-device `ImageRenderer` + plain-text `ShareLink` fallback for Viber/WhatsApp.

#### `FEAT-120-B4-P7a` — Mother's Quiet Corner (`Mamin mirni kutak`, `B4`) & Quick-Memo Chips (`P7a`) (`Ranks #13, #15 · FreeCore`)
- **Schema & Privacy Vault Contract (`v4 -> v5`):** Adds `mom_comfort_entries` (`id`, `occurred_at_utc`, `comfort_tags_json`, `private_note <= 160 chars`, `deleted_at_utc`). **Compiler- & test-isolated inside the local Privacy Vault:** physically excluded from `Za smenu`, `Za pregled`/PDF, `Razglednica`, `CSV`, `WidgetProjection`, Live Activities, `v1.1` CloudKit `CKShare`, and `v2.0` sitter sync. Zero streaks, zero calorie/weight fields, plus 1-tap `ShareLink` *"Pošalji tihi signal"* text template. `P7a` adds `quickMemoChips: [String]` (`<= 8` items, `<= 24` chars each) to `UserPreferences` populating `events.note`.

#### `FEAT-120-MASCOT-STATES` & `FEAT-120-SMENA-FLIP` — Daytime Hedgehog Tap Reaction & Optional Shift-Handoff Flip (`ADR-026` + `ADR-027` · `100% FreeCore`)
- **`FEAT-120-MASCOT-STATES`:** Adds zero-SDK `morningStretch` and `tuckedLeaf` states (`<= 2.0 MB` total PNG cap) plus a redesigned **daytime-only (`07:00–21:00`) silent hedgehog tap ear-twitch/sigh** (`1.0 -> 1.03 -> 1.0` + soft `NurseryHaptics` double pulse) on onboarding, empty, and waiting surfaces only (**zero 3 a.m. Night Lantern glow** and **zero active `Početna` placement** once entries exist).
- **`FEAT-120-SMENA-FLIP` (Optional):** Subtle `300 ms` Y-axis `.rotation3DEffect` corner flip from today's summary header into `Za smenu` (instant `.opacity` under `Reduce Motion`; never replaces explicit `Za smenu` navigation).

---

### Wave 3 (`v1.3.0`): Months 5–18 Lifecycle & Optional `watchOS` Expansion

#### `FEAT-130-B8` — Temporary Extra Comfort & Observation Mode (`"Pojačano praćenje i udobnost"`) (`Rank #12 · FreeCore`)
- **App Review `1.4.1` & `5.1.3(ii)` Contract (`v5 -> v6`):** Opt-in 48–72h banner mode adding factual `temperature_logs` (`temp_celsius REAL`, `measurement_site TEXT` [`axillary`/`rectal`/`tympanic`], `note`) alongside existing wet-diaper/fluid counts and `Dnevna nega` personal note caregiver timestamps. **Strictly zero dosing math, zero `mg/ml` fields, zero medication schedules, zero alarms, zero severity color-grading, and physically excluded from CloudKit `CKShare`.**

#### `FEAT-130-B7` — Calm First Foods & Top-9 Allergen Ladder (`Rank #14 · Core FreeCore + `allergistPDF` Pro`)
- **Schema & Safety Contract (`v5 -> v6`):** Adds `food_exposures` (`food_key`, `allergen_category NULL`, `occurred_at_utc`, `reaction_flag INT`, `reaction_note <= 160 chars`). Logging `reaction_flag = 1` activates a deterministic **Hard Reaction Exclusion Lock** suppressing that food from routine quick-pick lists and displaying a neutral *"Zabeležena reakcija — konsultuj pedijatra"* badge. Core ledger free forever; 1-Page Allergist Summary PDF gated by `ProFeature.allergistPDF`; entire `food_exposures` table physically excluded from `CKShare` (`Guideline 5.1.3(ii)`).

#### `FEAT-130-P4-P10b` — Opt-In Chained Triple-Feed (`P4`) & Optional `watchOS` Companion (`P10b`) (`Ranks #17, #18`)
- **`P4` (`v5 -> v6`):** Adds nullable `episode_id TEXT` on `events` (grouping `Breast + Top-Up Bottle + Pump` into 1 feeding episode) + `milk_stash_batches` (`volume_ml`, `storage_kind`, `expressed_at_utc`, `thawed_at_utc NULL`, `consumed_at_utc NULL`) with factual FIFO age labels (hidden unless enabled in `FeedingMode`).
- **`P10b` (`watchOS` Pro):** Standalone `LittleRhythmWatchApp` target (`ios/project.yml`) using UUID-idempotent `WatchConnectivity` `transferUserInfo` envelopes deduplicated by `event.id` in `SQLiteEventStore`.

---

### Wave 4 (`v1.4.0` -> Hard-Gated `v2.0.0`): Heirloom Graduation & `Stage D` Ecosystem

- **`FEAT-140-B10` + `ARCHIVE-BABY2` (`v1.4.0` · Archive & Baby #2 `FreeCore` + Keepsake `ProFeature.yearOneKeepsakePDF`, `ADR-026`):** FreeForever *"Ušuškaj u arhivu"* (`BabyProfile.archivedAtUtc`) + 1-tap Baby #2 fresh notebook (`€0` per-child fee), paired with Pro out-of-process `JournalingSuggestionsPicker` (*"Utkaj trenutak od danas"*, metadata in `keepsake_moments` + `<= 250 KB` HEIC thumbnails in isolated Class A `0o700` `KeepsakeMedia/` with `BackupCrypto`-encrypted `.mrkpk` phone-transfer archive, keeping SQLite and `.mrbak` `< 25 MB`) flowing into the printable A5/Letter *Boshi Techo* Year-One Keepsake PDF.
- **`FEAT-200-P10c` (`v2.0.0` `Stage D` · Hard-Gated per `ADR-022`):** Built **only** if `>= 12,000–15,000` sustained MAU + priced smoke test + Serbian `d.o.o.` + EU/UK GDPR Art. 27 Representatives pass. Implements `PiyoSup`-style short-lived zero-email numeric caregiver codes over E2EE Frankfurt `eu-central-1` + Android PWA, where sitter/grandparent tokens are cryptographically and structurally unable to read `Dnevna nega`, `Mamin mirni kutak`, `checkup_questions`, or clinical notes.

---

## 6. SQLite Schema Evolution (`v3 -> v6`) & Backup Compatibility Contract

All future SQLite migrations in `RhythmStorage/SQLiteEventStore+Migrations.swift` must obey five invariants:
1. **Automatic Pre-Migration Snapshot (`ADR-020`):** Every `version < target` upgrade automatically writes a WAL-safe Online Backup (`little-rhythm.sqlite.pre-v<N>.bak`, `0o700`, `FileProtectionType.complete`, `isExcludedFromBackup = true`) before executing `BEGIN IMMEDIATE` DDL, purged on `eraseAllData()`.
2. **Expand-Only Non-Destructive DDL:** Add new tables or nullable/defaulted columns only; never drop or repurpose existing columns so minor hotfixes stay lossless.
3. **Frozen Fixture Matrix:** Each bump commits a frozen binary/SQL fixture (`SQLiteV3ToV4MigrationTests`, `SQLiteV4ToV5MigrationTests`, `SQLiteV5ToV6MigrationTests`) executed on `$0` Linux ARM64/x86_64 CI.
4. **`JSONBackupCodec` Forward/Backward Safety:** `v1.1` (`schemaVersion = 3`) and `v1.3` (`schemaVersion = 4`) decoders must losslessly import `schemaVersion = 2` (`.mrbak` / `.json`) backups using empty-array defaults for newer optional collections, while still enforcing `BackupCrypto.maxInputBytes = 25 MB`.
5. **Drift Gate Enforcement:** Per `scripts/check-docs-drift.py`, any PR modifying `SQLiteEventStore*.swift` DDL fails CI unless accompanied by updates to [../DECISIONS.md](../DECISIONS.md) and [../ARCHITECTURE.md](../ARCHITECTURE.md).

---

## 7. Eight-Surface Privacy Vault & Guideline `5.1.3(ii)` Exclusion Matrix

Every repository snapshot builder and sync adapter MUST enforce this exact visibility matrix (verified by automated unit tests per module):

| Data Domain | Primary SQLite (`0o700` Class A) | Encrypted `.mrbak` Backup | `Za smenu` & `Razglednica` | `Za pregled` & Checkup PDF | `WidgetProjection.json` (Class C) | Lock Screen Live Activity | `v1.1` CloudKit `CKShare` (`5.1.3(ii)`) | `v2.0` `PiyoSup` Sitter Code |
|---|---|---|---|---|---|---|---|---|
| **Routine Feed / Diaper / Sleep / Tummy** | Yes | Yes | 24h Factual (No Private Notes) | Yes | Timestamps + L/R + Active Start ONLY | Neutral Timer Text ONLY | **Timestamps & Routine Enums ONLY** | Routine Read/Write |
| **`Dnevna nega` (`care_items` / `care_entries`)** | Yes | Yes | **NEVER** | **NEVER** | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **STRIPPED** |
| **`Mamin mirni kutak` (`B4`)** | Yes | Opt-In Toggle | **NEVER** | **NEVER** | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **STRIPPED** |
| **Ask-Pediatrician Questions (`P3`)** | Yes | Yes | **NEVER** | **YES** (Dedicated Section) | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **STRIPPED** |
| **Temperature / Comfort Logs (`B8`)** | Yes | Yes | **NEVER** | **YES** (When Selected) | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **STRIPPED** |
| **Foods & Allergen Reaction Lock (`B7`)** | Yes | Yes | Reaction Warning Badge Only (Opt-In) | **YES** (+ `allergistPDF`) | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | Safety Lock Read-Only |
| **Pumping & Milk Stash Batches (`P4`)** | Yes | Yes | Optional FIFO Thaw Note | Optional Summary | **NEVER** | **NEVER** | Routine Volumes Only (Opt-In) | Optional Thaw View |

---

## 8. Zero-PII `OSLog` & `MetricKit` Observability Contract

All `v1.1`–`v2.0` modules must log exclusively through `DiagnosticsManager` (`subsystem = "com.kljaja.littlerhythm"`) under strict zero-PII rules:

1. **Approved `DiagnosticCategory` Values:** `storage`, `migration`, `timers`, `backup`, `importer`, `widgets`, `liveActivity`, `intents`, `pdfRenderer`, `entitlements`, `cloudKitSync`, `watchSync`, `lifecycle`.
2. **Permitted `privacy: .public` Tokens:** Static operation identifiers (`op=repeat_last_feed`, `op=trim_forgotten_timer`, `op=render_checkup_pdf`, `op=replay_intent_spool`), SQLite schema integers (`from_v=3 to_v=4`), and structural `NSError.domain` / `code` values.
3. **Strictly Forbidden in Any Log Call (Even as `.private`):**
   - Free-text notes, `P3` pediatrician questions, `P7a` quick-memo labels, or `P8` household notes.
   - `B2` panic-decoder search queries or viewed article IDs.
   - `B4` maternal comfort tags, private notes, or partner signal usage.
   - `B7` food/allergen names or reaction descriptions.
   - `B8` body temperature values or measurement sites.
   - Baby nicknames, birth dates, raw timestamps, feeding volumes, or `CKShare` participant identities.
4. **Zero-PII Diagnostic Support Bundle (`Podešavanja`):** May append boolean configuration flags only (`standby_widget_enabled`, `quiet_mode_active`, `logical_day_start_hour`, `pro_unlocked`), preserving the guarantee: *"Ovaj izveštaj ne sadrži nikakve podatke o bebi, mami ni zabeležene unose."*
