# 03 — Quiet Bedside Notebook Design System & UI/UX Specification (v2)

This specification translates the Downloads UI/UX handoff (*"a quiet bedside notebook for tired adults at 3 a.m., not a baby analytics dashboard"*) across all 4 tabs, rich logging sheets, visual rhythm charts, science views, Live Activities, and Home Screen Widgets.

**Taste References (study qualities only — never copy assets/layouts):**
- **Things (Cultured Code):** Crisp typographic hierarchy, calm alignment, lists that feel intentionally typeset without decoration.
- **Gentler Streak:** Human warmth and tone that supports without nagging or grading.
- **Apple Human Interface Guidelines:** Native sheets, navigation, semantic colors, Dynamic Type, SF Symbols, VoiceOver, Dark Mode.

---

## 1. Visual Tokens & Contrast Contract

All foreground/background pairs MUST verify `>= 4.5:1` for ordinary text and `>= 3.0:1` for large text (`>= 18 pt` regular / `>= 14 pt` bold) and meaningful control boundaries/chart marks in Light, Dark, and **Increase Contrast** modes.

### 1.1 Semantic Color Palette (Reconciled Across App, Charts & Widgets)

| Token | Day (`Jutarnji lan`) | Night (`Noćni mir`) | Role |
|---|---|---|---|
| `background` | `#F7F4EF` | `#121817` | Warm paper / deep ink canvas |
| `surface` | `#FCFBF8` | `#171F1D` | Shared ledger / sheet containers |
| `elevatedSurface` | `#EFEAE1` | `#1E2826` | Chips, subtle callouts, secondary strips |
| `border` | `#DDD5C7` | `#2B3835` | `1 pt` hairline dividers & quiet control borders |
| `primaryText` | `#212B2A` | `#E6EEE9` | Primary timestamps, headings, body ink |
| `secondaryText` | `#3B4D49` | `#A1B3AA` | Labels, metadata, attributions |
| `accent` | `#216052` | `#9FD9C2` | Restrained botanical green primary CTA & active focus |
| `onAccentText` | `#FFFFFF` | `#121817` | Text/icons rendered on `accent` fills |
| `warningAccent` | `#9E3B2B` | `#E08A79` | Validation errors, destructive delete/discard only |

### 1.2 Disciplined Data-Visualization Tones (`Ritam` Charts Only)
Used **exclusively** inside the 24-hour Rhythm Clock and 7-day Swift Charts — NEVER as decorative dashboard tile backgrounds on Home:

| Chart Role | Day (`Jutarnji lan`) | Night (`Noćni mir`) | Usage |
|---|---|---|---|
| `chartDaySleep` | `#216052` (botanical green) | `#9FD9C2` (botanical mint) | Daytime sleep arcs & stacked bars (`06:30–20:00`) |
| `chartNightSleep` | `#3B505C` (muted deep slate) | `#8BA9BC` (calm moonlit slate) | Nighttime sleep arcs & stacked bars (`20:00–06:30`) |
| `chartFeedMarker` | `#A85832` (warm terracotta clay) | `#E29E78` (soft warm clay) | Feeding dots on radial clock & feed bars |
| `chartNightBand` | `#3B505C` @ `10%` | `#8BA9BC` @ `12%` | Subtle `20:00–06:30` night wedge on 24h clock |
| `chartDiaperWet` | `#216052` | `#9FD9C2` | Wet diaper segments |
| `chartDiaperDirty` | `#A85832` | `#E29E78` | Dirty diaper segments |

*Accessibility Rule:* Charts must NEVER rely on color alone — every legend, selected-day readout, and VoiceOver description pairs color with explicit text labels (`Dan`, `Noć`, `Hranjenje`, `Mokre`, `Prljave`).

### 1.3 Typography, Spacing & Hit Targets
- **Typography:** Native San Francisco Dynamic Type styles (`.largeTitle`, `.title2`, `.title3`, `.headline`, `.body`, `.subheadline`, `.footnote`). Zero fixed pixel sizes. Apply `.monospacedDigit()` to all timestamps, live timers, chart axis numbers, and volumes. Verify Serbian diacritics `č ć š ž đ` at every weight and Dynamic Type size. Never use ALL CAPS section badges or tiny illegible gray helper text (`< .footnote`).
- **Spacing Scale (`NotebookSpacing`):** `4 / 8 / 12 / 16 / 20 (screenInset) / 24 / 32 pt`.
- **Hit Targets:**
  - Primary logging rows (`Hranjenje`, `Pelena`, `Spavanje`, primary sheet CTAs): **`>= 52 pt` height**, full width.
  - All other interactive controls (chips, edit/delete buttons, toolbar items, disclosure headers, day selectors): **`>= 44 × 44 pt`** minimum.

### 1.4 Strict Anti-Template-Tell Rules
Never introduce:
- Purple/pastel gradient backgrounds, decorative floating blobs, stock baby illustrations, or celebratory confetti.
- Hand-built glassmorphism cards or translucency stacked behind text.
- Separate boxed cards around every ledger row (use one shared surface + `1 pt` hairline dividers).
- Glowing progress rings, score gauges, streak counters, or greetings/inspirational headlines on Home.
- Red/green grading badges evaluating the baby.

---

## 2. Screen-by-Screen Layout & Interaction Blueprint

### 2.1 Tab Bar (`RootView`)
4 native `TabView` tabs with clear Serbian/English labels and standard SF Symbols:
1. **`Početna`** (`house`) — Home bedside ledger & fast capture
2. **`Ritam`** (`clock`) — 24h radial clock, developmental stage timeline & 7-day charts
3. **`Nauka`** (`book`) — Peer-reviewed science library & interactive sleep decoder
4. **`Zapisi`** (`list.bullet.rectangle.portrait`) — Day-grouped chronological log, filters & `Nega i terapija` management

**Top Navigation Toolbar (compact for 375 pt screens & AX5):**
- Leading/Title: Screen title (`.navigationBarTitleDisplayMode(.large)` on tabs; `.inline` in sheets).
- Trailing (`>= 44×44 pt` each):
  1. `Za smenu` quick button (or icon+label menu `Pregledi` -> `Za smenu`, `Za pregled`, `Dnevna razglednica` when horizontal space is tight / accessibility size active).
  2. Quick Day/Night toggle (`sun.max` / `moon`).
  3. Settings (`gearshape`).

### 2.2 `Početna` (Layered Bedside Home)
```text
┌──────────────────────────────────────────────┐
│ Mali Ritam           [Za smenu] [⋯] [☾] [⚙] │
├──────────────────────────────────────────────┤
│ (optional quiet subheadline: nickname · age) │
│                                              │
│ ┌─ Active Sleep / Feed Timer (if running) ─┐ │
│ │ ☾ Spavanje u toku · od 02:14    00:42:18 │ │
│ │ [Krevetac] [Naručje] [Kolica] [Aktivan]  │ │
│ │ [          Zaustavi tajmer (52pt)      ] │ │
│ │ [ Ispravi vreme ]      [ Odbaci tajmer ] │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│ Poslednji zapisi                             │
│ ┌──────────────────────────────────────────┐ │
│ │ 💧 Hranjenje                             │ │
│ │    danas u 01:45 · pre 1 sat             │ │
│ │    Dojenje · leva · 12 min               │ │
│ │    Poslednje zabeleženo: leva            │ │
│ ├──────────────────────────────────────────┤ │
│ │ 🍃 Pelena                                │ │
│ │    juče u 23:20 · pre 3 sata             │ │
│ │    Mokra                                 │ │
│ ├──────────────────────────────────────────┤ │
│ │ 🌙 Spavanje                              │ │
│ │    juče u 21:10 – 23:05 (1 h 55 min)     │ │
│ │    Krevetac                              │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│ [ 💧 Hranjenje                      (52pt) ] │  <- filled accent
│ [ 🍃 Pelena                         (52pt) ] │  <- bordered surface
│ [ 🌙 Spavanje        Pokreni tajmer (52pt) ] │  <- bordered surface
│                                              │
│ ─────────────── hairline ─────────────────── │
│                                              │
│ Opciona nega (only if enabled/pinned)        │
│ ┌──────────────────────────────────────────┐ │
│ │ Vitamin D · danas u 09:00    [Zabeleži]  │ │
│ ├──────────────────────────────────────────┤ │
│ │ Vreme na stomaku             [ +3 min ]  │ │
│ └──────────────────────────────────────────┘ │
│                                              │
│ ┌─ Šta bebin mozak radi sada (collapsible) ┐ │
│ │ Aktivan san · Dr Mark Blumberg           │ │
│ │ Trzaji u snu grade mapu tela...          │ │
│ │ [Sledeća]        [Pročitaj u Nauka →]    │ │
│ └──────────────────────────────────────────┘ │
└──────────────────────────────────────────────┘
```
- **Scroll & Reflow Rule:** Never pin a fixed bottom panel over content; the entire stack scrolls smoothly so `AX5` Dynamic Type never clips or collides.
- **Feedback:** Confirm ONLY after durable SQLite commit via the 8-second bottom Undo banner (`Sačuvano` · `Poništi`), optional gentle `CoreHaptics` tick, and a single VoiceOver announcement. Never bounce, pulse, or flash.

### 2.3 `FeedCaptureSheet` (2-Tap Fast Path + Live Dual-Side Timer)
- Opens as `.presentationDetents([.medium, .large])` with `.presentationBackground(palette.background)`.
- Top segmented toggle: **`Brzi unos`** (default) | **`Tajmer dojenja`**.
- **`Brzi unos`:**
  1. Quiet last-side memory line if present (`Poslednje zabeleženo: leva`).
  2. Immediate `52 pt` primary CTA (`Zabeleži sada` — guarantees 2 taps from Home!).
  3. Hairline -> `Unesi ranije vreme` disclosure (`Sada`, `Pre 5/15/30 min`, custom `DatePicker`).
  4. Optional `Način`: `Dojenje` (`Leva`/`Desna`/`Obe` + optional manual L/R minutes disclosure) or `Flašica` (`Izdojeno mleko` / `Adaptirana formula`, presets in `ml`/`oz`, Stepper).
  5. Optional short `Beleška` text field (160 chars max).
- **`Tajmer dojenja`:**
  1. Quiet start offset chips (`Sada`, `Pre 5/10/15/30 min`) when idle.
  2. Two large side-by-side (`>= 64 pt` height, stacked at `AX5`) buttons: **`Leva strana`** and **`Desna strana`** showing live `MM:SS` (`monospacedDigit`) when running. Tapping the active side pauses/resumes; tapping the other side switches accumulation seamlessly.
  3. Bottom row when active: `Pauziraj/Nastavi`, `Sačuvaj podoj` (`52 pt`), `Odbaci`.

### 2.4 `RitamView` (Native SwiftUI `Canvas` + Swift `Charts`)
1. **24-Hour Concentric Radial Clock (`RhythmRadialClockView`):**
   - Rendered with SwiftUI `Canvas` inside a `GeometryReader`/aspect-ratio square (max width `340 pt`, scales gracefully down to `300 pt` on small screens).
   - 7 concentric track rings (`lineWidth`: `7 pt` selected, `4.5 pt` unselected; `opacity`: `1.0` selected, `0.45` unselected).
   - Night wedge (`20:00–06:30`) in `chartNightBand`; hour radial hairlines at `00, 03, 06, 09, 12, 15, 18, 21`; live dashed terracotta needle at current time.
   - Center displays selected day short name + recorded sleep hours (or `"—"` if no sleep recorded that day).
   - Horizontal scrollable day selector chips (`Danas`, `Juče`, `Sub 18.11.`, ...) with `>= 44 pt` height.
   - Shared ledger summary strip below clock for the selected day (San, Ishrana, Pelene — showing `"Nema zapisa"` for empty categories, never `0`).
   - Full VoiceOver accessibility representation listing each day's recorded intervals chronologically.
2. **Developmental Sleep Stage Timeline:**
   - 3 hairline-separated rows inside one shared notebook surface (`1. mesec`, `3–4. mesec`, `8–12. mesec`) with a calm botanical green marker on the matching stage when optional Birth Date/Stage is set.
3. **Three 7-Day Factual Charts (`Charts` framework):**
   - `BarMark` stacked charts for Sleep (`Dan` + `Noć`), Feeds (count + selected-day bottle volume), and Diapers (`Mokre` + `Prljave`).
   - Days with zero entries show an empty baseline + `"—"` annotation rather than `0` red warnings. No target bands or goal lines.

### 2.5 `NaukaView` (Editorial Bedside Science Reader)
- Calm single-column reading rhythm with generous line spacing (`lineSpacing(4)`).
- **Interactive Blumberg Decoder ("Da li je ovo normalno?"):**
  - Wrap-layout / grid of 5 `>= 44 pt` selectable chips.
  - Selected chip updates a clean bordered reading panel below showing: neutral calm headline, biological explanation, and explicit *"Kada proveriti sa pedijatrom"* boundary line.
- **5 Expandable Peer-Reviewed Cards:**
  - Single shared surface or clean bordered disclosure sections with researcher + university subtitle, crisp expandable body paragraphs, calm key-takeaway callout in `elevatedSurface` with left botanical accent rule (`3 pt`), and verified external reference links (`Link`) for Halo Beba / UNICEF Serbia / AAP.
  - Supports programmatic `focusedArticleId` binding so tapping `Pročitaj više u Nauka` on Home automatically switches to Tab 3, scrolls to, and expands the target card.

### 2.6 `ZapisiView` (Day-Grouped History & `Nega i terapija`)
- Top horizontal filter bar (`Sve`, `San`, `Hranjenje`, `Pelene`, `Vreme na stomaku`, `Nega i terapija`) + subtle `Upravljaj negom` button when `Nega i terapija` filter or items exist.
- Sticky/clean local calendar date headings (`Danas`, `Juče`, `Petak, 17. novembar`).
- Inside each day: one shared `notebookLedgerSurface` with `1 pt` hairline dividers between events.
- Each row shows: bold monospaced time (`02:14` or `21:10–23:05`), concise factual summary (method/side/volume/tags/stool note/caregiver label/note), and visibly labeled `Izmeni` + `Obriši` (`>= 44 pt` targets).

### 2.7 Dual Lock Screen Live Activities & Privacy-Safe Home Screen Widget
- **Sleep Live Activity (`SleepLiveActivityWidget`):** Deep ink `#121817`, text `#E6EEE9`, accent `#9FD9C2`, neutral label `Spavanje · od 02:14`, native `.timer` style, 1-tap `Zaustavi` button (`44 pt`, unlock-gated).
- **Breastfeeding Live Activity (`FeedLiveActivityWidget`):** Same deep ink palette, neutral label `Dojenje · Leva` / `Dojenje · Desna`, running elapsed timer, 1-tap `Promeni` (switch side) and `Sačuvaj` (stop & save) buttons (`44 pt`, unlock-gated). Never displays baby nickname.
- **Home Screen Widget (`LatestLedgerWidget` — Small & Medium):**
  - Strictly opt-in (`Podešavanja -> Vidžet na početnom ekranu`).
  - Displays `Poslednji zapisi` + 3 timestamps (`Hranjenje`, `Pelena`, `Spavanje`) only — zero baby name, zero notes, zero `Nega i terapija`. When disabled or unconfigured, displays neutral `Uključi vidžet u Podešavanjima`.

---

## 3. Accessibility & Motion Sign-Off Checklist

- [ ] **Dynamic Type `AX5`:** All 4 tabs, capture/edit sheets, Rhythm day strips, Science decoder chips, and Settings reflow cleanly from `HStack` to `VStack` at `dynamicTypeSize.isAccessibilitySize` with zero truncation or overlap.
- [ ] **VoiceOver:** Logical top-to-bottom reading order; ledger rows combined into one clear spoken summary; Undo banner announces once; active timers use spoken duration labels and NEVER re-announce every second; 24h Rhythm Clock provides full chronological spoken summary.
- [ ] **Reduce Motion:** Respect `@Environment(\.accessibilityReduceMotion)` — disable button press scale effects, expand/collapse spring motion, and banner slide animations when enabled.
- [ ] **Increase Contrast:** Verify borders, hairline dividers, disabled states, and chart colors remain `>= 3:1` (controls/marks) and `>= 4.5:1` (text) with Increase Contrast enabled.
- [ ] **Automated Audit:** Every primary screen and modal sheet passes `app.performAccessibilityAudit()` in `LittleRhythmUITests`.
