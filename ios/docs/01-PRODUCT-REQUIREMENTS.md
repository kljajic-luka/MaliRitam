# 01 — Product Requirements Document (PRD v2)

**Product:** Mali Ritam (`sr-Latn`) / Little Rhythm (`en`)  
**Target Platform:** Native iOS 17.0+ (iPhone primary, portrait-first with full Dynamic Type reflow)  
**Purpose:** A quiet, trustworthy, neuroscience-grounded daily companion for mothers and caregivers from hospital discharge through the first 12 months — effortless at 3 a.m., calm during sparse or interrupted logging, and deeply informative without grading or pressuring the parent.

---

## 1. Product Principles & Non-Negotiables

1. **Zero Friction at 3 a.m.:** First launch reaches Home in **1 tap** (`Počni bez naloga`) with zero account wall, zero mandatory profile form, and zero permission prompts. Core logging (Feed or Diaper) completes in **at most 2 deliberate taps** from Home.
2. **Sparse-First Factual Integrity:** Missing entries never imply nothing happened. Never show fake `0` totals, daily streaks, completion bars, countdown pressure, or clinical pass/fail badges (*"hidratacija potvrđena"*, *"dovoljno sna"*, *"sve je u redu"*).
3. **Science Brings Calm, Not Judgment:** Research-backed developmental neuroscience (Fenton & Wallisch, Blumberg, Spencer, Lampl, AAP, Halo Beba / UNICEF Serbia) lives cleanly in `Nauka` and quiet opt-in contextual cards, explaining *general newborn biology* without diagnosing the user's baby.
4. **Strictly Gender-Neutral Serbian (`sr-Latn` Ekavica) + Full English (`en`):** Never assume baby gender (`dečak`/`devojčica`, `spavao`/`spavala`, `jeo`/`jela`). Every user-facing string across all 4 tabs, sheets, articles, decoder items, and exports ships with complete `sr-Latn` and `en` parity.
5. **Privacy by Architecture (Release 1):** 100% on-device storage, zero tracking/analytics SDKs, `FileProtectionType.complete` on SQLite, explicit opt-in for sharing/widgets/Live Activities, and full user ownership via portable backup and 1-tap erase.

---

## 2. Web-to-iOS Feature Parity & Safety Transformation Matrix

Every valuable capability from the Next.js Web App (`src/`) is intentionally accounted for below:

| Web App Capability (`src/`) | iOS v2 Target Mapping | Deliberate Safety / UX Upgrade on iOS |
|---|---|---|
| **4-Tab Navigation** (`Danas`, `Ritam`, `Nauka`, `Istorija`) | 4 native iOS tabs: **`Početna` · `Ritam` · `Nauka` · `Zapisi`** | Utility sheets (`Za smenu`, `Za pregled`, `Razglednica`, `Podešavanja`) stay clean in navigation chrome / tab sections without overcrowding the tab bar. |
| **Today Hero + 3 Care Rings + 4 Reassurance Status Cards** | **Replaced** by Quiet Bedside Notebook `Poslednji zapisi` ledger + 3 full-width `52 pt` logging actions + optional secondary strip | Eliminates Apple 1.4.1 clinical verdicts, glowing target rings, fake zeros, and wake-window countdowns while keeping last-recorded facts instantly legible at 3 a.m. |
| **Live Sleep Timer + Backfill + Sleep Tags + Note** | `SleepCaptureSheet` + Home active sleep strip + Lock Screen Live Activity | Preserves persistent start-instant timer, `Pre 5/15/30 min`, completed backfill, optional **Sleep Tags** (`Krevetac`, `Naručje`, `Kolica`, `Aktivan san`) and optional short note (max 160 chars). |
| **Live Dual-Side Breastfeeding Timer + Manual Entry + Bottle (`ml`/`oz`, breast milk vs formula)** | Enhanced `FeedCaptureSheet` (Fast 2-tap `Zabeleži sada` default + **Live Dual-Side L/R Timer** with pause/switch + Bottle content & `ml`/`oz`) + Lock Screen Live Activity | Keeps 2-tap instant logging as the fastest path while giving breastfeeding moms full live L/R duration tracking and quiet `Poslednje zabeleženo: leva/desna` memory (factual, never *"preporučena"*). |
| **Diaper Quick Log + Stool Appearance Note** | Enhanced `DiaperCaptureSheet` (2-tap instant `Mokra`/`Prljava`/`Oba`/`Bez detalja`) + optional non-diagnostic stool appearance chips (`Senf žuta`, `Žuto-zelena`, `Zrnasta`, `Braon`) + optional note | Neutral educational wording on stool appearance; explicitly separates normal-appearance notes from clinical red-flag guidance (which lives in `Nauka` -> Pediatrician checklist). |
| **Tummy Time (`+3 min`)** | Quiet opt-in `Vreme na stomaku` action on Home secondary strip (customizable `1–30 min` or quick `+3 min`) | Recorded as factual `tummyTime` event; shows last recorded time + optional today's recorded minutes only when entries exist (never shows `0 min` guilt). |
| **`Nega i terapija` (Private Care & Therapy Log)** | Full on-device private `Nega i terapija` module (templates: Vitamin D, Pelenska krema, Fiziološki za nos + custom items; verbs `Davanje`/`Nanošenje`; optional personal pediatrician note; pin/archive; duplicate-entry guard; optional caregiver label) | Strictly local & private — excluded from `Za smenu`, `Razglednica`, Widgets, and Live Activities. Zero dose presets, zero schedules, zero missed-dose reminders. |
| **24-Hour Concentric Radial Rhythm Clock (7 days)** | Native SwiftUI `Canvas` in **`Ritam`** tab (7 concentric rings, outer = today, day/night sleep arcs, feed markers, night band `20:00–06:30`, live time needle, interactive day selector) | Strictly factual ("what was recorded"). Interactive day strip & VoiceOver tabular day summary fallback so screen-reader users get full parity. |
| **Developmental Stage Timeline (0–12m)** | **`Ritam`** tab (`1. mesec` -> `3–4. mesec` -> `8–12. mesec`) | Adapts automatically if optional Birth Date (or manual stage) is set in Baby Profile; shows general developmental reference calmly when unset without demanding DOB. |
| **7-Day Sleep, Feed & Diaper Charts** | Native Swift `Charts` in **`Ritam`** tab | **No green target bands, no "6+ wet goal" dashed lines, no zero-day warnings.** Sparse days render as calm `"—"` (`Nema zapisa`), preserving factual honesty. |
| **`Nauka` Education Cards + Interactive Blumberg Sleep Decoder + Safe Sleep / Pediatrician Checklist** | Dedicated **`Nauka`** tab (5 expandable peer-reviewed cards + interactive *"Da li je ovo normalno?"* 5-behavior decoder + Safe Sleep rules & Pediatrician red flags + Halo Beba / UNICEF Serbia / AAP source links) | Cites original peer-reviewed researchers & institutions directly (**zero Netflix *"Babies"* branding**), gender-neutral Serbian + English, explicit non-diagnostic framing. |
| **Contextual "Šta bebin mozak radi upravo sada" Micro-Insights** | Quiet collapsible 1-card strip at bottom of **`Početna`** (opt-in / dismissible) linking directly into the matching **`Nauka`** card | Triggered gently by recorded context (active sleep, recent short naps, frequent evening feeds, night hours) without making health assessments. |
| **Mom Micro-Celebrations** | Unified gentle, dismissible **Mom Support Notes** (never grading the baby, strictly warm support for the mother, toggleable in Settings) | Expands [MomSupportCatalog.swift](../LittleRhythmCore/Sources/LittleRhythmCore/Formatting/MomSupportCatalog.swift) while maintaining zero clinical claims. |
| **Daily Family Postcard (`Razglednica`) + `Za smenu` + `Za pregled`** | All 3 available via native iOS Share Sheet / modal sheets | `Razglednica` rewritten to be **gender-neutral**, **factual**, and **sparse-safe** (only mentions categories that actually have recorded entries in the last 24h; optional nickname opt-in). |
| **Baby Profile (Name, DOB, Feeding Mode, `ml`/`oz`)** | Optional Baby Profile section inside **`Zapisi` -> `Podešavanja`** (zero onboarding friction) | Stored in `babies` table; all fields optional; changing `ml`/`oz` updates display/input units immediately without mutating stored canonical `volume_ml`. |
| **JSON Backup/Restore + CSV Export + Sample Mode** | Portable versioned **JSON Backup & Restore** (with optional `CryptoKit` AES-GCM passphrase encryption) + **Legacy Web App JSON Importer** + **CSV Export** | Sample/demo fixtures are strictly compile-time isolated to `Debug`/`Beta-Synthetic` builds and never ship as a default household in `Release`. |
| **Live Family Cloud Sync (Neon Postgres + PIN)** | **Deferred to Release 2** (never port Web PIN/Neon routes). Release 1 builds the sync-ready schema (`outbox_ops`, `sync_metadata`, UUIDs, tombstones, revisions) and `SyncEngine` protocol. | Preserves Apple `"Data Not Collected"` posture in Release 1 and guarantees proper per-adult auth + RLS + revocable invites when Release 2 ships. |

---

## 3. Detailed Functional Specification by Surface

### 3.1 First Launch (`OnboardingView`)
- **Single calm screen**, zero carousel, zero account prompt, zero permission wall, zero mandatory baby profile form.
- Elements: App title (`Mali Ritam` / `Little Rhythm`), inline language switcher (`SR` / `EN`), calm 1-line subtitle (`Zapiši samo ono što želiš da zapamtiš.`), primary `52 pt` CTA (`Počni bez naloga`), expandable inline disclosure (`Kako se čuvaju podaci?` covering device-only encrypted storage, backup exclusion, manual backup/CSV export, and non-clinical disclaimer).
- **Acceptance:** Fresh install in Airplane Mode reaches `Početna` in 1 tap and saves first observation in <= 20s cold-start.

### 3.2 Tab 1: `Početna` (Home — Layered Bedside Hierarchy)
Top-to-bottom single-column scroll (`20 pt` horizontal inset, zero card-per-row clutter):
1. **Optional subtle header metadata:** Optional baby nickname and/or developmental age label (only if user configured them in Settings — never a marketing greeting or hero banner).
2. **Active Timer Strip(s) (conditional):**
   - **Active Sleep Strip:** Elapsed `HH:MM:SS` (`monospacedDigit`), started clock time, optional live sleep tags chips (`Krevetac`, `Naručje`, `Kolica`, `Aktivan san`), neutral long-running (>8h) or clock-rollback notice, `52 pt` primary `Zaustavi tajmer` CTA, secondary `Ispravi vreme` & `Odbaci tajmer`.
   - **Active Breastfeeding Strip:** Active side indicator (`Leva` / `Desna`), running side timer + total elapsed `MM:SS`, 1-tap side switch button, Pause/Resume toggle, `52 pt` `Sačuvaj podoj`, and `Odbaci`.
   - *Rule:* Both timers may run independently or sequentially without losing state across backgrounding, screen lock, or force-quit.
3. **`Poslednji zapisi` Shared Ledger (always above the fold):**
   - One shared notebook surface with 1 pt hairline dividers for: **Hranjenje**, **Pelena**, **Spavanje**.
   - Emphasizes **exact recorded timestamp** (`danas u 02:14`, `juče u 22:14`, or `18. nov u 22:14` beyond yesterday — never just *"pre 3 dana"*). Relative freshness (`pre 42 min`) shown only for `< 48h`.
   - Under `Hranjenje`, displays quiet factual side memory (`Poslednje zabeleženo: leva`) when available.
   - Empty and 3-day-gap states render in the **identical layout** with neutral copy (`Još nema zapisa za hranjenje.`), never zero counters or warning colors.
4. **Core Thumb-Reachable Action Stack (3 full-width `>= 52 pt` rows):**
   - `Hranjenje` (primary filled accent row) -> opens `FeedCaptureSheet`
   - `Pelena` (secondary bordered row) -> opens `DiaperCaptureSheet`
   - `Spavanje` (secondary bordered row) -> opens `SleepCaptureSheet` (or `EditActiveSleep` if running)
5. **Hairline Divider -> Calm Secondary Companion Layer (below the fold):**
   - **Pinned `Nega i terapija` & `Vreme na stomaku` Strip:**
     - If user has pinned `Nega i terapija` items, displays each as a compact ledger row (`Item name · Poslednji unos: danas u 09:10`, 1-tap action verb button `Zabeleži davanje`/`Zabeleži nanošenje`, custom time button, duplicate-entry protection within 30 min).
     - Quiet `Vreme na stomaku` quick-log row (`+3 min` 1-tap or custom minutes) — can be hidden in Settings if not needed.
     - If no `Nega i terapija` items exist yet, displays a single subtle disclosure row (`Nega i terapija · Opciono · Dodaj stavku`).
   - **Contextual Brain Micro-Insight (1 collapsible card, opt-in/toggleable in Settings):**
     - Selects the most relevant peer-reviewed micro-insight based on recorded context (e.g., active sleep -> Blumberg active-sleep twitches; 3+ short naps in 24h -> Spencer hippocampus/sleep spindles; frequent feeds -> Lampl growth spurts; night hours -> Fenton/Wallisch circadian development).
     - Includes researcher + institution attribution, `Sledeća` cycle button, and `Pročitaj više u Nauka` deep-link that switches to Tab 3 (`Nauka`) and expands that card.
   - **Gentle Mom Support Strip (optional, dismissible, toggleable in Settings):** Non-clinical 1-line note supporting the mother.
6. **Top Navigation Chrome:**
   - Trailing actions (`>= 44×44 pt`): `Za smenu`, `Za pregled` (or clean `Podeli` menu containing `Za smenu`, `Za pregled`, `Dnevna razglednica` to avoid toolbar crowding on small iPhones like iPhone SE/mini!), Quick Day/Night toggle (`sun.max`/`moon`), and `Podešavanja` (`gearshape`).
   - *Architectural recommendation for narrow screens (375 pt width):* Group `Za smenu`, `Za pregled`, and `Dnevna razglednica` under a single labeled `Podeli` / `Pregledi` button or clean 2-button toolbar (`Za smenu` + `⋯` menu for `Za pregled` & `Razglednica` + Theme + Settings) so the toolbar NEVER wraps or truncates on 375 pt screens or at large Dynamic Type!

### 3.3 Capture Sheets (`FeedCaptureSheet`, `DiaperCaptureSheet`, `SleepCaptureSheet`)
- **Feed (`FeedCaptureSheet`):**
  - **Top fast path (2-tap guarantee):** `Zabeleži sada` button saves immediately with optional details left blank.
  - **Mode segmented switcher (optional):** `Brzi unos` (default) | `Tajmer dojenja` (live dual-side L/R timer with start offset `Sada`/`Pre 5/10/15/30 min`, Left/Right toggle buttons, Pause/Resume, Save/Discard).
  - **Opt-in details below hairline:** Earlier time disclosure (`Sada`, `Pre 5/15/30 min`, custom `DatePicker`), Method (`Dojenje` / `Flašica`), Breast side (`Leva` / `Desna` / `Obe`) + optional manual L/R duration minutes for backfill, Bottle milk type (`Izdojeno mleko` / `Adaptirana formula`) + volume presets & stepper in user's chosen unit (`ml` or `oz`), optional short note (max 160 chars).
- **Diaper (`DiaperCaptureSheet`):**
  - Earlier time disclosure at top.
  - 4 instant full-width `52 pt` save rows: `Mokra`, `Prljava`, `Oba`, `Zabeleži sada (bez detalja)`.
  - Optional post-tap or inline **Stool Appearance Selector** (visible when logging/editing `Prljava` or `Oba`): `Senf žuta`, `Žuto-zelena`, `Zrnasta`, `Braon` — each shows a calm, neutral observation note (never a medical diagnosis) + optional short note.
- **Sleep (`SleepCaptureSheet`):**
  - Primary `52 pt` `Pokreni tajmer`, Earlier start time disclosure (`Pre 5/15/30 min`, custom), optional **Sleep Tags** (`Krevetac`, `Naručje`, `Kolica`, `Aktivan san`).
  - Expandable `Unesi vreme spavanja` completed-sleep backfill (Start + End pickers, optional Sleep Tags, optional short note).
  - When active sleep exists: `Uredi aktivno spavanje` (edit start time, toggle sleep tags, stop & save, or discard).

### 3.4 Tab 2: `Ritam` (Visual Rhythm & Developmental Patterns)
All visualizations strictly render **recorded observations only** — never pass/fail grading:
1. **24-Hour Concentric Radial Rhythm Clock (Native SwiftUI `Canvas`):**
   - 7 concentric rings = last 7 local calendar days (outermost ring = Today; innermost = 6 days ago).
   - Subtle shaded night sector (`20:00–06:30`), 3-hour ticks (`00, 03, 06, 09, 12, 15, 18, 21`), day sleep arcs (botanical green), night sleep arcs (muted slate), feeding markers (warm clay dots), dashed current-time indicator needle.
   - Tapping a ring or the horizontal day-selector chips highlights that day and updates the center summary (`Dan · X,X h sna` or `"—"` when unrecorded) + factual breakdown row beneath (`Zabeleženo za [dan]: san, hranjenja, pelene`).
   - **Accessibility Parity:** Complete `accessibilityRepresentation` / VoiceOver day-by-day summary list so screen-reader users read every recorded sleep block and feed time effortlessly.
2. **Developmental Sleep Stage Timeline (0–12 months):**
   - Three calm horizontal/stacked stage panels:
     - `1. mesec · Nepravilni ciklusi` (hypothalamus–brainstem bridge still forming)
     - `3–4. mesec · Cirkadijalni most` (day/night differentiation emerging)
     - `8–12. mesec · Stabilniji noćni ritam` (longer night blocks, predictable naps)
   - Highlights the matching stage with `Trenutna faza` **only** if optional Birth Date (or manual stage) is set; otherwise displays a neutral link (`Dodaj uzrast u Podešavanjima da vidiš fazu`).
3. **Three 7-Day Factual Pattern Charts (Native Swift `Charts`):**
   - **San po danima:** Stacked day/night recorded hours per day (no target band; unrecorded days show `"—"`, never `0h` alarm).
   - **Hranjenja po danima:** Recorded feed counts per day + optional selected-day recorded bottle volume (`ml`/`oz`).
   - **Pelene po danima:** Stacked wet/dirty recorded counts per day (no "6+ goal" dashed line).
   - Footer note on tab: `Prikaz sadrži samo zabeležene unose. Dani bez zapisa ne znače da se događaj nije desio.`

### 3.5 Tab 3: `Nauka` (Peer-Reviewed Developmental Science & Calm Decoder)
Offline-first bundled bilingual (`sr-Latn` + `en`) structured content module — zero network calls required:
1. **Header:** `Nauka koja donosi mir` + clear non-medical framing (`Opšte naučne informacije o ranom razvoju — nisu zamena za pregled pedijatra.`).
2. **Interactive *"Da li je ovo normalno?"* Newborn Sleep-Behavior Decoder** (attributed to Dr. Mark Blumberg, University of Iowa):
   - 5 selectable behavior chips (accessible `>= 44 pt` targets, reflowable at AX5):
     1. `Trzaji ruku, nogu i lica` (active sleep / REM "sonar" twitching)
     2. `Stenjanje, šmrcanje i krkljanje` (noisy newborn sleep)
     3. `Iznenadni osmesi i grimase u snu` (reflexive active-sleep facial activity)
     4. `Ubrzano pa kratko tiho disanje` (periodic breathing in newborns — paired with clear red-flag boundary)
     5. `Oči napola otvorene u snu` (active sleep eye movements)
   - Each displays a calm factual summary + biological explanation + clear note on when to check with a pediatrician.
3. **Five Expandable Peer-Reviewed Cards** (deep-linkable from Home's contextual Brain Micro-Insight):
   - **Card 1 (`fenton`):** *Zašto novorođenče još nema raspored* — Dr. André Fenton & Dr. Pascal Wallisch (NYU).
   - **Card 2 (`blumberg`):** *Zašto se beba trza, stenje i smeši u snu* — Dr. Mark Blumberg (Univ. of Iowa) + embedded interactive decoder.
   - **Card 3 (`spencer`):** *Zašto česte kratke dremke podržavaju učenje* — Dr. Rebecca Spencer (UMass Amherst).
   - **Card 4 (`lampl`):** *Češće večernje hranjenje i skokovi u rastu* — Dr. Michelle Lampl (Emory Univ.).
   - **Card 5 (`safe_sleep`):** *Bezbedan san i kada se javiti pedijatru* — AAP Safe Sleep Guidelines & Halo Beba / UNICEF Serbia (3 safe-sleep principles + clear red-flag checklist + external verified links to Halo Beba & AAP opened via system browser).

### 3.6 Tab 4: `Zapisi` (Chronological History & `Nega i terapija` Management)
- **Day-Grouped Chronological Ledger:** Grouped by local calendar date (`Danas`, `Juče`, `Subota, 18. novembar`), newest day first, with hairline dividers inside each day surface.
- **Category Filter Chips:** `Sve`, `San`, `Hranjenje`, `Pelene`, `Vreme na stomaku`, `Nega i terapija`.
- **Visible Edit & Delete Actions (`>= 44 pt`):** Never hidden solely behind swipe gestures. Deleting triggers the universal 8-second Undo banner (`Zapis je obrisan · Vrati`) + VoiceOver announcement.
- **Inline `Nega i terapija` Management:** Accessible from both Home's `Nega i terapija` strip and `Zapisi` (`Upravljaj stavkama`):
  - Quick templates (prefill name + category only — user must explicitly tap `Sačuvaj stavku`): `Vitamin D`, `Pelenska krema`, `Fiziološki za nos`, plus custom item creation.
  - Categories: `Nega kože`, `Kapi`, `Dodatak ishrani`, `Lek`, `Ostalo`.
  - Action verbs: `Davanje` (`Zabeleži davanje`) / `Nanošenje` (`Zabeleži nanošenje`).
  - Optional personal pediatrician note (`Tvoja lična beleška — aplikacija ne daje doze niti rasporede`).
  - Pin/unpin to Home, Archive/Restore (archived entries remain intact in History with `Arhivirano` badge), optional local caregiver label (`Ko beleži`), and 30-minute duplicate-entry confirmation prompt.

### 3.7 Utility & Sharing Surfaces
1. **`Za smenu` (Shift Handoff):** Last recorded Feed, Diaper, Completed Sleep (+ neutral running-timer note if active) + up to 3 recent 24h entries. Strictly excludes `Nega i terapija` and private notes. Optional baby nickname toggle (off by default). Native `ShareLink` for Viber/WhatsApp/SMS. Mandatory disclaimer: `Ovo su samo zabeleženi unosi, ne ceo pregled dana.`
2. **`Za pregled` (Pediatric / Patronažna Checkup View):** `Poslednja 24 sata` or `Poslednja 3 dana`, grouped chronologically by day with exact local time + UTC offset suffix if travel/DST occurred. Includes formula-safe CSV preview & `ShareLink`. Mandatory disclaimer: `Prikaz sadrži samo ono što je zabeleženo.`
3. **`Dnevna razglednica` (Daily Family Postcard):** Warm, **gender-neutral**, **sparse-safe** summary message ready for Viber/WhatsApp/SMS. Only includes categories that actually have recorded entries in the last 24 hours (never prints `"0 pelena"` or clinical adequacy claims), optional nickname opt-in, copy + native Share Sheet buttons.
4. **`Podešavanja` (Settings):**
   - **Optional Baby Profile:** Nickname (<= 32 chars), optional Birth Date (or optional Stage selector), Feeding Mode (`Dojenje`, `Flašica`, `Kombinovano`), Volume Unit (`ml` / `oz`).
   - **Appearance & Night Calm:** Theme (`Sistem` / `Jutarnji lan` / `Noćni mir`) + Auto Night Hours (`21:00–06:29`).
   - **Language:** Instant switch `Srpski (latinica)` / `English`.
   - **Comfort & Companion Toggles:** Tactile feedback (`CoreHaptics`), Contextual Brain Micro-Insights on Home, Gentle Mom Support Notes, Show Tummy Time on Home, Lock Screen Sleep Live Activity, Lock Screen Breastfeeding Live Activity, Privacy-Safe Home Screen Widget projection.
   - **Data Safety, Backup & Import:**
     - **Export Full Backup (JSON):** Optional passphrase encryption (`CryptoKit` AES-GCM) -> iOS Share Sheet.
     - **Restore Backup (JSON):** File picker -> decrypt (if encrypted) -> preview entry/item counts -> explicit Merge or Replace confirmation -> atomic transaction.
     - **Import from Mali Ritam Web App (JSON):** One-way opt-in importer for legacy Web `BackupPayload` v1 -> shows preview of mapped/skipped items -> skips sample data by default -> atomic local import with rollback on error.
     - **Import from Nara Baby / Huckleberry (CSV):** Free opt-in organic migration importer parsing standard Nara Baby and Huckleberry CSV exports into canonical Feed/Diaper/Sleep records -> preview of mapped/skipped rows -> deterministic dedupe -> atomic local import with rollback on error.
     - **Export CSV:** Full or checkup-range formula-sanitized CSV.
     - **Help Shape Release 2.0 (External 2-Question Poll Link):** Quiet non-intrusive link opening a static external web form (2 anonymous questions on partner/grandparent phone OS: iPhone vs Android) — zero data collected inside the app.
     - **Diagnostic Support Info:** Copy/share strictly zero-PII app/OS/schema metadata bundle.
     - **Privacy & Medical Help:** Full plain-language disclosure + Halo Beba / AAP links.
     - **Danger Zone:** `Obriši sve podatke` (double-confirmed atomic wipe + SQLite `VACUUM` + temp/widget purge).

---

## 4. Release Phasing & Explicit `NOT BUILD` Guardrails

| Scope Tier | Included |
|---|---|
| **Release 1.0 (Immediate Multi-Agent Target)** | Full 4-tab local-first iOS app (`Početna`, `Ritam`, `Nauka`, `Zapisi`), rich logging parity + live nursing timer, `Nega i terapija`, Tummy Time, Optional Baby Profile, `Za smenu`, `Za pregled`, `Dnevna razglednica`, JSON Backup/Restore (with optional AES-GCM encryption), Legacy Web JSON Importer + **Free Nara Baby / Huckleberry CSV Importer**, CSV export, quiet external 2-question Caregiver-OS poll link, invisible `EntitlementProviding` free-core stub (zero billing UI in R1.0), Dual Sleep & Feed Live Activities, Privacy-Safe WidgetKit, Siri `AppIntents`, CI/CD + Automated Visual & Accessibility QA Harness. |
| **Release 1.1 (`Mali Ritam Pro` One-Time Unlock)** | Family-Shareable (`isFamilyShareable = true`) one-time native StoreKit 2 Pro unlock (€12.99 RS / €24.99 EU & \$24.99 US, preserving `"Data Not Collected"`): 30/90/365-day Rhythm archive + Factual Pediatrician Checkup PDF (1 free sample PDF), Multi-Baby/Twins + Saved Shift Handoff Layouts + Calm Palettes/Icons, and native Apple Watch companion. See [07-MONETIZATION-AND-GROWTH-PLAN.md](07-MONETIZATION-AND-GROWTH-PLAN.md). |
| **Release 2.0 (Post-Validation Cloud Sync)** | Conditional opt-in Cross-Platform Caregiver Sync Pass (€1.49/mo RS; €1.99/mo EU/US) via the `SyncEngine` protocol (Supabase Frankfurt `eu-central-1` + lightweight Caregiver Web Companion PWA for Android partners/grandparents, built ONLY if the external Settings poll validates mixed-OS demand; any CloudKit option gated on written Apple 5.1.3(ii) clarification). |
| **STRICTLY `NOT BUILD`** | Ads, data brokerage, third-party analytics/crash SDKs, cross-app tracking, AI chat/recommendations, medical diagnosis/dosing/triage, hydration/adequacy grading, sleep training or predictive sleep schedules, wake-window countdown alerts, streaks/gamification, Netflix *"Babies"* branding, hardcoded PINs or unauthenticated web sync endpoints, shipping synthetic fixtures in `Release` builds. |

---

## 5. Measurable Acceptance Criteria

- **Speed & 3 a.m. Ergonomics:** Home -> Feed save <= 2 taps; Home -> Diaper save <= 2 taps; double-tap within 2.5s creates exactly 1 event; live sleep & breastfeeding timers survive force-quit, midnight, and DST transitions without negative durations.
- **Sparse Integrity:** Fresh empty state and 3-day-gap state render cleanly on `Početna` and `Ritam` with zero fake zeros, zero red warnings, and clear absolute dates beyond yesterday.
- **Accessibility:** Zero failures in `XCUIApplication.performAccessibilityAudit()` across all 4 tabs and modal sheets; full `AX5` Dynamic Type reflow without clipped text; `>= 4.5:1` text contrast and `>= 3:1` UI contrast in Light, Dark, and Increase Contrast modes; VoiceOver announces confirmations once and never chatters on 1-second timer ticks.
- **Data Safety & Migration:** Existing `v1` SQLite databases upgrade atomically to `v2` with zero data loss; encrypted JSON backup round-trips bit-accurately and rejects wrong passphrases cleanly; Legacy Web App JSON imports accurately with rollback on malformed input.
