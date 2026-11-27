# 08 — Post-v1.0 Maternal UX Feature Rationing, 4-Wave Roadmap & Engineering Specifications

**Status:** Approved Product & Software Architecture Specification (`ADR-023`, Harmonized with `ADR-022`, Extended by `ADR-026` & `ADR-027` — Nov 2026)  
**Target Platform:** Native iOS 17.0+ (`@available(iOS 18.0, *)` / `iOS 26` progressive extensions; Swift 6 strict concurrency)  
**Scope:** **`v1.1.0` through `v2.0.0+`** — see [`../../docs/design/2026-11-26-next-gen-craft-and-lifecycle-roadmap.md`](../../docs/design/2026-11-26-next-gen-craft-and-lifecycle-roadmap.md) (`ADR-026`) for the shipped zero-DDL Pre-Build-#1 `CRAFT-006`..`009` forgiveness wave (`v1.0.0`, `#58`) and 12 `v1.1`–`v1.4` extensions, and [`../../docs/design/2026-11-27-calm-ai-companion-v120.md`](../../docs/design/2026-11-27-calm-ai-companion-v120.md) (`ADR-027`) for the **`v1.2.0` Unified 24/7 Anytime Log-Aware Calm AI Companion + Silent Voice Transcription (`FEAT-120-AI`)**.  
**Evidence Basis:** Synthesized and rationed from the 146-source Global Maternal UX Deep Research audit + November 2026 Maternal Psychology, Paywall-Rupture & Ambient iOS 17–26 Deep Research audit (CHI 2025/2026, *Gentler Streak*, *Oura/Vitra*, *Tiimo*, *Flighty*, *Piyolog*, *BabyTime*) cross-checked against our live `LittleRhythmCore` / `LittleRhythmApp` codebase and `ADR-001`..`ADR-027` invariants.

---

## 1. Rationing Principles & Alignment With `v1.0.0` Schema Lock, `ADR-022`, `ADR-026` & `ADR-027`

1. **`v1.0.0` Zero-DDL Schema Lock (`SQLite v3`, `Backup v2`):** Zero schema migrations touch `v1.0.0`. Pre-Build-#1 `v1.0.0` scope concluded with `ADR-024` (`#31–#47`), `ADR-025` (`CRAFT-001`..`005`, `#49–#56`), and `ADR-026` Chapter 1 (`CRAFT-006`..`009`, `#58`), followed by the `4–6 Week` free TestFlight + Serbia launch window.
2. **Codebase Truth Over Generic Recommendations:**
   - **Already Shipped on `main` (`v1.0.0`):** Universal 8-second 1-tap Undo (`UndoBannerState` / floating `UndoToastHost`), 6 authenticated Siri & Action Button `AppIntents` (`LittleRhythmShortcuts.swift`), compiler-isolated `RhythmSharedBridge` (`WidgetProjectionStore`), 5-item Blumberg sleep decoder (`ScienceCatalog`), monotonic active timers (`ADR-021`, SQLite `v3`), WAL-safe pre-migration snapshots (`ADR-020`), and `< 20 min` zero-popup timer resume + `MagneticBackfillScrubber` (`ADR-026`). Specifications below extend—never duplicate—these primitives.
   - **Hardware & OS Security Physics (`ADR-004`, `ADR-017`, `ADR-022`):** Primary SQLite stays in private Application Support (`0o700`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Locked nightstand taps (`LiveActivityIntent`, Siri, Action Button, `iOS 18+` Control Center) write only structural non-PII operations to `ADR-022`'s Class C (`completeUntilFirstUserAuthentication`) `PendingIntentOps.jsonl` spool when `isProtectedDataAvailable == false`, replaying atomically on unlock.
   - **App Review `1.4.1`, `5.1.2(i)` & `5.1.3(ii)` Armor (`ADR-022`, `ADR-027`):** All post-`v1.0` modules inherit `Age Rating 9+`, Category `Lifestyle` / `Reference`, `Regulated Medical Device = No`, non-clinical `"Dnevna nega"` / `"Daily care notes"` copy (never `"lek"`, `"terapija"`, `"doza"`, or `"dijagnoza"`), **physical exclusion of all private maternal/care/comfort/question vaults from both `v1.1.0` Routine-Only CloudKit `CKShare` and `v1.2.0` Pro Calm AI cloud payloads**, and transparent `v1.2.0` `"Data Not Linked to You"` disclosure + one-time `5.1.2(i)` consent (`v1.0` & `v1.1` stay 100% `"Data Not Collected"`).
3. **Strict Anti-Bloat Cap:** Every minor release caps new scope to **4–6 cohesive engineering cards**, keeps all new/refactored Swift files `<= 300` lines soft / `<= 400` lines hard, and preserves 100% bilingual `sr-Latn` (Ekavica) + `en` parity and WCAG 2.1 contrast verification (`scripts/lint-copy.py`).

---

## 2. Complete 1–20 Worth-Building Ranking & Surgical Rationing Matrix

Every proposal from the Global Maternal UX audit (`P1–P10` Pragmatic Wins and `B1–B10` Breakthrough Concepts) is scored on a **100-point engineering & product rubric**:
- **3 a.m. & Real Maternal Relief (`30`)** · **Strategic Moat & Retention (`25`)** · **Architectural & UX Fit (`20`)** · **Guideline `1.4.1` Non-Medical Safety (`15`)** · **Solo-Founder Engineering ROI (`10`)**

| Rank | Audit ID & Proposal | Score | Rationing Verdict | Target Release | Entitlement (`Free` vs `Pro`) | Surgical Engineering & Product Decision |
|---:|---|---:|---|---|---|---|
| **#1** | **`B1`** · iPhone StandBy Nightstand Companion | **96** | **MUST BUILD** | `v1.1.0` | `FreeCore` | Extends `LatestLedgerWidget` via `RhythmSharedBridge` (`iOS 17.0+`). iOS automatically applies hardware OLED Red Night Mode on a horizontal charger. Adds only sanitized `lastBreastSide` & monotonic active timer anchor to `WidgetProjection.json` (`< 4 KB`, zero PII). |
| **#2** | **`P1`** · 1-Tap & Context-Menu *"Repeat Last Entry"* *(8s Undo already in `v1.0`)* | **94** | **MUST BUILD** | `v1.1.0` | `FreeCore` | Eliminates re-entering identical `120 ml · Formula` feeds 8x/night. **AX5 Rule:** Surface both as an explicit `>= 52 pt` top row in capture sheets AND Home context-menu + VoiceOver custom action (never hidden *only* behind long-press). Zero schema bump. |
| **#3** | **`B2` + `ADR-027`** · Unified 24/7 Calm Companion *(24 Offline Pediatrician Cards + Pro Log-Aware AI & Zero-Beep Voice)* | **95** | **MUST BUILD (UNIFIED)** | `v1.2.0` | Offline 24 Cards & `0 ms` Danger Wall `FreeCore` · Live Log-Aware AI & Voice `ProFeature.calmAICompanion` (`€0` extra charge inside Pro) | Unifies `B2` (24 offline pediatrician-signed cards absorbing `Nauka`'s 5-item Blumberg decoder, `0` outbound bytes for Free users) with `ADR-027`'s Pro single-card Log-Aware Calm AI Companion + zero-beep voice transcription (`15/day · 100/mo` fair-use ceiling, `0 ms` contextual infant + maternal crisis Hard-Stop Wall, stateless Cloudflare Worker + `DeviceGuardDO` + Gemini 2.5 Flash / GPT-4.1-mini). Zero SQLite DDL. |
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

## 3. Permanent `NEVER BUILD` Anti-Feature Registry (9 Confirmed Traps)

Any future PR, spec, or agent proposal introducing any of the following **9 anti-features** must be rejected automatically during `/independent-review`:

1. **Predictive Nap / Wake-Window Countdown Alarms (*SweetSpot* clones)** — Primary driver of tracker-induced postpartum anxiety/OCD and maternal intuition erosion.
2. **Open-Ended Conversational "AI Doctor / Parenting" Chatbots *(Narrowed by `ADR-027`)*** — Multi-turn symptom-interrogation chat threads, clinical diagnosis/dosing, and server-stored prompt histories remain **permanently banned** (`JMIR 2025` postpartum depression correlation & `Guideline 1.4.1` risk). Only the bounded, single-card, red-flag-guarded, zero-storage `v1.2.0` Calm Companion (`FEAT-120-AI`) is authorized under `ADR-027`.
3. **Social Feeds, Public Diaries, or "Mom Matching" Communities** — Unmoderated medical misinformation and child digital-footprint exposure.
4. **"Stormy Leap" Horoscope Countdowns (*Wonder Weeks* clones)** — Unreplicated pseudoscience generating anticipatory dread.
5. **"100 Foods Before 1" Checklists, Streaks & Completion Rings** — Diet-culture guilt and perfectionist compulsion.
6. **Core-Log Hostage Paywalls or Per-Parent Subscriptions** — Core logging, dark mode, offline safety science (`B2`), Siri shortcuts, and raw CSV/JSON/`.mrbak` exports remain free forever.
7. **Medication Dosing Calculators, `mg/ml` Presets, or Missed-Dose Alarms** — Crosses into regulated medical-device liability (`Guideline 1.4.1`).
8. **Rigid Mandatory Clinical Forms or Mandatory Cloud Accounts** — Sparse, partial, 100% offline entries are always first-class.
9. **Algorithmic App-Open Compulsion Popups (`B6b` *"25+ Opens Deliberate Skip Prompt"*) & 7-Day Inactivity Nags (`P9` popup)** — Behavioral surveillance violates Quiet Bedside Notebook trust and risks harming families under pediatric monitoring for newborn jaundice or weight gain.

---

## 4. Four-Wave SemVer Roadmap & `EntitlementProviding` Contract

```mermaid
flowchart LR
    V10["v1.0.0 (BUILD #1 READY)\nSQLite v3 · Backup v2\nData Not Collected\n4-6 wk Free Launch Window"] --> V11["v1.1.0 (Bedside Mastery & Pro)\nSQLite v4 · Backup v3 · Data Not Collected\nStandBy B1 · Repeat P1 · Trim P6a\nAsk-Doctor P3 · Quiet B6a · PURPLE B5\nStoreKit 2 Pro + Routine CKShare + Twins P10a"]
    V11 --> V12["v1.2.0 (Calm AI Companion & Mom Care)\nSQLite v5 · Backup v3 · Data Not Linked to You\nUnified 24/7 Companion (B2 Free + Pro AI/Voice)\nViral Family Science Cards B3\nMamin Mirni Kutak B4 · Quick-Memos P7a"]
    V12 --> V13["v1.3.0 (Months 5-18 & Watch)\nSQLite v6 · Backup v4\nComfort/Temp Mode B8 · Big-9 Allergens B7\nChained Triple-Feed P4 · Optional watchOS P10b"]
    V13 --> V14_20["v1.4.0 Boshi Techo PDF (B10)\n-> v2.0.0 Stage D Scoped Sync (P10c)\n(Hard-Gated: >=12k-15k MAU + d.o.o.)"]
```

### `EntitlementProviding` (`ProFeature`) Evolution (`RhythmDomain/Entitlements.swift`)

Per Product Owner lock (`ADR-022`, `ADR-023`, `ADR-027`), **all 3 a.m. safety tools, the 24-card Offline Panic Decoder + `0 ms` Hard-Stop Wall (`B2`), Family Science Cards (`B3`), Mother's Quiet Corner (`B4`), Grounding/Quiet modes (`B5`, `B6a`), Extra Comfort/Temp core logs (`B8`), and Big-9 Allergen core logs (`B7`) remain `FreeCore` forever**. `Mali Ritam Pro` (`isFamilyShareable = true`, one-time native StoreKit 2 unlock at `$9.99 USD` RS / `€12.99` HR·ME / `€24.99` EU·DACH / `£21.99` UK / `CHF 24–25` CH / `$24.99` US — **no extra subscription**) unlocks high-craft household, export, hardware, and `v1.2.0` Pro Calm AI extensions (`EntitlementProviding` also adds `func activeProJWS() async -> String?` in `v1.2.0` for stateless Worker StoreKit 2 verification):

| `ProFeature` Enum Case | Introduced | Exact Gated Capability (`FreeCore` Baseline Never Locked) |
|---|---|---|
| `routineCloudKitSync` | `v1.1.0` | Opt-in iPhone-to-iPhone `CKShare` for routine Feed/Sleep/Diaper timestamps (`Dnevna nega`, `Mamin mirni kutak`, `P3`/`B7`/`B8` notes physically excluded). |
| `pumpingAndWeightPro` | `v1.1.0` | Pumping supply trend view, Freezer Stash countdown overview & non-percentile Newborn Weight Log (`ADR-022`; basic bottle/breast & `v1.3` chained `episode_id` remain free). |
| `longRangeRhythm` | `v1.1.0` | `30 / 90 / 365`-day Rhythm archive (with `P2` partial-day exclusion & custom day-start; 7-day Rhythm + custom day-start remain free). |
| `checkupPDF` | `v1.1.0` | Printable bilingual 1-Page Pediatrician Visit PDF incorporating open `P3` questions (**1 free sample PDF included**; `P3` question pad & 24h/3d text/CSV remain free). |
| `multiBabyAndHandoffLayouts` | `v1.1.0` | Multi-Baby switcher + `P10a` Side-by-Side Twin Bar + custom `Tata`/`Baka`/`Dadilja` handoff templates (`P8` Milk Safety Box + 1 household note remain free; created babies never locked on refund). |
| `extraCraftThemes` | `v1.1.0` | `P6b` WCAG-verified *Warm Candlelight Amber* bedside palette + alternate paper/ink themes & app icons (`#F7F4EF` Day & `#121817` Night remain free). |
| `calmAICompanion` | `v1.2.0` | **Anytime 24/7 Log-Aware Calm AI Companion + Zero-Beep Voice Transcription (`ADR-027`)** included at `€0` extra charge inside one-time `Mali Ritam Pro` (`15/day · 100/mo` checks, `30/day · 150/mo` voice clips; seamless offline fallback). **All 24 offline pediatrician-signed cards (`B2`) & `0 ms` danger wall stay `FreeCore` forever with `0` outbound bytes.** |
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

#### `FEAT-110-P6` — Forgotten Timer Gentle Trim (`P6a · FreeCore`) & Warm Candlelight Amber Palette (`P6b · Pro`)
- **Targets & Budget:** `RhythmDomain` (`TimerTrimAdvisor.swift` `<= 120` lines) + `LittleRhythmApp/Views/TrimTimerSheet.swift` (`<= 220` lines) + `LittleRhythmApp/Design/NurseryTheme+CraftPalettes.swift` (`<= 180` lines).
- **UX, Copy & WCAG Contract:**
  - **`P6a`:** Purely in-app banner when active feed `> 45 min` or active sleep `> 14 h` (**zero background push notifications/alarms**). Offers 1-tap `Skrati na 15 / 20 / 30 min` or custom end-time picker before committing to SQLite.
  - **`P6b`:** Warm Candlelight Amber Night theme (`background #14100E`, `surface #1C1613`, `primaryText #F3E5D5`, `secondaryText #C8B29B`, `accent #F0B87A`, decorative `1 pt` hairline `border #3A2E28`, interactive/chart `activeBorder #7D6759` at `3.45:1` on `#1C1613`) — **every text pair verified `>= 7.0:1` and interactive/chart non-text token `>= 3.2:1` inside `scripts/lint-copy.py`**.
- **Verification:** Monotonic-clock trim boundary tests (`ADR-021`) + Tier 1 `lint-copy.py` contrast expansion (`36 -> 54` pairs).

#### `FEAT-110-P3` — "Ask Pediatrician / Patronažna" 3 a.m. Pad (`Rank #5 · Pad FreeCore + Checkup PDF Pro`)
- **Targets & Budget:** `RhythmDomain` (`CheckupQuestion.swift`), `RhythmStorage` (`SQLiteEventStore+Questions.swift` `<= 240` lines), `LittleRhythmApp/Views/CheckupQuestionsSection.swift` (`<= 240` lines), `PDFCheckupRenderer.swift` (`<= 280` lines).
- **Schema & Privacy Contract:** SQLite `v3 -> v4` table `checkup_questions` (`id`, `baby_id`, `question_text <= 280 chars`, `linked_event_id NULL`, `is_resolved`, `created_at_utc`, `updated_at_utc`, `deleted_at_utc`). **Physically excluded from `Za smenu`, `Razglednica`, `WidgetProjection`, and `v1.1` CloudKit `CKShare`**; included in `Za pregled` and `Za pregled Pro` 1-Page PDF (including the 1 free sample PDF).
- **Verification:** `SQLiteV3ToV4MigrationTests` (verifying `pre-v3.bak` snapshot creation per `ADR-020`), `CKShare` exclusion test, and `AX5` audit.

#### `FEAT-110-B6a-B5-P9` — Calm Controls Bundle: Rough Night Quiet Mode (`B6a`), PURPLE Crying Grounding (`B5`), & Category Visibility (`P9`) (`Ranks #7, #9, #10 · FreeCore`)
- **Targets & Budget:** `UserPreferences` JSON extension (`quietModeUntilUtc: Date?`, `showFeedOnHome: Bool = true`, `showDiaperOnHome: Bool = true` — backward-compatible `decodeIfPresent`, zero table DDL) + `CryingSpellGroundingSheet.swift` (`<= 240` lines).
- **Clinical & Safety Contract:**
  - **`B6a`:** Parent-initiated 24h/48h toggle hiding `Ritam` charts and summary counts while keeping 2-tap capture live (`"Brojevi su pauzirani danas"`). **Zero app-open counting (`B6b` banned).**
  - **`B5`:** Ultra-dark `#121817` grounding sheet with non-diagnostic PURPLE crying reassurance, local monotonic 10-minute safe bare-crib reset countdown, and `CoreHaptics` slow breathing (auto-falls back to calm visual opacity steps when `accessibilityReduceMotion` is on).
  - **`P9`:** Explicit toggles in `Podešavanja` (**zero 7-day inactivity popups**).

#### `FEAT-110-P2-P8-P5-P10a` — Logical Day-Start (`P2`), Milk Safety & Handoff Templates (`P8`), `iOS 18+` ControlWidget (`P5`), & Twin Split-Bar (`P10a`)
- **`P2` (`RhythmEngine`):** Adds `logicalDayStartHour: Int = 0` (`0..12`, e.g., `6` or `7`) to `UserPreferences` for daily bar grouping and excludes partial `today` from `30/90/365d` averages; requires `Europe/Belgrade` & `America/New_York` `23h`/`25h` DST tests.
- **`P8` (`Za smenu`):** Static WHO/CDC/Halo Beba Expressed Milk Safety card + 1 free household note in `Za smenu`; multi-role `handoff_templates` (`Tata`, `Baka`, `Dadilja`) in `Pro` (`v3 -> v4`).
- **`P5` (`LittleRhythmWidgets` + `LittleRhythmApp`):** `@available(iOS 18.0, *)` `ControlWidget` buttons bound to dual-targeted `AppIntent` types compiled into `LittleRhythmApp` so execution runs inside the main app process (not the widget sandbox), routing locked-phone invocations cleanly through `ADR-022`'s Class C `PendingIntentOps.jsonl` spool.
- **`P10a` (`Multi-Baby Pro`):** Simultaneous 2-baby header pill bar (`<= 2` taps to switch or log, distinct accessible shape + color token) + 1-tap `Premesti unos na drugu bebu` in `EventEditSheet`.

---

### Wave 2 (`v1.2.0`): Midnight Science Moat, Unified 24/7 Calm AI Companion & Mother's Care (`ADR-027`)

#### `FEAT-120-AI` (Unifying `B2`) — Anytime Log-Aware Calm AI Companion, Zero-Beep Voice Transcription & 24-Card Offline Panic Decoder (`Rank #3 · Offline 24 Cards FreeCore + Live AI/Voice ProFeature.calmAICompanion`)

> **Canonical Blueprint:** [`../../docs/design/2026-11-27-calm-ai-companion-v120.md`](../../docs/design/2026-11-27-calm-ai-companion-v120.md) · **Normative ADR:** `ADR-027` (`Founder Decision #11` — Approach A Lean Single-Worker Blueprint, `4` atomic PRs `COMP-120-1` .. `COMP-120-4`, zero SQLite DDL changes, zero third-party iOS SDKs).

1. **Block 1 — Targets, Modules & File-Size Budget (`ADR-018`, Approach A):**
   - `RhythmDomain` (`COMP-120-1`, zero `SQLite3`): `CalmContextBuilder.swift`, `CalmInputScrubber.swift`, `RedFlagFastPath.swift`, `ResponseSafetyValidator.swift`, `OfflineTopicMatcher.swift`, `CompanionReasoningEngine.swift`, `EntitlementProviding.activeProJWS()` + `ProFeature.calmAICompanion`, and `UserPreferences` (`calmAIConsentAcceptedAtUtc`, `pediatricianPhone` — `decodeIfPresent`, **both stripped in `strippedForBackup()`**).
   - `RhythmContent` (`COMP-120-1`): Unified 24-card `PanicDecoderCatalog` (`B2`, 4 topic files `<= 260` lines each: *Breathing & Sleep*, *Feeding & Spit-Up*, *Diapers & Fever*, *Solids & Maternal Recovery*, absorbing `Nauka`'s legacy 5-item Blumberg decoder).
   - `cloud/calm-companion-worker/` (`COMP-120-2`, `~450` LOC TypeScript + `DeviceGuardDO` Durable Object + `vitest` contract suite + Mac-free GitHub Actions deploy `.github/workflows/deploy-calm-worker.yml`).
   - `LittleRhythmApp/Services/` (`COMP-120-3`, `<= 300` LOC/file): `CalmCompanionClient.swift` (`URLSession`, `6.0 s` timeout, `401 key_unknown` auto-re-attest), `AppAttestTokenProvider.swift` (`DCAppAttestService` + `ThisDeviceOnly` Keychain wiped on `eraseAllData()`), `SilentVoiceTranscriber.swift`, per-config `appattest-environment` & Worker URLs in `Config/*.xcconfig`, `#if !RELEASE` mock stubs (audited out of Release), and split `LittleRhythmWidgets/PrivacyInfo.xcprivacy` (zero-collection) vs. `LittleRhythmApp/PrivacyInfo.xcprivacy` (`"Data Not Linked to You"`).
   - `LittleRhythmApp/Views/Companion/` (`COMP-120-4`, `<= 300` LOC/file): `CalmCompanionSheet.swift`, `CalmAnswerCardView.swift`, `RedFlagEscalationView.swift`, `CalmAIConsentSheet.swift`, `Nauka` top integration, and quiet `Početna` below-the-fold hairline doorway.
2. **Block 2 — Anonymized `BabyContextSnapshot` (~175 Tokens), 5-Clue Pattern Pack, Privacy Vault Boundary & Scrubber:**
   - Emits strictly anonymous numeric/enum routine facts: `schema_version: 1`, `locale` (`"sr-Latn" | "en"`), `time_of_day` (`"morning" | "afternoon" | "evening" | "night"`), `local_hour_bucket`, `baby_age_weeks` (`0..104 | null`) + `developmental_stage` (when `birthDateIso == nil` & `manualStage != nil`), `feeding_mode`, `quiet_mode_active` (when `B6a` active, nulls 24h & pattern numeric fields so paused totals never echo), `active_timers` (`ADR-021` monotonic `sleep_running_min` / `feed_running_min` / `feed_active_side`), `last_feed` (honoring `feedTimestampAnchor` `.start`/`.end`), `last_sleep`, `last_diaper`, rolling `now - 24h` `summary_24h` (emitting `null` + `sparse_flags: ["diapers_not_logged", ...]` instead of fake `0`s), `recent_pattern` (**5-clue pack:** `feeds_last_3h`, `short_naps_today_count`, `longest_sleep_stretch_24h_min`, `hours_since_last_dirty_diaper` only when dirty diapers are logged in last 14d, and own-baby-only neutral `vs_7d_baseline` enums emitted strictly when `>= 4` non-away logged days exist and Quiet Mode is off), `situation_chip_id`, and scrubbed `question_text` (`<= 140` chars).
   - `CalmInputScrubber` strips **all** stored `[BabyProfile]` nicknames (including 3-char Serbian names `Ana`/`Mia`/`Lea`/`Vuk`/`Lav`/`Iva` with word-boundary declensions + stop-list), legacy `optionalBabyNickname`, `optionalCaregiverName`, emails, phones (`>= 7` digits), URLs, and 13-digit JMBG immediately upon transcription and again prior to `/v1/calm-check`.
   - **Physically Excluded Forever:** Baby nicknames, exact birth dates, caregiver names, `events.note`, `Dnevna nega`, `Mamin mirni kutak` (`B4`), `checkup_questions` (`P3`), `temperature_logs` (`B8`), `food_exposures` (`B7`), raw audio files, and Apple ID / email.
3. **Block 3 — Zero-Beep Voice Transcription, `0 ms` Wait Choreography & 24/7 One-Handed UX (`AX5` / `Reduce Motion` / VoiceOver):**
   - **White-Noise-Safe Silent Mic & Deliberate `Pitaj` Submit:** Tap-to-start / tap-to-stop button (`>= 52 pt`, placed in the top input bar above chips so `AX5` never pushes it off-screen; waits for VoiceOver announcement completion; completely hidden for Free and `[Stay Offline Only]` users). Uses `AVAudioSession` `.playAndRecord`, mode `.default` (whisper AGC), options `[.defaultToSpeaker, .mixWithOthers]` (preserves nursery room white noise!), `setAllowHapticsAndSystemSoundsDuringRecording(true)` + `NurseryHaptics` recovery (Nightstand-clamped haptic tap, **zero audio chimes**), hard `20 s` cap, ephemeral RAM-only buffer (`<= 350 KB` mono 16 kHz AAC/M4A) zeroed immediately. **Voice never auto-submits** — after transcription & local name scrubbing populate the editable box, Mom explicitly taps the highlighted `>= 52 pt` `Pitaj` (`Ask`) button.
   - **Routing:** `en` uses Apple native on-device `Speech` (`SpeechAnalyzer`/`SpeechTranscriber` on iOS 26+ else `SFSpeechRecognizer` `requiresOnDeviceRecognition = true`, falling back to Worker Whisper only if unavailable and consented). `sr-Latn` routes to Worker `POST /v1/transcribe` (`@cf/openai/whisper-large-v3-turbo`, `Zero Data Retention: Yes`, `$0.0005/min`, `8.0 s` timeout -> calm inline retry + typing focus on failure; on-device Cyrillic -> `sr-Latn` transliteration + `CalmInputScrubber` before display).
   - **`0 ms` Instant Wait Choreography & Single-Card UX:** Smart-sorted situation chips (collapsing to top 3 + `"Sva 24 pitanja"` at `AX` sizes). On chip or `Pitaj` tap (non-red-flag), **immediately render the live Transparency Pill at `0 ms`** (*"Čitam ritam: 5 ned · 3. podoj u 3h..."*, respecting `B6a` Quiet Mode) above our existing **`MascotView`** (`.sleeping` `21:00–07:00`, `.reading` `07:00–21:00`, `.accessibilityHidden(true)`, static under `Reduce Motion`, zero new assets) + matte placeholder bars — zero word-by-word streaming so `ResponseSafetyValidator` checks the entire JSON card before smoothly crossfading (`0.28 s`) into the single 3-part card + tappable Transparency Pill + 1-tap `Sačuvaj za pedijatra` (`P3` write + `UndoToastHost`) + `Novo pitanje` reset.
4. **Block 4 — Two-Layer Clinical Safety Shield (`0 ms` Contextual Hard-Stop Wall + `ResponseSafetyValidator`):**
   - **Layer A (`0 ms`, runs on `Pitaj` tap so Mom can fix misheard Whisper words):** Contextual, unit-aware bilingual rules (zero false triggers on `"popila 40 ml"`, `"spavala 38 min"`, `"plač je gori"`, `"pala cucla"`, `"soba je vruća"`, `"temporary"`) block AI completely (`0` bytes sent) on: infant fever `>= 38.0 °C` / `38,0` (`100.4 °F+`) or newborn hypothermia `< 36.0 °C`, breathing difficulty / choking / cyanosis, limpness / unresponsiveness / seizure / non-blanching petechial rash, projectile vomiting / blood / head injury / ingestion, and all medication dosing questions -> opens `RedFlagEscalationView` (`palette.primaryText` `>= 7:1` contrast, Halo Beba `+381 11 7158 444` / `194` / saved local `pediatricianPhone`). Acute postpartum maternal distress/self-harm phrases route to a dedicated **Calm Maternal Crisis & Bare-Crib Card** (`B5` 10-min safe bare-crib reset + Serbia `0800 309 309` / international crisis note).
   - **Layer B (`ResponseSafetyValidator` + `6.0 s` Fallback):** Validates exact 3-part JSON bounds, zero Cyrillic when `locale == "sr-Latn"`, and zero forbidden clinical/adequacy/sleep-training/gendered terms (synchronized with `scripts/lint-copy.py`). Any offline state, `> 6.0 s` timeout, `429`, `503`, or validator rejection seamlessly shows the matching Pediatrician-Signed `B2` Offline Card (or `OfflineTopicMatcher` top `B2` match / 24-topic picker if submitted chip-less).
5. **Block 5 — Stateless Cloudflare Worker API Contract (`cloud/calm-companion-worker/` + `DeviceGuardDO`):**
   - **Zero Prompt/Diary Storage:** Zero D1/R2/Postgres prompt database; zero request/response body logging.
   - **4 Endpoints:** `GET /v1/challenge` (32-byte nonce, `120 s` TTL), `POST /v1/attest` (CBOR + Apple App Attest Root CA x5c + `appId` verification -> persists `(publicKeyCose, signCount = 0)` keyed by `HMAC_SHA256(SERVER_SALT, keyId)` in strongly consistent `DeviceGuardDO` with 31-day idle alarm cleanup), `POST /v1/transcribe` (App Attest assertion + StoreKit 2 Pro JWS + `30/day · 150/mo` atomic counter -> Workers AI Whisper), and `POST /v1/calm-check` (App Attest assertion + StoreKit 2 Pro JWS + `15/day · 100/mo` atomic counter -> paid Zero-Data-Retention **Gemini 2.5 Flash** `3.5 s` primary with env-var & automatic `2.2 s` in-request failover to paid Zero-Data-Retention **OpenAI GPT-4.1-mini**).
   - **StoreKit 2 JWS & App Review Rules:** Verifies Apple Root CA - G3 x5c chain, `bundleId == "com.kljaja.littlerhythm"`, `productId == "com.kljaja.littlerhythm.pro"`, `revocationDate == nil`; explicitly accepts `PURCHASED`, `FAMILY_SHARED`, and `Sandbox` (with verified `Sandbox` requests bypassing `ALLOWED_REGIONS` so TestFlight & US/IE Apple Reviewers never hit `401`/`503`). Operator env vars: `KILL_SWITCH`, `ALLOWED_REGIONS` (start `"RS,ME,BA,HR"` -> expand `"*"`), `LLM_PROVIDER`, and `DAILY_GLOBAL_CALL_CAP`.
6. **Block 6 — Strict Structured 3-Part JSON Response Schema & Serbian Ekavica (`sr-Latn`) Contract:**
   - Required JSON keys: `schema_version: 1`, `locale` (`"sr-Latn" | "en"`), `matched_b2_topic_id: string`, `most_common_at_this_age` (`40..420` chars), `three_calm_steps` (array of exactly `3` strings, `15..160` chars each), `when_to_call_pediatrician` (`1..3` strings, `15..180` chars each), and `non_medical_note` (non-empty).
   - System prompt enforces strict Serbian **Ekavica in Latin script (`sr-Latn`)** (`č ć š ž đ`, zero Ijekavica/Croatian drift, zero Cyrillic), strictly **gender-neutral baby grammar** (`beba` only), zero diagnosis/dosing/adequacy claims/sleep-training, and truthful handling of `null` / `sparse_flags` / `quiet_mode_active` / own-baby `vs_7d_baseline`.
7. **Block 7 — Entitlement Mapping, `5.1.2(i)` Consent, Privacy Label Split, Rate Limits & Zero-PII Telemetry:**
   - **Free vs. Pro:** All 24 offline `B2` cards + `0 ms` danger wall stay **`FreeCore` forever (`0` outbound bytes)**. Live AI + voice transcription ship under **`ProFeature.calmAICompanion` at `€0` extra charge inside one-time Family-Shareable `Mali Ritam Pro`** (zero subscriptions, zero visible credit counters, zero upgrade prompts `21:00–07:00`). Pluggable `CompanionReasoningEngine` protocol keeps optional `iOS 26+` English `FoundationModels` offload ready for `v1.2.x+`.
   - **Consent & Privacy Manifest:** One-time `CalmAIConsentSheet` (`5.1.2(i)`) naming Cloudflare + Google Gemini/OpenAI and warning not to speak baby's name aloud (revocable in Settings; stripped on backup restore). `LittleRhythmApp/PrivacyInfo.xcprivacy` transitions transparently to `"Data Not Linked to You"` (`Health`, `AudioData`, `OtherUserContent` — `Linked = false`, `Tracking = false`, `AppFunctionality`), while `LittleRhythmWidgets/PrivacyInfo.xcprivacy` stays zero-collection; `scripts/lint-copy.py` updated in lockstep.
   - **Rate Limits & Zero-PII `OSLog`:** Atomic per-device `15/day · 100/mo` calm checks + `30/day · 150/mo` voice clips (31-day idle TTL); `OSLog` categories `calmCompanion` & `voiceTranscription` log structural outcome tokens only — never audio, transcripts, questions, counts, responses, assertions, or JWS.
8. **Block 8 — Verification Matrix & Pre-Public `v1.2.0` Launch Gate:**
   - Automated (`$0` Linux): `COMP-120-1` Swift tests (sparse `null`, 5-clue `recent_pattern` + `>= 4d` own-baby `vs_7d_baseline` gating, `B6a` quiet mode, active timers, 3-char & twin Serbian scrubbing, 50+ red-flag true/false-positive traps, maternal crisis, validator rejection -> `B2` fallback, 9-surface vault exclusion) + `COMP-120-2` `vitest` Worker suite + `lint-copy.py` bilingual/contrast/manifest audit.
   - `BLOCKED (no Mac — iPad/iPhone only)`: Xcode build, `ZERO_LEAKS` audit verifying `#if !RELEASE` mock stubs compile out, Simulator XCUITests.
   - `BLOCKED (needs TestFlight on iPhone)`: White-noise preservation during silent mic capture, Serbian whispered Ekavica accuracy, App Attest + StoreKit 2 JWS (incl. Family Sharing), `0 ms` Transparency Pill + hedgehog crossfade, `6.0 s` airplane-mode fallback.
   - **Pre-Public Gate (Before Opening `ALLOWED_REGIONS` Beyond TestFlight / `RS` Pilot):** Written Pediatrician + *Patronažna sestra* + Lektor sign-off on a **30-scenario bilingual prompt & red-flag audit**, updated `site/{privacy,terms}/index.html` + `PRIVACY_AND_APP_STORE_PACK.md`, and ZZPL/GDPR Art. 28 legal check.

#### `FEAT-120-B3` — "Gentle Science Cards for Family" (`Rank #6 · FreeCore`)
- **Targets & Budget:** `RhythmContent/FamilyScienceCatalog.swift` (`<= 260` lines) + `FamilyScienceCardRenderer.swift` (`<= 240` lines).
- **Scope:** Initial 8 bilingual (`sr-Latn` + `en`) cards (*Water/herbal tea `<6m`*, *Overbundling & `promaja`*, *`Široki povoj` orthopedic evidence*, *Bare crib safe sleep*, *Holding cannot spoil a newborn*, *Rice cereal in bottles*, *3-month soft-breast supply regulation*, *Contact naps*). Exports high-DPI PNG via on-device `ImageRenderer` + plain-text `ShareLink` fallback for Viber/WhatsApp.

#### `FEAT-120-B4-P7a` — Mother's Quiet Corner (`Mamin mirni kutak`, `B4`) & Quick-Memo Chips (`P7a`) (`Ranks #13, #15 · FreeCore`)
- **Schema & Privacy Vault Contract (`v4 -> v5`):** Adds `mom_comfort_entries` (`id`, `occurred_at_utc`, `comfort_tags_json`, `private_note <= 160 chars`, `deleted_at_utc`). **Compiler- & test-isolated inside the local Privacy Vault:** physically excluded from `Za smenu`, `Za pregled`/PDF, `Razglednica`, `CSV`, `WidgetProjection`, Live Activities, `v1.1` CloudKit `CKShare`, `v1.2` Pro Calm AI payloads, and `v2.0` sitter sync. Zero streaks, zero calorie/weight fields, plus 1-tap `ShareLink` *"Pošalji tihi signal"* text template. `P7a` adds `quickMemoChips: [String]` (`<= 8` items, `<= 24` chars each) to `UserPreferences` populating `events.note`.

---

### Wave 3 (`v1.3.0`): Months 5–18 Lifecycle & Optional `watchOS` Expansion

#### `FEAT-130-B8` — Temporary Extra Comfort & Observation Mode (`"Pojačano praćenje i udobnost"`) (`Rank #12 · FreeCore`)
- **App Review `1.4.1` & `5.1.3(ii)` Contract (`v5 -> v6`):** Opt-in 48–72h banner mode adding factual `temperature_logs` (`temp_celsius REAL`, `measurement_site TEXT` [`axillary`/`rectal`/`tympanic`], `note`) alongside existing wet-diaper/fluid counts and `Dnevna nega` personal note caregiver timestamps. **Strictly zero dosing math, zero `mg/ml` fields, zero medication schedules, zero alarms, zero severity color-grading, and physically excluded from CloudKit `CKShare` and `v1.2` Calm AI payloads.**

#### `FEAT-130-B7` — Calm First Foods & Top-9 Allergen Ladder (`Rank #14 · Core FreeCore + `allergistPDF` Pro`)
- **Schema & Safety Contract (`v5 -> v6`):** Adds `food_exposures` (`food_key`, `allergen_category NULL`, `occurred_at_utc`, `reaction_flag INT`, `reaction_note <= 160 chars`). Logging `reaction_flag = 1` activates a deterministic **Hard Reaction Exclusion Lock** suppressing that food from routine quick-pick lists and displaying a neutral *"Zabeležena reakcija — konsultuj pedijatra"* badge. Core ledger free forever; 1-Page Allergist Summary PDF gated by `ProFeature.allergistPDF`; entire `food_exposures` table physically excluded from `CKShare` (`Guideline 5.1.3(ii)`) and `v1.2` Calm AI payloads.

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
4. **`JSONBackupCodec` Forward/Backward Safety:** `v1.1` (`schemaVersion = 3`) and `v1.3` (`schemaVersion = 4`) decoders must losslessly import `schemaVersion = 2` (`.mrbak` / `.json`) backups using empty-array defaults for newer optional collections, while still enforcing `BackupCrypto.maxInputBytes = 25 MB` (stripping `calmAIConsentAcceptedAtUtc` and `pediatricianPhone` in `strippedForBackup()`).
5. **Drift Gate Enforcement:** Per `scripts/check-docs-drift.py`, any PR modifying `SQLiteEventStore*.swift` DDL fails CI unless accompanied by updates to [../DECISIONS.md](../DECISIONS.md) and [../ARCHITECTURE.md](../ARCHITECTURE.md).

---

## 7. Nine-Surface Privacy Vault & Guideline `5.1.3(ii)` / `5.1.2(i)` Exclusion Matrix

Every repository snapshot builder, Calm AI context builder, and sync adapter MUST enforce this exact visibility matrix (verified by automated unit tests per module):

| Data Domain | Primary SQLite (`0o700` Class A) | Encrypted `.mrbak` Backup | `Za smenu` & `Razglednica` | `Za pregled` & Checkup PDF | `WidgetProjection.json` (Class C) | Lock Screen Live Activity | `v1.1` CloudKit `CKShare` (`5.1.3(ii)`) | `v1.2` Pro Calm AI Cloud Payload (`5.1.2(i)`) | `v2.0` `PiyoSup` Sitter Code |
|---|---|---|---|---|---|---|---|---|---|
| **Routine Feed / Diaper / Sleep / Tummy** | Yes | Yes | 24h Factual (No Private Notes) | Yes | Timestamps + L/R + Active Start ONLY | Neutral Timer Text ONLY | **Timestamps & Routine Enums ONLY** | **Anonymized Relative Age/Counts ONLY (No Notes/Names/DOB; Opt-In Pro)** | Routine Read/Write |
| **`Dnevna nega` (`care_items` / `care_entries`)** | Yes | Yes | **NEVER** | **NEVER** | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **PHYSICALLY EXCLUDED** | **STRIPPED** |
| **`Mamin mirni kutak` (`B4`)** | Yes | Opt-In Toggle | **NEVER** | **NEVER** | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **PHYSICALLY EXCLUDED** | **STRIPPED** |
| **Ask-Pediatrician Questions (`P3`)** | Yes | Yes | **NEVER** | **YES** (Dedicated Section) | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **PHYSICALLY EXCLUDED** | **STRIPPED** |
| **Temperature / Comfort Logs (`B8`)** | Yes | Yes | **NEVER** | **YES** (When Selected) | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **PHYSICALLY EXCLUDED** | **STRIPPED** |
| **Foods & Allergen Reaction Lock (`B7`)** | Yes | Yes | Reaction Warning Badge Only (Opt-In) | **YES** (+ `allergistPDF`) | **NEVER** | **NEVER** | **PHYSICALLY EXCLUDED** | **PHYSICALLY EXCLUDED** | Safety Lock Read-Only |
| **Pumping & Milk Stash Batches (`P4`)** | Yes | Yes | Optional FIFO Thaw Note | Optional Summary | **NEVER** | **NEVER** | Routine Volumes Only (Opt-In) | **PHYSICALLY EXCLUDED** | Optional Thaw View |

---

## 8. Zero-PII `OSLog` & `MetricKit` Observability Contract

All `v1.1`–`v2.0` modules must log exclusively through `DiagnosticsManager` (`subsystem = "com.kljaja.littlerhythm"`) under strict zero-PII rules:

1. **Approved `DiagnosticCategory` Values:** `storage`, `migration`, `timers`, `backup`, `importer`, `widgets`, `liveActivity`, `intents`, `pdfRenderer`, `entitlements`, `cloudKitSync`, `watchSync`, `lifecycle`, `calmCompanion`, `voiceTranscription`.
2. **Permitted `privacy: .public` Tokens:** Static operation identifiers (`op=repeat_last_feed`, `op=trim_forgotten_timer`, `op=render_checkup_pdf`, `op=replay_intent_spool`, `op=calm_check_ok`, `op=calm_check_red_flag_block`, `op=calm_check_maternal_crisis`, `op=calm_check_fallback_offline`, `op=calm_check_fallback_validator`, `op=calm_check_rate_limited`, `op=voice_transcribe_on_device`, `op=voice_transcribe_worker_ok`, `op=voice_transcribe_error`), SQLite schema integers (`from_v=3 to_v=4`), and structural HTTP/`NSError.domain`/`code` values.
3. **Strictly Forbidden in Any Log Call (Even as `.private`):**
   - Free-text notes, `P3` pediatrician questions, `P7a` quick-memo labels, or `P8` household notes.
   - `B2` panic-decoder search queries, viewed article IDs, or `FEAT-120-AI` voice audio, transcripts, typed questions, Transparency Pill strings, AI response text, App Attest assertions, or StoreKit JWS payloads.
   - `B4` maternal comfort tags, private notes, or partner signal usage.
   - `B7` food/allergen names or reaction descriptions.
   - `B8` body temperature values or measurement sites.
   - Baby nicknames, birth dates, raw timestamps, feeding volumes, saved pediatrician phone numbers, or `CKShare` participant identities.
4. **Zero-PII Diagnostic Support Bundle (`Podešavanja`):** May append boolean configuration flags only (`standby_widget_enabled`, `quiet_mode_active`, `logical_day_start_hour`, `pro_unlocked`, `calm_ai_opted_in`), preserving the guarantee: *"Ovaj izveštaj ne sadrži nikakve podatke o bebi, mami ni zabeležene unose."*
