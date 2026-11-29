# 03 — Calm Premium Design System & UI/UX Specification (v3, builds on Quiet Bedside Notebook)

This specification evolves our *"quiet bedside notebook for tired adults at 3 a.m., not a baby analytics dashboard"* foundation into **Calm Premium (v3)** per [`ADR-024`](../DECISIONS.md): keep the warm linen, deep ink, botanical green, hairline ledgers, 2-tap logging, and accessibility floor while adding warmth and craft through disciplined spring motion, mapped haptics, SF Pro Rounded titles/numbers, soft category tints, a warmer/dimmer Night v3 palette, and our animated hedgehog mascot on empty/waiting/onboarding states.

**Taste References (study qualities only — never copy assets/layouts):**
- **Things (Cultured Code):** Crisp typographic hierarchy, calm alignment, lists that feel intentionally typeset without decoration.
- **Gentler Streak:** Human warmth and tone that supports without nagging or grading.
- **Luna / Amy / Ellie (Chris Raroque):** Tactile spring physics, expressive tab transitions, warm rounded numerics, and charming animated mascot empty/waiting states.
- **Apple Human Interface Guidelines:** Native sheets, iOS 26 Liquid Glass tab bar, semantic colors, Dynamic Type, SF Symbols, VoiceOver, Dark Mode.

---

## 1. Visual Tokens & Contrast Contract (`ADR-024`)

All foreground/background pairs MUST verify `>= 4.5:1` for ordinary text and `>= 3.0:1` for large text (`>= 18 pt` regular / `>= 14 pt` bold) and meaningful control boundaries/chart marks in Light, Dark, and **Increase Contrast** modes (enforced deterministically by `scripts/lint-copy.py`).

### 1.1 Semantic Color Palette (Softened Pastel Day + Night v3 Dusty Accents, `ADR-031`, Reconciled Across App, Charts & Widgets)

Day `#216052` botanical green is retired from app UI (`ADR-031`; `scripts/lint-copy.py` fails on it in `LittleRhythmApp/` and `LittleRhythmWidgets/`).

| Token | Day (softened Pastel) | Night v3 (`Noćni mir`, `ADR-024` + `ADR-031`) | Role |
|---|---|---|---|
| `background` | `#FFF7EE` | `#101413` | Warm cream / dimmer 3 a.m. warm ink canvas |
| `surface` | `#FFFCF8` | `#161B1A` | Shared ledger / sheet containers |
| `elevatedSurface` | `#F7EDE1` | `#1D2422` | Chips, subtle callouts, secondary strips |
| `border` | `#E6D8CA` | `#2C3532` | `1 pt` hairline dividers & quiet control borders |
| `primaryText` | `#2D2433` | `#E4E6E1` | Primary timestamps, headings, body ink |
| `secondaryText` | `#5E5168` | `#A3AEA7` | Labels, metadata, attributions |
| `accent` | `#5A3D6B` (deep plum) | `#BDB3DA` (dusty lavender) | Primary CTA, selection & active focus |
| `feedAccent` / `sleepAccent` / `diaperAccent` | `#8A3F1F` / `#4B3F78` / `#1F5B45` | `#E5C3A6` / `#BDB3DA` / `#A9C2AE` | Category CTAs (live-timer `Sačuvaj podoj` / `Završi san`) |
| `onAccentText` | `#FFFFFF` | `#101413` | Text/icons rendered on accent fills |
| `tonalActionFill` | `#ECE8F5` | `#24222E` | Tonal (Night Calm) action fill |
| `warningAccent` | `#9E3B2B` | `#E08A79` | Validation errors, destructive delete/discard only |

### 1.2 Soft Category Tints & Disciplined Data-Visualization Tones (`ADR-024`, `ADR-031`)
Category tints are allowed on **icon chips, quick-capture tiles, `Zapisi` row category icons, Night Calm live-timer buttons, and `Ritam` summaries/charts** — NEVER as full-screen backgrounds or gradients. Because tint inks are also used as text, `scripts/lint-copy.py` verifies `primaryText / tint >= 4.5:1`, `tint*Ink / tint >= 4.5:1`, `tint*Ink / surface >= 3.0:1`, and `onAccentText / category accent >= 4.5:1`:

| Token / Role | Day (softened Pastel) | Night v3 (`Noćni mir`) | Usage |
|---|---|---|---|
| `tintFeed` / `tintFeedInk` | `#FBE6DA` / `#8A3F1F` | `#2A2420` / `#E5C3A6` | Peach / warm sand: feed chips, `Hranjenje` pad, Night Calm `Sačuvaj podoj` |
| `tintDiaper` / `tintDiaperInk` | `#E1EFE7` / `#1F5B45` | `#1F2A25` / `#A9C2AE` | Mint / muted sage: diaper chips, `Pelena` pad, `Zapisi` diaper icon |
| `tintSleep` / `tintSleepInk` | `#ECE8F5` / `#4B3F78` | `#24222E` / `#BDB3DA` | Lilac / dusty lavender: sleep chips, `Spavanje` pad, Night Calm `Završi san` |
| `tintDelight` / `tintDelightInk` | `#FBF0CC` / `#6B4E00` | `#29261C` / `#E3CF94` | Butter highlight: tummy time & gentle highlights |
| `chartDaySleep` | `#7A6CAE` (soft lilac) | `#BDB3DA` (dusty lavender) | Daytime sleep arcs & stacked bars (`06:30–20:00`) |
| `chartNightSleep` | `#4B3F78` (deep lilac) | `#958BB8` (muted lavender) | Nighttime sleep arcs & stacked bars (`20:00–06:30`) |
| `chartFeedMarker` | `#B0603A` (warm clay) | `#E5C3A6` (warm sand) | Feeding dots on radial clock & feed bars |
| `chartNightBand` | `#4B3F78` @ `10%` | `#958BB8` @ `12%` | Subtle `20:00–06:30` night wedge on 24h clock |
| `chartDiaperWet` | `#3F7D64` | `#A9C2AE` | Wet diaper segments |
| `chartDiaperDirty` | `#A0643C` | `#D4A584` | Dirty diaper segments |

*Accessibility Rule:* Charts and category tints must NEVER rely on color alone — every legend, quick-capture tile, selected-day readout, and VoiceOver description pairs color with explicit text labels (`Dan`, `Noć`, `Hranjenje`, `Pelena`, `Spavanje`, `Mokre`, `Prljave`).

### 1.3 Typography, Shape, Spacing, Motion & Hit Targets (`ADR-024`)
- **Typography:** Titles (`.largeTitle`, `.title2`, `.title3`, and `.headline` used as titles) and **all numbers** use `.fontDesign(.rounded)` (SF Pro Rounded, `.semibold`/`.bold`); body copy, labels, and secondary text stay default SF Pro. Use Dynamic Type text styles only (zero fixed pixel sizes), apply `.monospacedDigit()` to all timestamps, live timers, chart axis numbers, and volumes, limit each screen to `<= 2` weights besides `1` hero number, verify Serbian diacritics `č ć š ž đ` through `AX5`, and never use ALL CAPS section badges or illegible `< .footnote` helper text.
- **Shape & Layout:** Exactly two corner radii — **`20 pt`** containers and **`12 pt`** controls (chips = `.capsule`; inner radius `<` outer radius). Shared surface + `1 pt` hairline dividers stays the ledger default; max `1` elevated (shadowed) element and `1` dominant focal element per screen.
- **Spacing Scale (`NotebookSpacing`):** `4 / 8 / 12 / 16 / 20 (screenInset) / 24 / 32 pt`.
- **Icons:** SF Symbols only — `.regular` in list rows, `.semibold` in primary actions, `.symbolRenderingMode(.hierarchical)` for category icons, outline -> `.fill` on active tabs.
- **Motion & Haptics (Canonical source: [`ADR-024`](../DECISIONS.md)):**
  - Use the 9 named `ADR-024` motion tokens (`press`, `select`, `tab`, `appear`, `celebrate`, `number`, `draw`, `idle`, `timerActive`) with global caps: `bounce <= 0.35`, no luminance change `> 3x/s` (no flashing), no repeating period `< 2.0 s`, max `1` continuously animated element per screen, zero delay on the 2-tap save path, explicit `.animation(_:value:)` only, and full `@Environment(\.accessibilityReduceMotion)` fallbacks.
  - **Night Calm (`21:00–07:00` local):** spring `bounce × 0.5`, mascot `idle` disabled except blink, `appear` stagger off.
  - **Haptics & Sound:** Route all `NurseryHaptics` and `.sensoryFeedback` triggers through one wrapper gated by the `"Taktilni odziv"` Settings toggle; fire save haptics only after durable SQLite commit; zero UI sounds in v1.
- **Hit Targets:**
  - Primary logging rows (`Hranjenje`, `Pelena`, `Spavanje`, primary sheet CTAs): **`>= 52 pt` height**, full width.
  - All other interactive controls (chips, edit/delete buttons, toolbar items, disclosure headers, day selectors): **`>= 44 × 44 pt`** minimum.

### 1.4 Calm Premium Guardrails (Anti-AI & Anti-Template Rules)
Never introduce:
- Purple/pastel/indigo gradient backgrounds, gradient text, decorative floating blobs, stock baby clip art, or celebratory confetti.
- Hand-built glassmorphism cards or translucency stacked behind text (only the native iOS 26 Liquid Glass tab bar is used).
- Separate boxed/shadowed cards around every ledger row (use one shared `20 pt` surface + `1 pt` hairline dividers; max `1` elevated element per screen).
- Glowing progress rings, score gauges, streak counters, daily targets, or greetings/inspirational headlines on Home.
- Red/green grading badges evaluating the baby.
- Mascot/illustrations on Home's main logging surface once entries exist, or in Widgets, Live Activities, exports, or `Dnevna razglednica` during this redesign (see [`design/mascot/README.md`](../../design/mascot/README.md) for approved empty/waiting/onboarding mascot placement).

---

## 2. Screen-by-Screen Layout & Interaction Blueprint

### 2.1 Tab Bar (`RootView`)
4 native `TabView` tabs on the native **iOS 26 Liquid Glass tab bar** (kept as-is per `ADR-024`), with clear Serbian/English labels, outline -> `.fill` SF Symbols when selected, and a single `.symbolEffect(.bounce, value:)` + `tab` spring (`duration: 0.42, bounce: 0.22`, `28 pt` directional offset; Reduce Motion crossfade `0.2 s`):
1. **`Početna`** (`house` -> `house.fill`) — Home bedside ledger, observational `"Danas"` summary & fast capture
2. **`Ritam`** (`clock` -> `clock.fill`) — 24h radial clock, developmental stage timeline & 7-day charts
3. **`Nauka`** (`book` -> `book.fill`) — Peer-reviewed science library & interactive sleep decoder
4. **`Zapisi`** (`list.bullet.rectangle.portrait` -> `list.bullet.rectangle.portrait.fill`) — Day-grouped chronological log, filters & `Dnevna nega` management

**Top Navigation Toolbar (compact for 375 pt screens & AX5):**
- Leading/Title: Screen title (`.navigationBarTitleDisplayMode(.large)` on tabs; `.inline` in sheets).
- Trailing (`>= 44×44 pt` each):
  1. `Za smenu` quick button (or icon+label menu `Pregledi` -> `Za smenu`, `Za pregled`, `Dnevna razglednica` when horizontal space is tight / accessibility size active).
  2. Quick Day/Night toggle (`sun.max` / `moon`).
  3. Settings (`gearshape`).

### 2.2 `Početna` (Layered Bedside Home)
> **Active-timer strip superseded by PR-C** — see [`docs/design/2026-11-28-calm-ux-audit-and-decisions.md` §1](../../docs/design/2026-11-28-calm-ux-audit-and-decisions.md) (`home-compact-live-strip`).

```text
┌──────────────────────────────────────────────┐
│ Mali Ritam           [Za smenu] [⋯] [☾] [⚙] │
├──────────────────────────────────────────────┤
│ (optional quiet subheadline: nickname · age) │
│                                              │
│ ┌─ Active Sleep / Feed Timer (if running) ─┐ │  <- superseded by PR-C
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
- **Home (`Početna`) Calm Premium Amendment (`ADR-024`):** Allowed: one observational `"Danas"` summary block whose dominant focal element is a large SF Pro Rounded relative time (e.g., `"Poslednji podoj · pre 1 h 20 min"`), secondary diaper/sleep lines, `"—"` when sparse, category-tinted quick-capture tiles (`tintFeed`, `tintDiaper`, `tintSleep`), and the animated hedgehog mascot ONLY on Home's empty/first-day state (zero entries yet). Still banned on Home: mascot on the main logging surface once entries exist, greetings/hero banners, rings/gauges, gradients, confetti, streaks, targets, and grading.
- **Scroll & Reflow Rule:** Never pin a fixed bottom panel over content; the entire stack scrolls smoothly so `AX5` Dynamic Type never clips or collides.
- **Feedback:** Confirm ONLY after durable SQLite commit via the `celebrate` save signature (`<= 0.7 s` keyframe scale + symbol replace, crossfade under Reduce Motion), the `4.5 s` (`9.0 s` under VoiceOver/AX) floating bottom Undo capsule (`Sačuvano` · `Poništi`), settings-gated `NurseryHaptics` (`playFeedSaved` / `playDiaperSaved` / `playSleepStarted` / `playSleepStopped`), and a single VoiceOver announcement. Honor `ADR-024` motion caps (bounce `<= 0.35`, zero flashing `> 3x/s`, Night Calm damping `21:00–07:00`, never blocking 2-tap input).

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
