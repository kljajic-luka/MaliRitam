# 08 — Post-v1.0 Maternal UX Feature Rationing, 4-Wave Roadmap & Engineering Specifications

**Status:** Approved Product & Software Architecture Specification (`ADR-023`, Harmonized with `ADR-022`, Extended by `ADR-026`, `ADR-027` & `ADR-028` — Nov 2026)  
**Target Platform:** Native iOS 17.0+ (`@available(iOS 18.0, *)` / `iOS 26` progressive extensions; Swift 6 strict concurrency)  
**Scope:** **`v1.1.0` through `v2.0.0+`** — see [`../../docs/design/2026-11-26-next-gen-craft-and-lifecycle-roadmap.md`](../../docs/design/2026-11-26-next-gen-craft-and-lifecycle-roadmap.md) (`ADR-026`) and [`../../docs/design/2026-11-27-wow-effect-and-versioning-spec.md`](../../docs/design/2026-11-27-wow-effect-and-versioning-spec.md) (`ADR-027`) for the zero-DDL Pre-Build-#1 waves (`CRAFT-006`..`009` merged `#58` + `WOW-001`..`004` queued before Build #1, staying on `SQLite v3` / `Backup v2`) and harmonized `v1.1`–`v1.4` extensions, plus [`../../docs/design/2026-11-27-calm-ai-companion-v120.md`](../../docs/design/2026-11-27-calm-ai-companion-v120.md) (`ADR-028`) for the **`v1.2.0` Unified 24/7 Anytime Log-Aware Calm AI Companion + Silent Voice Transcription (`FEAT-120-AI`)**.  
**Evidence Basis:** Synthesized and rationed from the 146-source Global Maternal UX Deep Research audit + November 2026 Maternal Psychology, Paywall-Rupture & Ambient iOS 17–26 Deep Research audit + archived WOW Effect Craft Research ([`../../docs/research/2026-11-27-mali-ritam-wow-effect-research.md`](../../docs/research/2026-11-27-mali-ritam-wow-effect-research.md)) cross-checked against our live `LittleRhythmCore` / `LittleRhythmApp` codebase and `ADR-001`..`ADR-028` invariants.

---

## 1. Rationing Principles & Alignment With `v1.0.0` Schema Lock, `ADR-022`, `ADR-026`, `ADR-027` & `ADR-028`

1. **`v1.0.0` Zero-DDL Schema Lock (`SQLite v3`, `Backup v2`):** Zero schema migrations touch `v1.0.0`. Pre-Build-#1 `v1.0.0` scope concludes with `ADR-024` (`#31–#47`), `ADR-025` (`CRAFT-001`..`005`, `#49–#56`), `ADR-026` Chapter 1 (`CRAFT-006`..`009`, `#58`), and `ADR-027` (`WOW-001`..`004` + mandatory Codemagic simulator video review on iPad), followed by the `4–6 Week` free TestFlight + Serbia launch window.
2. **Codebase Truth Over Generic Recommendations:**
   - **Already Shipped on `main` (`v1.0.0`):** Universal 8-second 1-tap Undo (`UndoBannerState` / floating `UndoToastHost`), 6 authenticated Siri & Action Button `AppIntents` (`LittleRhythmShortcuts.swift`), compiler-isolated `RhythmSharedBridge` (`WidgetProjectionStore`), 5-item Blumberg sleep decoder (`ScienceCatalog`), monotonic active timers (`ADR-021`, SQLite `v3`), WAL-safe pre-migration snapshots (`ADR-020`), and `< 20 min` zero-popup timer resume + `MagneticBackfillScrubber` (`ADR-026`). Specifications below extend—never duplicate—these primitives.
   - **Hardware & OS Security Physics (`ADR-004`, `ADR-017`, `ADR-022`):** Primary SQLite stays in private Application Support (`0o700`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Locked nightstand taps (`LiveActivityIntent`, Siri, Action Button, `iOS 18+` Control Center) write only structural non-PII operations to `ADR-022`'s Class C (`completeUntilFirstUserAuthentication`) `PendingIntentOps.jsonl` spool when `isProtectedDataAvailable == false`, replaying atomically on unlock.
   - **App Review `1.4.1`, `5.1.2(i)` & `5.1.3(ii)` Armor (`ADR-022`, `ADR-028`):** All post-`v1.0` modules inherit `Age Rating 9+`, Category `Lifestyle` / `Reference`, `Regulated Medical Device = No`, non-clinical `"Dnevna nega"` / `"Daily care notes"` copy (never `"lek"`, `"terapija"`, `"doza"`, or `"dijagnoza"`), **physical exclusion of all private maternal/care/comfort/question vaults from both `v1.1.0` Routine-Only CloudKit `CKShare` and `v1.2.0` Pro Calm AI cloud payloads**, and transparent `v1.2.0` `"Data Not Linked to You"` disclosure + one-time `5.1.2(i)` consent (`v1.0` & `v1.1` stay 100% `"Data Not Collected"`).
3. **Strict Anti-Bloat Cap:** Every minor release caps new scope to **4–6 cohesive engineering cards**, keeps all new/refactored Swift files `<= 300` lines soft / `<= 400` lines hard, and preserves 100% bilingual `sr-Latn` (Ekavica) + `en` parity and WCAG 2.1 contrast verification (`scripts/lint-copy.py`).

---

## 2. Complete 1–20 Worth-Building Ranking & Surgical Rationing Matrix

Every proposal from the Global Maternal UX audit (`P1–P10` Pragmatic Wins and `B1–B10` Breakthrough Concepts) is scored on a **100-point engineering & product rubric**:
- **3 a.m. & Real Maternal Relief (`30`)** · **Strategic Moat & Retention (`25`)** · **Architectural & UX Fit (`20`)** · **Guideline `1.4.1` Non-Medical Safety (`15`)** · **Solo-Founder Engineering ROI (`10`)**

| Rank | Audit ID & Proposal | Score | Rationing Verdict | Target Release | Entitlement (`Free` vs `Pro`) | Surgical Engineering & Product Decision |
|---:|---|---:|---|---|---|---|
| **#1** | **`B1`** · iPhone StandBy Nightstand Companion | **96** | **MUST BUILD** | `v1.1.0` | `FreeCore` | Extends `LatestLedgerWidget` via `RhythmSharedBridge` (`iOS 17.0+`). iOS automatically applies hardware OLED Red Night Mode on a horizontal charger. Adds only sanitized `lastBreastSide` & monotonic active timer anchor to `WidgetProjection.json` (`< 4 KB`, zero PII). |
| **#2** | **`P1`** · 1-Tap & Context-Menu *"Repeat Last Entry"* *(8s Undo already in `v1.0`)* | **94** | **MUST BUILD** | `v1.1.0` | `FreeCore` | Eliminates re-entering identical `120 ml · Formula` feeds 8x/night. **AX5 Rule:** Surface both as an explicit `>= 52 pt` top row in capture sheets AND Home context-menu + VoiceOver custom action (never hidden *only* behind long-press). Zero schema bump. |
| **#3** | **`B2` + `ADR-028`** · Unified 24/7 Calm Companion *(24 Offline Pediatrician Cards + Pro Log-Aware AI & Zero-Beep Voice)* | **95** | **MUST BUILD (UNIFIED)** | `v1.2.0` | Offline 24 Cards & `0 ms` Danger Wall `FreeCore` · Live Log-Aware AI & Voice `ProFeature.calmAICompanion` (`€0` extra charge inside Pro) | Unifies `B2` (24 offline pediatrician-signed cards absorbing `Nauka`'s 5-item Blumberg decoder, `0` outbound bytes for Free users) with `ADR-028`'s Pro single-card Log-Aware Calm AI Companion + zero-beep voice transcription (`15/day · 100/mo` fair-use ceiling, 5-clue `recent_pattern` + own-baby `vs_7d_baseline`, `0 ms` contextual infant + maternal crisis Hard-Stop Wall, `0 ms` Transparency Pill + hedgehog wait, stateless Cloudflare Worker + `DeviceGuardDO` + Gemini 2.5 Flash / GPT-4.1-mini). Zero SQLite DDL. |
| **#4** | **`P6`** · *"Forgotten Timer"* Gentle Trim (`P6a`) + WCAG Warm Amber Ink Theme (`P6b`) | **91** | **BUILD (TRIM `P6b`)** | `v1.1.0` | `P6a` `FreeCore` · `P6b` `ProFeature.extraCraftThemes` | **`P6a`:** Calm in-app 1-tap trim prompt when nursing (`>45m`) or sleep (`>14h`) runs long (**zero push alarms** that risk waking mom/baby). **`P6b` Trim:** Replace WCAG-failing pure dark red with a `>= 7:1` contrast-verified *Warm Candlelight Amber* palette (`#121817` Night stays free forever). |
| **#5** | **`P3`** · *"Ask Pediatrician / Patronažna"* 3 a.m. Brain-Dump Pad | **90** | **MUST BUILD** | `v1.1.0` | Pad `FreeCore` · Auto-Section in `ProFeature.checkupPDF` | Captures 3 a.m. questions + optional pinned `event_id` before rushed 10-min clinic/home visits. Renders automatically inside the `v1.1.0` 1-Page Checkup PDF (including the 1 free sample PDF). Stored in `checkup_questions` (`v3 -> v4`), physically excluded from `CKShare` and `v1.2` Calm AI payloads. |
| **#6** | **`B3`** · *"Gentle Science Cards for Family"* *(Bilingual Myth-Bridging Postcards)* | **89** | **MUST BUILD** | `v1.2.0` | `FreeCore` *(Organic Loop)* | Primary `€0` WhatsApp/Viber organic loop across Serbia, Balkans, Diaspora & globally. Respectful WHO/AAP/Halo Beba cards (*water/tea `<6m`, promaja/overbundling, široki povoj, crib blankets, "spoiling"*) let science take the blame instead of Mom fighting *Baka*. Local `ImageRenderer` + text fallback. |
| **#7** | **`B6`** · 1-Tap *"Rough Night / Quiet Mode"* (`B6a`) *(**CUT** `B6b` 25-Open Popup)* | **88** | **SPLIT (`B6a` ONLY)** | `v1.1.0` | `FreeCore` | **`B6a` Build:** Parent-tapped 24–48h chart/count pause (`quietModeUntilUtc` in `UserPreferences`) while keeping 2-tap capture active (and respected by `v1.2` Calm AI Transparency Pill). **`B6b` Permanent Cut:** Never count app opens to trigger OCD "skip a log" popups—patronizing and unsafe for medically monitored jaundiced infants. |
| **#8** | **`P2`** · Custom Logical *"Day-Start"* Hour (`06:00`/`07:00`) & Partial-Day Avg Exclusion | **86** | **MUST BUILD** | `v1.1.0` | `FreeCore` + `ProFeature.longRangeRhythm` | Stops daily stacked bars from slicing overnight sleep at `00:00` and excludes incomplete `today` from `30/90/365d` summaries. Enforces `23h`/`25h` EU/US DST determinism tests in `RhythmEngine`. |
| **#9** | **`B5`** · PURPLE Crying / Witching Hour Grounding Companion | **85** | **MUST BUILD** | `v1.1.0` | `FreeCore` *(Safety)* | Weeks 2–12 co-regulation screen: 1 validating sentence, optional 10-min AAP/NICU bare-crib caregiver reset timer, and eyes-closed `CoreHaptics` breathing pulses (honoring `accessibilityReduceMotion`). 100% offline, zero database writes required; also deep-linked by `v1.2` Calm Companion's Maternal Crisis Hard-Stop Card. |
| **#10** | **`P9`** · Calm Category Visibility Toggles *(Hide Diapers/Feeds as Baby Grows)* | **83** | **BUILD (CUT POPUP)** | `v1.1.0` | `FreeCore` | Extends `showTummyTimeOnHome` in `UserPreferences` so Month 4–9 moms can tuck away `Pelena` or `Hranjenje` while preserving history. **Trim:** Omit the 7-day inactivity popup nudge to uphold Sparse-First Silence. |
| **#11** | **`P8`** · Caregiver *"House Manual"* & Breastmilk Safety Quick Card | **82** | **MERGE INTO `Za smenu`** | `v1.1.0` | Milk Card `FreeCore` · Role Templates `ProFeature.multiBabyAndHandoffLayouts` | Embeds a static WHO/CDC/Halo Beba **Expressed Milk Safety Box** (`4h room · 4d fridge · 24h thawed · no microwave`) + 1 household note free inside `Za smenu`, while custom `Tata`/`Baka`/`Dadilja` templates ship in `Mali Ritam Pro`. |
| **#12** | **`B8`** · Temporary Extra Comfort & Observation Mode *(48–72h, Months 6–18+)* | **80** | **BUILD ARMORED** | `v1.3.0` | `FreeCore` *(Safety)* | Re-engages graduated Month 6–24 families during fevers/viral nights. UI titled `"Pojačano praćenje i udobnost"` (`ADR-022` lexical armor): factual temp (`°C`/`°F` + axillary/rectal/ear site), wet diapers/fluids, and `Dnevna nega` personal note timestamps. **Zero dosing math, zero schedules, zero alarms; excluded from `CKShare` and Calm AI.** |
| **#13** | **`B4`** · *"Mother's Quiet Corner"* (`Mamin mirni kutak` — *Wochenbett* & Partner Signal) | **79** | **BUILD IN VAULT** | `v1.2.0` | `FreeCore` | Answers *"6 apps tracking baby, 0 caring for me."* Zero-streak comfort chips, C-section/recovery `Nauka` cards, and 1-tap *"Send a Quiet Signal"* text to partner. **Hard Rule:** Isolated inside the local Privacy Vault alongside `Dnevna nega` (excluded from all baby exports, widgets, `CKShare`, and Calm AI). |
| **#14** | **`B7`** · Calm First Foods & Top-9 Allergen Ladder *(with Hard Reaction Lock)* | **77** | **BUILD LEAN LEDGER** | `v1.3.0` | Core Ledger `FreeCore` · Allergist PDF `ProFeature.allergistPDF` | Captures Solid Starts (`$135/yr`) churners at Months 5–12. Serene Big-9 Allergen + unlimited custom food exposure log with **Hard Reaction Exclusion Lock** (never build a 400-food cutting-video library). Core log free forever; 1-Page Allergist Summary PDF in `Pro`. |
| **#15** | **`P7a`** · 1-Tap Quick-Memo Chips (`Brze beleške`) *(Split from `P7b` Tooth Map)* | **76** | **BUILD `P7a` ONLY** | `v1.2.0` | `FreeCore` | Tapping `[Bljuckanje]`, `[Gasovi]`, `[Nemirno]` appends directly to existing `events.note` (`<= 160` chars) without 3 a.m. typing. Stored in `UserPreferences` (`<= 8` custom chips); zero SQLite migration. |
| **#16** | **`P5`** · `iOS 18+` Control Center Controls & Action Button *(Via Class C Spool)* | **74** | **BUILD SCOPED** | `v1.1.0` | `FreeCore` | Extends `v1.0`'s 6 `AppIntents` with `@available(iOS 18.0, *)` `ControlWidget` buttons in `LittleRhythmWidgets` (keeping `iOS 17.0+` floor), routing locked-phone invocations cleanly through `ADR-022`'s Class C `PendingIntentOps.jsonl` spool. |
| **#17** | **`P4`** · Chained Triple-Feeding Episode & Minimalist FIFO Milk Stash Ledger | **71** | **BUILD OPT-IN** | `v1.1` / `v1.3` | Chained Log + Basic FIFO `FreeCore` · Trends `Pro` (`ADR-022`) | Hidden unless enabled in `FeedingMode` so non-pumping parents see zero clutter. Reconciles `ADR-022` Pillar 2 (`v1.1.0` Pumping/Stash countdown + Newborn Weight in `Pro`) with `v1.3.0` free Chained Triple-Feed `episode_id` grouping (`Breast + Top-Up + Pump` = 1 episode) + single FIFO freezer cue (replacing standalone `B9`). |
| **#18** | **`P10`** · Twin Split-Bar (`v1.1`), Watch UUID Idempotency (`v1.3`), & `PiyoSup` Sync (`v2.0`) | **69** | **SPLIT BY HORIZON** | `v1.1` / `v1.3` / `v2.0` | `Pro` (`v1.1`/`v1.3`) · `SyncPass` (`v2.0`) | Architectural safeguards bound to roadmap pillars: (`P10a`) Side-by-side twin bar + *"Move to other twin"* in `v1.1.0`; (`P10b`) UUID-idempotent `WatchConnectivity` queue when optional `watchOS` ships in `v1.3.0+`; (`P10c`) Zero-email scoped caregiver codes stripping Mom/Care vaults in hard-gated `v2.0.0`. |
| **#19** | **`B10` + `P7b`** · Digital *Boshi Techo* Printable Year-One Keepsake Book PDF + Memory Weaving (`ADR-026`) | **61** | **DEFER TO `v1.4.0`** | `v1.4.0` | `ProFeature.yearOneKeepsakePDF` *(Archive & Baby #2 `FreeCore`)* | High Month-12 heirloom value for `Mali Ritam Pro`. **Storage Invariant (`ADR-026`):** Never store raw photo bytes inside primary SQLite or `.mrbak` (`< 25 MB`); `JournalingSuggestionsPicker` stores `<= 250 KB` HEIC thumbnails inside an isolated Class A `0o700` `KeepsakeMedia/` folder backed up via `BackupCrypto`-encrypted `.mrkpk` companion archives (`PhotosPicker` transient rendering also supported). |
| **#20** | **`B9`** · Standalone Return-to-Work & Commute Pumping Kit | **52** | **PERMANENT CUT** *(1 FIFO cue folded into `P4`)* | — | *Cut* | Low fit in 12–24m European/Serbian maternity leave markets, duplicates iOS Reminders, and *"Work Output vs. Daycare Intake"* charts risk triggering supply-math anxiety. |

---

## 3. Permanent `NEVER BUILD` Anti-Feature & Anti-Gimmick Registry (`ADR-023` + `ADR-027` + `ADR-028`)

Any future PR, spec, or agent proposal introducing any of the following **15 permanently banned traps** must be rejected automatically during `/independent-review`:

1. **Predictive Nap / Wake-Window Countdown Alarms (*SweetSpot* clones)** — Primary driver of tracker-induced postpartum anxiety/OCD and maternal intuition erosion.
2. **Open-Ended Conversational "AI Doctor / Parenting" Chatbots *(Narrowed by `ADR-028`)*** — Multi-turn symptom-interrogation chat threads, clinical diagnosis/dosing, and server-stored prompt histories remain **permanently banned** (`JMIR 2025` postpartum depression correlation & `Guideline 1.4.1` risk). Only the bounded, single-card, red-flag-guarded, zero-storage `v1.2.0` Calm Companion (`FEAT-120-AI`) is authorized under `ADR-028`.
3. **Social Feeds, Public Diaries, or "Mom Matching" Communities** — Unmoderated medical misinformation and child digital-footprint exposure.
4. **"Stormy Leap" Horoscope Countdowns (*Wonder Weeks* clones)** — Unreplicated pseudoscience generating anticipatory dread.
5. **"100 Foods Before 1" Checklists, Streaks & Completion Rings** — Diet-culture guilt and perfectionist compulsion.
6. **Core-Log Hostage Paywalls or Per-Parent Subscriptions** — Core logging, dark mode, offline safety science (`B2`), Siri shortcuts, and raw CSV/JSON/`.mrbak` exports remain free forever.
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
    V10["v1.0.0 (Build #1 ~8 Dec)\nSQLite v3 · Backup v2 · Data Not Collected\nCRAFT-001..009 + WOW-001..004\n4-6 wk Free RS/Balkans Launch"] --> V11["v1.1.0 (Bedside Mastery & Pro)\nSQLite v4 · Backup v3 · Data Not Collected\nStandBy B1 · Repeat P1 · Trim P6a\nGrowth Rings (7d Free / 30d+ Pro) · Scrub · Keepsakes\nStoreKit 2 Pro + Routine CKShare + Twins P10a"]
    V11 --> V12["v1.2.0 (Calm AI Companion & Mom Care)\nSQLite v5 · Backup v3 · Data Not Linked to You\nUnified 24/7 Companion (B2 Free + Pro AI/Voice)\nFamily Cards B3 · Mamin Mirni Kutak B4 · Quick-Memos P7a\nMascot States + Daytime Tap · Optional Smena Flip"]
    V12 --> V13["v1.3.0 (Months 5-18 & Watch)\nSQLite v6 · Backup v4\nComfort/Temp Mode B8 · Big-9 Allergens B7\nChained Triple-Feed P4 · Optional watchOS P10b"]
    V13 --> V14_20["v1.4.0 Boshi Techo PDF (B10)\n-> v2.0.0 Stage D Scoped Sync (P10c)\n(Hard-Gated: >=12k-15k MAU + d.o.o.)"]
```

### `EntitlementProviding` (`ProFeature`) Evolution (`RhythmDomain/Entitlements.swift`)

Per Product Owner lock (`ADR-022`, `ADR-023`, `ADR-027` & `ADR-028`), **all 3 a.m. safety tools, the 24-card Offline Panic Decoder + `0 ms` Hard-Stop Wall (`B2`), Family Science Cards (`B3`), Mother's Quiet Corner (`B4`), Grounding/Quiet modes (`B5`, `B6a`), 7-day Growth Rings & Clock Scrubbing, Daytime Keepsakes (*7 noći / Prvih 40 dana / 100 podoja*), Extra Comfort/Temp core logs (`B8`), and Big-9 Allergen core logs (`B7`) remain `FreeCore` forever**. `Mali Ritam Pro` (`isFamilyShareable = true`, one-time native StoreKit 2 unlock at `$9.99 USD` RS / `€12.99` HR·ME / `€24.99` EU·DACH / `£21.99` UK / `CHF 24–25` CH / `$24.99` US — **no extra subscription**) unlocks high-craft household, export, hardware, and `v1.2.0` Pro Calm AI extensions (`EntitlementProviding` also adds `func activeProJWS() async -> String?` in `v1.2.0` for stateless Worker StoreKit 2 verification):

| `ProFeature` Enum Case | Introduced | Exact Gated Capability (`FreeCore` Baseline Never Locked) |
|---|---|---|
| `routineCloudKitSync` | `v1.1.0` | Opt-in iPhone-to-iPhone `CKShare` for routine Feed/Sleep/Diaper timestamps (`Dnevna nega`, `Mamin mirni kutak`, `P3`/`B7`/`B8` notes physically excluded). |
| `pumpingAndWeightPro` | `v1.1.0` | Pumping supply trend view, Freezer Stash countdown overview & non-percentile Newborn Weight Log (`ADR-022`; basic bottle/breast & `v1.3` chained `episode_id` remain free). |
| `longRangeRhythm` | `v1.1.0` | `30 / 90 / 365`-day Rhythm archive + **30–365d Botanical Growth-Ring Tapestry & framed `4:5`/`9:16` `ImageRenderer` art-print export** (`ADR-027`, superseding `v1.3` Soft Ribbon; 7-day Rhythm, 7-day Growth Rings, & custom day-start remain free). |
| `checkupPDF` | `v1.1.0` | Printable bilingual 1-Page Pediatrician Visit PDF incorporating open `P3` questions (**1 free sample PDF included**; `P3` question pad & 24h/3d text/CSV remain free). |
| `multiBabyAndHandoffLayouts` | `v1.1.0` | Multi-Baby switcher + `P10a` Side-by-Side Twin Bar + custom `Tata`/`Baka`/`Dadilja` handoff templates (`P8` Milk Safety Box + 1 household note remain free; created babies never locked on refund). |
| `extraCraftThemes` | `v1.1.0` | `P6b` WCAG-verified *Warm Candlelight Amber* bedside palette + **optional Day static cotton-paper `[[stitchable]]` Metal `.colorEffect` grain** (`ADR-027`, disabled under `Increased Contrast`) + alternate paper/ink themes & app icons (`#F7F4EF` Day & `#101413` Night v3 remain free). |
| `calmAICompanion` | `v1.2.0` | **Anytime 24/7 Log-Aware Calm AI Companion + Zero-Beep Voice Transcription (`ADR-028`)** included at `€0` extra charge inside one-time `Mali Ritam Pro` (`15/day · 100/mo` checks, `30/day · 150/mo` voice clips; seamless offline fallback). **All 24 offline pediatrician-signed cards (`B2`) & `0 ms` danger wall stay `FreeCore` forever with `0` outbound bytes.** |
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

### Wave 2 (`v1.2.0`): Unified 24/7 Calm AI Companion, Midnight Science Moat, Mother's Care & Living Hedgehog States

#### `FEAT-120-AI` (Unifying `B2`) — Anytime Log-Aware Calm AI Companion & Zero-Beep Voice (`Rank #3 · ADR-028 · Founder Decision #12`)

Canonical master blueprint: [`../../docs/design/2026-11-27-calm-ai-companion-v120.md`](../../docs/design/2026-11-27-calm-ai-companion-v120.md).

1. **Block 1 — Targets, Modules, File Budget & PR Split (`4` Atomic PRs, Zero SQLite DDL):**
   - **`COMP-120-1` (`Account: B`, Core Domain & Offline `B2`):** `RhythmDomain/CalmCompanion/` (`BabyContextSnapshot.swift`, `CalmContextBuilder.swift`, `CalmInputScrubber.swift`, `RedFlagFastPath.swift`, `ResponseSafetyValidator.swift`, `CalmCompanionModels.swift`, `CalmCompanionProtocols.swift`) + `RhythmContent/CalmGuideCatalog/` (`4` topic files `<= 260` lines each covering all `24` pediatrician-signed bilingual cards + `OfflineTopicMatcher.swift`, absorbing `Nauka`'s 5-item Blumberg decoder). Adds `ProFeature.calmAICompanion` + `EntitlementProviding.activeProJWS() async -> String?` and device-local `calmAIConsentAcceptedAtUtc` / `pediatricianPhone` stripped via `UserPreferences.strippedForBackup()`.
   - **`COMP-120-2` (`Account: C`, Stateless Cloud Proxy & Mac-Free CI):** `cloud/calm-worker/` (`~450` LOC TypeScript Cloudflare Worker + `DeviceGuardDO` Durable Object + `wrangler.toml`) + `.github/workflows/deploy-calm-worker.yml` + `cloud/calm-worker/tests/`. Zero third-party iOS SDKs; zero SQLite schema bump (`PRAGMA user_version` remains `v5` across Wave 2).
   - **`COMP-120-3` (`Account: A`, Client Transport, Voice & UI):** `LittleRhythmApp/Services/CalmCompanion/` (`AppAttestClient.swift`, `CalmCompanionTransport.swift`, `CalmVoiceCaptureEngine.swift`) + `LittleRhythmApp/Views/CalmCompanion/` (`CalmCompanionView.swift`, `CalmCompanionCardView.swift`, `CalmCompanionConsentSheet.swift`, `RedFlagEscalationView.swift`, `TransparencyPillSheet.swift`, each `<= 320` lines) + `#if !RELEASE` Simulator/XCUITest stub hooks.
   - **`COMP-120-4` (`Account: C` + `A`, Privacy Split, Linter & Pre-Public Audit):** Split `LittleRhythmWidgets/PrivacyInfo.xcprivacy` (strictly zero collection) vs. `LittleRhythmApp/PrivacyInfo.xcprivacy` (`"Data Not Linked to You"`), `scripts/lint-copy.py` extensions, and `30`-scenario Pediatrician + *Patronažna sestra* + Lektor sign-off pack.
2. **Block 2 — Privacy Boundary, `~175`-Token `BabyContextSnapshot`, & Input Scrubber (`ADR-028`):**
   - **Never leaves iPhone (all 9 surfaces enforced):** Baby name/nickname, exact birth date (`birthDateIso`), free-text `events.note`, `Dnevna nega` (`care_items`/`care_entries`), `Mamin mirni kutak` (`B4`), `P3` pediatrician questions, `B7` food/allergen logs, `B8` temperature/comfort logs, `pediatricianPhone`, and raw identifiers.
   - **`BabyContextSnapshot` (~175 tokens JSON):** `age_weeks`, `time_of_day_bucket` (`late_night`/`morning`/`afternoon`/`evening`), `active_timers` (monotonic elapsed minutes), `minutes_since_last_feed` + `last_feed_kind` + `last_feed_duration_min`, `counts_24h` (`feeds`, `wet_diapers`, `dirty_diapers`, `sleep_hours`, `is_partial_24h`), `quiet_mode_active` (`B6a`), and the **5-Clue `recent_pattern` Pack** (`feeds_last_3h`, `short_naps_today_count`, `longest_sleep_stretch_24h_min`, `hours_since_last_dirty_diaper` only if dirty diapers were logged in the last `14` days, and own-baby-only neutral `vs_7d_baseline` enums `fewer`/`typical`/`more` computed **only** when `>= 4` non-away logged days exist and Quiet Mode is off — zero global averages, zero clinical percentiles).
   - **`CalmInputScrubber`:** Strips `>= 3`-char Serbian/English baby names & declension stems (`Ana`/`Anu`/`Ani`, `Vuk`/`Vuka`, `Mia`/`Miu`, multi-baby twins, caregiver names) guarded by a common-word stop-list, plus phone numbers, emails, and dates before any outbound call.
3. **Block 3 — UX, Zero-Beep White-Noise-Safe Voice, Deliberate Manual Submit & `0 ms` Wait Choreography:**
   - **Placement & Layout:** Top of `Nauka` (replacing standalone 5-item `NaukaBlumbergDecoderSection`) + quiet hairline doorway inside `Početna`'s below-the-fold `companionSections` (never above the 3-pad bedside instrument deck). Under `AX5` (`accessibilityExtraExtraExtraLarge`), the editable `140`-char worry bar + Voice Mic sit **above** smart-sorted 1-tap situation chips.
   - **White-Noise-Safe Zero-Beep Voice:** Configures `AVAudioSession` with `.playAndRecord`, `.default` mode (never `.voiceChat` or `.measurement` so room white noise never drops/ducks), `[.defaultToSpeaker, .mixWithOthers]`, and `setAllowHapticsAndSystemSoundsDuringRecording(true)` so recording starts/stops silently with zero system chime (`<= 30 s` tap-to-start/stop). English runs on-device via Apple `Speech` (`$0`, zero network); Serbian (`sr-Latn` Ekavica) uploads ephemeral AAC/M4A clip (`<= 300 KB`) to Worker `POST /v1/transcribe` (Cloudflare Workers AI `@cf/openai/whisper-large-v3-turbo`, `Zero Data Retention: Yes`) returning cleaned Latin Ekavica text.
   - **Deliberate Manual `Pitaj` Submit:** Voice transcription **never auto-submits**; cleaned text populates the `140`-char worry field so Mom can edit or cancel before tapping the highlighted `>= 52 pt` `Pitaj` (`Ask`) button.
   - **`0 ms` Instant Wait Choreography (Zero Unsafe Streaming):** The moment Mom taps `Pitaj` or a chip, the live **Transparency Pill** snaps in at `0 ms` above our existing **`MascotView`** (`.sleeping` `21:00–07:00`, `.reading` `07:00–21:00`, static under `Reduce Motion`, zero new assets) + calm matte placeholder bars, crossfading (`0.28 s`) into the validated 3-part card only **after** `ResponseSafetyValidator` approves the complete JSON. Never streams raw unvalidated tokens; never opens a multi-turn chat thread. Includes 1-tap **`Sačuvaj za pedijatra`** saving directly into `P3` `checkup_questions`.
4. **Block 4 — Two-Layer Clinical & Maternal Safety Contract (`0 ms` Hard-Stop Wall + Validator):**
   - **Layer 1 (`RedFlagFastPath`, `0 ms` On-Device, `0` Outbound Bytes):** Contextual, unit-aware Serbian (`sr-Latn` diacritic-folded) + English matcher blocking AI on infant emergencies (age-aware fever `>= 38.0°C` `<3m` / `>= 39.0°C` older, rejecting false positives like `spavala 38 min` / `popila 40 ml`, breathing retractions/apnea/cyanosis, lethargy/unresponsive, dehydration/no wet diapers, projectile/green bile vomiting, blood in stool, head fall — ignoring `pala cucla`, choking/seizure, and all medication/dosing questions like `brufen`/`paracetamol`/`mg`/`ml`). Immediately displays `RedFlagEscalationView` with `primaryText` (`>= 7:1` WCAG AAA contrast in Night v3), 1-tap `194` / `112` / `Halo Beba` / user-saved `pediatricianPhone`.
   - **Dedicated Acute Maternal Crisis Path:** Matches maternal distress / overwhelm / intrusive-harm signals (`ne mogu više`, `hoću da je bacim`, `plašim se da ću joj nauditi`, `can't stop crying`, `want to hurt`) -> blocks AI (`0` bytes) and opens a calm, non-judgmental card offering the `B5` 10-minute bare-crib reset timer + Serbia national helpline **`0800 309 309`** (`112` / regional crisis line in `en`).
   - **Layer 2 (`ResponseSafetyValidator` + Offline Fail-Safe):** Strict JSON decode + `lint-copy.py` runtime rule subset (rejecting medication names, `mg`/`ml` dosing, diagnostic claims, gendered baby forms, streaks/targets, Cyrillic or Ijekavica leaks in `sr-Latn`). Any invalid output, `6.0 s` timeout, network outage, or rate-limit cap smoothly falls back via `OfflineTopicMatcher` to the closest pediatrician-signed `B2` offline card with a calm status note.
5. **Block 5 — Stateless Cloudflare Worker API Contract (`cloud/calm-worker/`):**
   - **Zero Storage Guarantee:** Zero D1/R2/KV prompt storage, zero prompt/transcript/audio/IP `console.log`, and zero provider training (`Gemini` paid Zero-Data-Retention + `OpenAI` ZDR failover + Cloudflare Workers AI `Zero Data Retention: Yes`).
   - **Endpoints & `DeviceGuardDO` Durable Object:**
     1. `GET /v1/challenge` -> `32`-byte single-use nonce (`5 min` TTL).
     2. `POST /v1/attest` -> Verifies Apple App Attest CBOR attestation certificate chain + challenge, stores `{ publicKeyJwk, signCount }` in `DeviceGuardDO` keyed by `SHA256(keyId)` (`31-day` sliding TTL). Client persists `keyId` in `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` Keychain; `401 key_unknown` triggers transparent silent re-attestation.
     3. `POST /v1/transcribe` -> Requires valid App Attest assertion + StoreKit 2 signed JWS (`PURCHASED` / `FAMILY_SHARED` / `Sandbox`), enforces `30/day · 150/mo` atomic `DeviceGuardDO` quota, calls `@cf/openai/whisper-large-v3-turbo` (`sr` language hint), returns `{ "transcript": String }` (`max 140 chars`).
     4. `POST /v1/calm-check` -> Requires App Attest assertion + StoreKit 2 JWS (verifying Apple Root CA chain; `Sandbox` environment bypasses `ALLOWED_REGIONS` so US/Ireland Apple Reviewers and TestFlight testers never hit geo-blocks), enforces `15/day · 100/mo` atomic quota + `DAILY_GLOBAL_CALL_CAP` + `KILL_SWITCH`, calls **Google Gemini 2.5 Flash** (`3.5 s` timeout) with automatic failover to **OpenAI GPT-4.1-mini** (`2.2 s` timeout) via `env.PRIMARY_PROVIDER` / `env.FALLBACK_PROVIDER`.
6. **Block 6 — Strict 3-Part JSON Response Schema & Serbian Ekavica Contract:**
   - Worker enforces `response_mime_type = "application/json"` returning strictly:
     ```json
     {
       "schema_version": 1,
       "locale": "sr-Latn",
       "most_common_now": "2-3 calm, non-clinical, gender-neutral sentences referencing BabyContextSnapshot facts.",
       "calm_steps_now": ["Step 1 (<=140 chars)", "Step 2 (<=140 chars)", "Step 3 (<=140 chars)"],
       "when_to_call_pediatrician": ["Specific red-flag threshold 1", "Specific red-flag threshold 2"],
       "suggested_offline_topic_id": "cluster_feeding_evening",
       "disclaimer_key": "calm_companion_non_medical_note"
     }
     ```
   - System prompt enforces strict `sr-Latn` Ekavica (zero Cyrillic, zero Ijekavica, zero gendered `"dečak"`/`"devojčica"`/`"sin"`/`"ćerka"`), zero medication names/dosing, zero diagnosis, zero sleep-training/schedule pressure, and explicit reference to sparse/partial 24h logs when `is_partial_24h == true`.
7. **Block 7 — Monetization, Consent (`5.1.2(i)`), Privacy Label Split, Quotas & `OSLog`:**
   - **Entitlements:** `FreeCore` forever receives all `24` offline pediatrician-signed `B2` cards + `0 ms` Hard-Stop Wall (`0` outbound bytes, cloud mic hidden). `ProFeature.calmAICompanion` unlocks live AI + zero-beep voice inside the existing one-time Family-Shareable `Mali Ritam Pro` unlock at **`€0` extra charge** (`0` recurring subscription).
   - **App Review `5.1.2(i)` Consent & Privacy Split:** First Pro live-AI tap displays a calm one-time consent sheet naming Cloudflare (proxy & Serbian Whisper) + Google Gemini / OpenAI (response generation), what *is* sent (`~175`-token anonymous summary) and what is *never* sent, revocable anytime in `Podešavanja`. `LittleRhythmApp/PrivacyInfo.xcprivacy` transitions transparently in `v1.2.0` to `"Data Not Linked to You"` (user content + coarse anonymized routine summary strictly for opt-in feature delivery; zero tracking), while `LittleRhythmWidgets/PrivacyInfo.xcprivacy` remains strictly zero-collection.
   - **Invisible Fair-Use Quotas:** `15/day · 100/mo` calm checks and `30/day · 150/mo` voice transcriptions per attested device; hitting the ceiling calmly transitions to `B2` offline cards with zero upgrade-nag popups.
8. **Block 8 — Verification Matrix & Mandatory Pre-Public `v1.2.0` Launch Gate:**
   - **Automated Linux/Worker Tests:** `>= 40` red-flag & false-positive unit cases (`38,2` vs. `spavala 38 min`, `popila 40 ml`, `plač je gori`, `pala cucla`, acute maternal crisis), `CalmInputScrubber` Serbian declension + twins tests, `CalmContextBuilder` 5-clue & `vs_7d_baseline` (`< 4d` / `QuietMode` / `away_windows`) determinism tests, `ResponseSafetyValidator` fuzz tests, and Worker Vitest suite covering App Attest replay/401 re-attest, StoreKit 2 `PURCHASED`/`FAMILY_SHARED`/`Sandbox` verification, failover timing, and quota atomicity.
   - **Hard Pre-Public Gate (Before `v1.2.0` App Store Release):** (a) `30`-scenario real-output audit signed off by Pediatrician + *Patronažna sestra* + Serbian Lektor; (b) bilingual Privacy Policy & App Store Connect Privacy Nutrition Label updated to `"Data Not Linked to You"`; (c) EU/Serbian DPA & `GDPR` ZDR verification on Cloudflare + Google Cloud / OpenAI paid tiers.

#### `FEAT-120-B3` — "Gentle Science Cards for Family" (`Rank #6 · FreeCore`)
- **Targets & Budget:** `RhythmContent/FamilyScienceCatalog.swift` (`<= 260` lines) + `FamilyScienceCardRenderer.swift` (`<= 240` lines).
- **Scope:** Initial 8 bilingual (`sr-Latn` + `en`) cards (*Water/herbal tea `<6m`*, *Overbundling & `promaja`*, *`Široki povoj` orthopedic evidence*, *Bare crib safe sleep*, *Holding cannot spoil a newborn*, *Rice cereal in bottles*, *3-month soft-breast supply regulation*, *Contact naps*). Exports high-DPI PNG via on-device `ImageRenderer` + plain-text `ShareLink` fallback for Viber/WhatsApp.

#### `FEAT-120-B4-P7a` — Mother's Quiet Corner (`Mamin mirni kutak`, `B4`) & Quick-Memo Chips (`P7a`) (`Ranks #13, #15 · FreeCore`)
- **Schema & Privacy Vault Contract (`v4 -> v5`):** Adds `mom_comfort_entries` (`id`, `occurred_at_utc`, `comfort_tags_json`, `private_note <= 160 chars`, `deleted_at_utc`). **Compiler- & test-isolated inside the local Privacy Vault:** physically excluded from `Za smenu`, `Za pregled`/PDF, `Razglednica`, `CSV`, `WidgetProjection`, Live Activities, `v1.1` CloudKit `CKShare`, `v1.2` Pro Calm AI payloads, and `v2.0` sitter sync. Zero streaks, zero calorie/weight fields, plus 1-tap `ShareLink` *"Pošalji tihi signal"* text template. `P7a` adds `quickMemoChips: [String]` (`<= 8` items, `<= 24` chars each) to `UserPreferences` populating `events.note`.

#### `FEAT-120-MASCOT-STATES` & `FEAT-120-SMENA-FLIP` — Daytime Hedgehog Tap Reaction & Optional Shift-Handoff Flip (`ADR-026` + `ADR-027` · `100% FreeCore`)
- **`FEAT-120-MASCOT-STATES`:** Adds zero-SDK `morningStretch` and `tuckedLeaf` states (`<= 2.0 MB` total PNG cap) plus a redesigned **daytime-only (`07:00–21:00`) silent hedgehog tap ear-twitch/sigh** (`1.0 -> 1.03 -> 1.0` + soft `NurseryHaptics` double pulse) on onboarding, empty, and waiting surfaces only (**zero 3 a.m. Night Lantern glow** and **zero active `Početna` placement** once entries exist).
- **`FEAT-120-SMENA-FLIP` (Optional):** Subtle `300 ms` Y-axis `.rotation3DEffect` corner flip from today's summary header into `Za smenu` (instant `.opacity` under `Reduce Motion`; never replaces explicit `Za smenu` navigation).

---

### Wave 3 (`v1.3.0`): Months 5–18 Lifecycle & Optional `watchOS` Expansion

#### `FEAT-130-B8` — Temporary Extra Comfort & Observation Mode (`"Pojačano praćenje i udobnost"`) (`Rank #12 · FreeCore`)
- **App Review `1.4.1` & `5.1.3(ii)` Contract (`v5 -> v6`):** Opt-in 48–72h banner mode adding factual `temperature_logs` (`temp_celsius REAL`, `measurement_site TEXT` [`axillary`/`rectal`/`tympanic`], `note`) alongside existing wet-diaper/fluid counts and `Dnevna nega` personal note caregiver timestamps. **Strictly zero dosing math, zero `mg/ml` fields, zero medication schedules, zero alarms, zero severity color-grading, and physically excluded from CloudKit `CKShare` and `v1.2` Pro Calm AI payloads.**

#### `FEAT-130-B7` — Calm First Foods & Top-9 Allergen Ladder (`Rank #14 · Core FreeCore + `allergistPDF` Pro`)
- **Schema & Safety Contract (`v5 -> v6`):** Adds `food_exposures` (`food_key`, `allergen_category NULL`, `occurred_at_utc`, `reaction_flag INT`, `reaction_note <= 160 chars`). Logging `reaction_flag = 1` activates a deterministic **Hard Reaction Exclusion Lock** suppressing that food from routine quick-pick lists and displaying a neutral *"Zabeležena reakcija — konsultuj pedijatra"* badge. Core ledger free forever; 1-Page Allergist Summary PDF gated by `ProFeature.allergistPDF`; entire `food_exposures` table physically excluded from `CKShare` (`Guideline 5.1.3(ii)`) and `v1.2` Pro Calm AI payloads.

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
4. **`JSONBackupCodec` Forward/Backward Safety:** `v1.1` (`schemaVersion = 3`) and `v1.3` (`schemaVersion = 4`) decoders must losslessly import `schemaVersion = 2` (`.mrbak` / `.json`) backups using empty-array defaults for newer optional collections, while still enforcing `BackupCrypto.maxInputBytes = 25 MB`. Starting in `v1.2.0` (`ADR-028`), `UserPreferences.strippedForBackup()` MUST clear device-local `calmAIConsentAcceptedAtUtc` and `pediatricianPhone` before serialization so restored devices re-confirm consent explicitly.
5. **Drift Gate Enforcement:** Per `scripts/check-docs-drift.py`, any PR modifying `SQLiteEventStore*.swift` DDL fails CI unless accompanied by updates to [../DECISIONS.md](../DECISIONS.md) and [../ARCHITECTURE.md](../ARCHITECTURE.md).

---

## 7. Nine-Surface Privacy Vault & Guideline `5.1.3(ii)` / `5.1.2(i)` Exclusion Matrix

Every repository snapshot builder, sync adapter, and `v1.2.0` Calm AI context builder MUST enforce this exact visibility matrix (verified by automated unit tests per module):

| Data Domain | Primary SQLite (`0o700` Class A) | Encrypted `.mrbak` Backup | `Za smenu` & `Razglednica` | `Za pregled` & Checkup PDF | `WidgetProjection.json` (Class C) | Lock Screen Live Activity | `v1.1` CloudKit `CKShare` (`5.1.3(ii)`) | `v1.2` Pro Calm AI Cloud Payload (`5.1.2(i)`) | `v2.0` `PiyoSup` Sitter Code |
|---|---|---|---|---|---|---|---|---|---|
| **Routine Feed / Diaper / Sleep / Tummy** | Yes | Yes | 24h Factual (No Private Notes) | Yes | Timestamps + L/R + Active Start ONLY | Neutral Timer Text ONLY | **Timestamps & Routine Enums ONLY** | **Aggregated ~175-Token `BabyContextSnapshot` ONLY** *(No Names, DOB, Raw Timestamps, or Notes)* | Routine Read/Write |
| **`Dnevna nega` (`care_items` / `care_entries`)** | Yes | Yes | **NEVER** | **NEVER** | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **NEVER** | **STRIPPED** |
| **`Mamin mirni kutak` (`B4`)** | Yes | Opt-In Toggle | **NEVER** | **NEVER** | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **NEVER** | **STRIPPED** |
| **Ask-Pediatrician Questions (`P3`)** | Yes | Yes | **NEVER** | **YES** (Dedicated Section) | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **NEVER** *(1-Way Local Save From Card Only)* | **STRIPPED** |
| **Temperature / Comfort Logs (`B8`)** | Yes | Yes | **NEVER** | **YES** (When Selected) | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **NEVER** | **STRIPPED** |
| **Foods & Allergen Reaction Lock (`B7`)** | Yes | Yes | Reaction Warning Badge Only (Opt-In) | **YES** (+ `allergistPDF`) | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **NEVER** | Safety Lock Read-Only |
| **Pumping & Milk Stash Batches (`P4`)** | Yes | Yes | Optional FIFO Thaw Note | Optional Summary | **NEVER** | **NEVER** | Routine Volumes Only (Opt-In) | **NEVER** | Optional Thaw View |

---

## 8. Zero-PII `OSLog` & `MetricKit` Observability Contract

All `v1.1`–`v2.0` modules must log exclusively through `DiagnosticsManager` (`subsystem = "com.kljaja.littlerhythm"`) under strict zero-PII rules:

1. **Approved `DiagnosticCategory` Values:** `storage`, `migration`, `timers`, `backup`, `importer`, `widgets`, `liveActivity`, `intents`, `pdfRenderer`, `entitlements`, `cloudKitSync`, `calmCompanion`, `voiceTranscription`, `watchSync`, `lifecycle`.
2. **Permitted `privacy: .public` Tokens:** Static operation identifiers (`op=repeat_last_feed`, `op=trim_forgotten_timer`, `op=render_checkup_pdf`, `op=replay_intent_spool`, `op=calm_check_fallback_offline`, `op=calm_red_flag_local_stop`, `op=calm_re_attest`), SQLite schema integers (`from_v=3 to_v=4`), and structural `NSError.domain` / `code` / HTTP status codes.
3. **Strictly Forbidden in Any Log Call (Even as `.private`):**
   - Free-text notes, `P3` pediatrician questions, `P7a` quick-memo labels, or `P8` household notes.
   - `B2` / `FEAT-120-AI` search queries, viewed article IDs, raw or scrubbed user worry strings, voice audio bytes, Whisper transcripts, AI JSON responses, `BabyContextSnapshot` payloads, StoreKit JWS tokens, or App Attest keys/challenges.
   - `B4` maternal comfort tags, private notes, or partner signal usage.
   - `B7` food/allergen names or reaction descriptions.
   - `B8` body temperature values or measurement sites.
   - Baby nicknames, birth dates, raw timestamps, feeding volumes, or `CKShare` participant identities.
4. **Zero-PII Diagnostic Support Bundle (`Podešavanja`):** May append boolean configuration flags only (`standby_widget_enabled`, `quiet_mode_active`, `logical_day_start_hour`, `pro_unlocked`, `calm_ai_opted_in`), preserving the guarantee: *"Ovaj izveštaj ne sadrži nikakve podatke o bebi, mami ni zabeležene unose."*
