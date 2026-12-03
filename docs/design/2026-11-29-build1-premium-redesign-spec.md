# Build #1 Premium Redesign: Spec ("calm, physical, alive")

> **Status:** Decided 2026-11-29 (`Founder Decision #22`, [`ADR-034`](../../ios/DECISIONS.md)). This is the **single source of truth** for every Build #1 redesign session. If something here conflicts with an older doc, this spec wins for Build #1; ADR numbers still win over prose.
> **Session plan:** [`../plans/2026-11-29-build1-premium-redesign-sessions.md`](../plans/2026-11-29-build1-premium-redesign-sessions.md)
> **Visual reference (canvas, "Build #1" page):** https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#page-b1. Every number below is also written here, so agents that can't open the canvas lose nothing.
> **Mascot art brief (for the image/video AI):** [`../../design/mascot/2026-11-29-build1-art-and-animation-brief.md`](../../design/mascot/2026-11-29-build1-art-and-animation-brief.md)
> **Inputs:** the founder's external research report "The 99.99% Native iOS Craft Blueprint" and the "Commercial Viability Audit" (reference only; their numbers were checked against our code and ADRs, and the unverifiable claims were ignored).

---

## 0. Founder answers (verbatim decisions; never re-ask)

| # | Question | Answer |
|---|---|---|
| 1 | How far to lift the light freeze (`FD #13`)? | **Lift for design**: visual, motion, haptics, mascot, copy and Home layout may change. Database, backup and privacy code stay frozen (SQLite v3, zero DDL). |
| 2 | May Build #1 slip? | **Up to ~2 weeks** so the redesign ships inside Build #1. |
| 3 | Mascot ambition | **Layered rig + belly warp** (new art from the founder's AI tools). |
| 4 | Night ink | **`#D2CEC4`** (replaces `#E4E6E1`; amends `ADR-024`/`ADR-031`). |
| 5 | Home layout | **Log buttons in the thumb zone** (pinned above the tab bar). |
| 6 | Day colour | All four: **butter `#F7EED4`**, **feed ink `#7A3518`**, **warm depth** (plum 2-layer shadows + 0.5 pt edge), **Day paper grain**. |
| 7 | Typography | **SF Pro Rounded for UI + New York serif for Nauka article text.** |
| 8 | Liquid Glass | **Tab bar + Undo pill only** (iOS 26); solid fallback elsewhere. |
| 9 | Motion personality | **Quiet & physical.** |
| 10 | Press feel | **Report's tactile press** (0.97 in 100 ms). |
| 11 | Haptics | **Adopt the report's 6 named patterns.** |
| 12 | Sound | **Never.** |
| 13 | Hedgehog on Home | **Small, always, in the hero** (amends `FD #11`). |
| 14 | Speech bubble | **Morning summary only (07:00–11:00)**, facts only. |
| 15 | Moods in Build #1 | **Welcome wave, Gentle witness, Reader, Quiet shelter** (plus idle and sleeping, which are always in). The founder makes all art with AI image/video tools, following the art brief. |
| 16 | Hedgehog tap | **Yes:** purr and ear wiggle by day; slower breath at night. |
| 17 | Art pipeline | **Hybrid:** a layered still rig for always-on life, AI video clips → 12 fps frame sequences for one-shot moments. |
| 18 | Ritam | **Concept C now** (amends `FD #15`). |
| 19 | System surfaces | **All four:** 8-hour sleep Live Activity fix, hedgehog on Lock Screen/Dynamic Island, widgets restyle (Tinted/Clear-safe), StandBy night look. |
| 20 | Onboarding | **Gift-like 2 steps.** |
| 21 | Log buttons | **64 pt, icon + label.** |
| 22 | Danas | **Soft tiles** (polished). |
| 23 | Night switch | **Moon/sun toggle** in the header. |
| 24 | App icon | **New hedgehog icon, classic format now** (layered Icon Composer version later, when a Mac exists). |
| 25 | Mascot size budget | **≤ 10 MB** for all mascot art in the app bundle (amends `ADR-024`'s 2 MB). |
| 26 | Parallel sessions | **1 code session at a time.** Art, proofreading and reviews may run in parallel because they don't touch the repo. |
| 27 | Reviews | **Cross-tool independent review** on every Swift PR (a different tool than the author), scored on the §9 rubric; merge needs ≥ 4/5 on every dimension. |

**Out of Build #1 (unchanged):** `Uspomene` tab and photos, weekly card, sleep record, `"Zašto?"` ranges (wait for the pediatrician), `Pitaj`, watchOS, monetization and paywalls, any DDL.

---

## 1. Colour tokens

### Day ("Softened Pastel", unchanged except the ✱ rows)
| Token | Value | Use |
|---|---|---|
| canvas | `#FFF7EE` + paper grain (§3) | Screen background |
| surface | `#FFFFFF` | Hero card, list background |
| ink | `#2D2433` | Primary text |
| muted | `#5E5168` | Secondary text |
| sleep tint / ink | `#ECE8F5` / `#4B3F78` | Sleep |
| ✱ feed tint / ink | `#FBE6DA` / **`#7A3518`** (was `#8A3F1F`) | Feed |
| diaper tint / ink | `#E1EFE7` / `#1F5B45` | Diaper |
| ✱ delight (butter) | **`#F7EED4`** (was `#FBF0CC`) / ink `#6B4E00` | Age chip, morning bubble, active tab pill |
| log pads | feed `#F8DACA` (key edge `#ECC0A8`), diaper `#CDE6D7` (`#A8D2B9`), sleep `#DFD8F0` (`#C3B8E2`) | Bottom buttons |
| hairline | ink @ 10% | List separators |

### Night ("Night v3", the ✱ rows change)
| Token | Value |
|---|---|
| canvas | `#101413` (no grain, no shadows) |
| card L1 | `#1A1F1E` + 0.5 pt rim `#E4E6E1` @ 7% |
| sheet L2 | `#232927` + 0.5 pt rim @ 10% |
| ✱ ink | **`#D2CEC4`** (WCAG 11.8:1, APCA ≈ −76) |
| ✱ muted | **`#A8A59E`** (small text) |
| sleep (dusty lavender) | `#BDB3DA` on `#201E29`; pad `#26223A` / `#CFC6EA` |
| feed (sand) | `#E5C3A6` on `#2A2420` |
| diaper (muted sage) | `#A9C9B4` on `#1B2420` |
| butter (night) | `#E8D9A8` on `#23211B` |

**Rules:** body text ≥ 4.5:1 (WCAG 2.2) everywhere, checked by `scripts/lint-copy.py`; interactive edges ≥ 3:1 under Increase Contrast; never encode a category by colour alone (icon + label always).

## 2. Type
- UI: SF Pro Rounded via semantic `Font.TextStyle` (Dynamic Type to AX5). Hero metric 34 pt `.largeTitle` bold; section 20 pt `.title3`; buttons 15–17 pt heavy.
- **Every number** gets `.monospacedDigit()`. 1 Hz timers use `.contentTransition(.identity)` (R1 rule unchanged); counters that change on save use `.numericText()`.
- **Nauka article body:** New York (`.serif` design), 17 pt, line spacing about 1.45×; titles stay rounded.
- Night minimum caption size 13 pt. Sentence case; zero exclamation marks.

## 3. Depth & materials
- **Day card:** a contact shadow of ink @ 5% (y 1, blur 2) plus an ambient shadow of ink @ 6% (y 10, blur 24), and a 0.5 pt inner edge in the category ink @ 14–18%. Never a grey or black shadow.
- **Day floating (Undo, tab bar fallback):** ink @ 8% (y 2, blur 4) + ink @ 12% (y 12, blur 28).
- **Night:** no drop shadows; tonal steps L0 → L1 → L2 with a 0.5 pt rim.
- **Paper grain (Day only):** about 2.5% visible noise locked to the screen (a stitchable Metal `.colorEffect`, or a pre-rendered tiling image under 50 KB); 0% at night; off with Reduce Transparency.
- **Liquid Glass (iOS 26 only):** the floating tab bar and Undo pill, grouped in `GlassEffectContainer`. iOS 17–25, or Reduce Transparency: solid `#FFFBF6` (Day) / `#232927` (Night) with a hairline.
- **Corners:** continuous; inner radius = outer − padding (hero 26, tiles 24, pads 22, chips are capsules).
- **Mascot ground shadow:** a soft ellipse of ink @ 10–16% (Night: `#050706` @ 35–50%), drawn in code.

## 4. Motion (update `MotionResolver` tokens + tests)
| Token / surface | Day | Night Calm (21:00–07:00) | Reduce Motion |
|---|---|---|---|
| press down | scale **0.97**, **100 ms** easeOut, on touch-down | 0.98, 120 ms | opacity 0.88, 100 ms |
| press release | 180 ms, bounce 0 | 220 ms, bounce 0 | 140 ms easeOut |
| select (frequent) | spring 0.22 s, bounce **0** | 0.26 s, bounce 0 | 160 ms crossfade |
| save commit | **0 ms** (unchanged hard rule) | 0 ms | 0 ms |
| number roll | +60 ms, 0.28 s, bounce 0 | 0.32 s | 160 ms crossfade |
| Undo pill in / out | +110 ms, spring 0.35 s, bounce 0.16 / out 0.24 s, bounce 0 | in bounce 0.08 / out 0.26 s | 160 ms fade |
| **tab switch** | asymmetric content opacity: outgoing **70 ms** easeOut, incoming **110 ms** easeOut after **50 ms** delay (total ~160 ms); active pill slides **250 ms**, bounce 0 | outgoing **80 ms**, incoming **120 ms** after **60 ms** delay (total ~180 ms); active pill **280 ms** | 160 ms crossfade |
| **appear** (cards, first load) | spring 0.42 s, bounce **0.05** (was 0.18); stagger 40 ms, max 6 items, first load only | bounce 0, no stagger | 160 ms crossfade |
| sheet in / out | 0.42 s, bounce 0.05 / out about 70% (0.29 s), bounce 0 | 0.48 s, bounce 0 / 0.32 s | 160 ms |
| celebrate (rare only) | 0.45 s, bounce 0.25 | 0.5 s, bounce 0.08 | 160 ms fade |
| ring draw (Ritam) | once per load, 0.55 s, bounce 0; never on 1 Hz ticks | 0.6 s | 160 ms fade |

Rules: animation never delays a save; everything is interruptible; no `.easeIn` entrances; nothing scales from 0 (start at 0.94–0.96); peer tabs never slide sideways.

## 5. Haptics (retune the existing 6 envelopes in `NurseryHaptics`; keep the `playsHapticsOnly` engine)
| Pattern | Events | Day (intensity, sharpness) | Night Calm |
|---|---|---|---|
| selectTick | 1 transient | 0.35, 0.35 | 0.21, 0.20 |
| logCommit | 2 transients, 75 ms apart | (0.50, 0.30) → (0.32, 0.22) | (0.30, 0.20) → (0.19, 0.18) |
| timerLatch | continuous 0–45 ms (attack 0.2) + transient at 45 ms | C(0.25, 0.20) → T(0.55, 0.45) | C(0.15, 0.15) → T(0.33, 0.25) |
| swipeDetent | 1 transient at 25% drag | 0.55, 0.60 | 0.30, 0.28 |
| undoSoft | 1 soft transient (a different shape from logCommit; `ADR-037`) | 0.30, 0.15 | 0.18, 0.12 |
| keepsakeBloom (reserved; used by celebrate) | continuous 0–120 ms + transient at 90 ms | C(0.38, 0.18) + T(0.42, 0.25) | C(0.23, 0.15) + T(0.25, 0.18) |
| hedgehog purr (tap) | one soft transient | 0.25, 0.18 | 0.15, 0.15 |

Max one pattern per action (no pad press-in tick; `ADR-037`); none during scroll; respect the in-app `Taktilni odziv` toggle. **No sound anywhere** (no `AVAudioSession` usage added).

## 6. Screens

### 6.1 Početna (Home): Day and Night
Top to bottom:
1. **Header:** baby name (or "Mali Ritam" if none), age chip (butter), **moon/sun toggle** (44 × 44, top right). The toggle overrides the `21:00–07:00` clock until the next automatic switch. Stored as a `UserPreferences` value, not in the database.
2. **Hero card** (surface, radius 26): the **hedgehog, about 88–104 pt**, on the left, with its ground shadow. On the right: label, hero value (34 pt, tabular) and a sub-line.
   - No timer: "Od hranjenja · 1 h 50 min · Dojka, leva · 06:50" (the existing stale > 24 h rules stay).
   - No timer, Night theme (`ADR-037`): "Poslednje hranjenje · 02:14 · Dojka, leva": a still clock time, no ticking interval.
   - Timer running: "Spava · 1:18:04 · od 01:45" (rule R2: this is the only in-progress signal on screen).
   - **Morning bubble** (07:00–11:00 only, Day only, hidden when a timer runs): a butter speech bubble with one factual line about last night, e.g. "Dobro jutro. Noćas 2 buđenja, najduži san 5 h 10 min." No judgement words. Hidden if there is no night data. It is a pure function in Core with tests.
3. **Danas:** 3 soft tiles (sleep, feeds, wet diapers): icon + number + label, 0.5 pt edge, correct Serbian plurals, number roll on save.
4. **Last entries:** 3 rows with hairlines + "Svi zapisi".
5. **Pinned bottom:** 3 log pads, **64 pt**, icon above label, 8 pt gaps, 3 pt key edge (Day) / tinted rim (Night). The sleep pad reads "Završi san" while sleep runs.
6. **Floating Undo pill:** above the pads (unchanged behaviour), glass on iOS 26.
7. **Tab bar:** a floating pill (`Početna · Ritam · Nauka · Zapisi`; the Uspomene tab stays out of Build #1).
- **AX3+:** pads stack vertically and the hero hides the hedgehog. Everything reachable one-handed.

### 6.2 Ritam: Concept C (from `PastelRitam` on the canvas; `FD #15` spec)
A 24 h ring (240–272 pt, 16–20 pt round-cap stroke over an 18–22% track; hours 00/06/12/18 in 11–12 pt muted). **Shape + colour encoding:** sleep = arc, feed = dot on an outer orbit, diaper = tick. Sleep across midnight is one block. It draws once per load. Scrubbing fires selectTick only when crossing an event, and the readout floats 44–56 pt above the thumb. VoiceOver Audio Graph (`AXChartDescriptorRepresentable`). Day strip below. The `Noćni mir` ring stays static (`ADR-031`). The ring is cached (`Canvas` in an `Equatable` subview); the 1 Hz centre label never redraws it.

### 6.3 Nauka
Unchanged structure; article body in New York 17 pt; reader-hedgehog empty states; inline citation + non-medical reminder stay (invariant 6).

### 6.4 Onboarding (2 steps)
1. The waving hedgehog (clip V1) on cream; "Mirno mesto za bebin ritam." / "A quiet home for your baby's rhythm."; "Sve ostaje na tvom telefonu. Bez naloga, bez reklama."; optional name and birth date; **Počni** (58 pt) and **Preskoči za sada**.
2. Land on Home with one soft hint above the pads. No permission prompts during onboarding. The first log should take under 20 s.

### 6.5 Lock Screen / Dynamic Island (sleep Live Activity)
- Compact: a tiny sleeping hedgehog plus `h:mm`, trailing width clamped to 44–52 pt, monospaced.
- Expanded/Lock: the hedgehog (≤ 120 px asset), "Spava od 21:15", `Text(timerInterval:)`, a **Završi san** button (`.requiresAuthentication` stays). Height ≤ 160 pt, payload < 4 KB.
- **8-hour rule:** iOS ends a Live Activity after 8 h. Before 7 h 45 min, the app schedules an update to a **calm final card**: "Spava od 21:15 · više od 8 h · Tačno vreme vidiš u aplikaciji", with no ticking timer, where **Završi san** still works. The duration is always computed from the persisted start date. Pure phase logic lives in Core with tests (`< 7h45`, `≥ 7h45`, `≥ 8h`, across midnight and DST).

- **iOS 27 limited width (`ADR-038`):** when `isDynamicIslandLimitedInWidth` is true (landscape, iPhone Duo, two activities), compact and minimal views fit a 28 pt circle: the hedgehog stays leading and the trailing timer becomes a moon glyph ("8 h+" on the calm final card), with the spoken "Spava od 21:15" kept. The nursing activity shows a drop plus the side initial or a pause glyph.
- **StandBy (`ADR-038`):** the Lock Screen view is shown scaled up without the container background, with the Night ink tint edge to edge, no hedgehog, and a larger bold timer.

### 6.6 Widgets & StandBy
- Small: "Od hranjenja" + hedgehog + a 1-tap Hranjenje intent. Small (sleep running): "Spava 0:42 · od 13:20" + Završi san. Medium: 3 counts + 3 intent pads.
- **Tinted/Clear:** the hedgehog becomes a single-colour silhouette (a dedicated template asset, `.widgetAccentedRenderingMode`), never a white blob.
- **StandBy night (red mode):** large bold numbers, no hedgehog, meaning never depends on colour.
- Data comes only from the sanitized `WidgetProjection.json` (no name, notes, photos or `Dnevna nega`), assets pre-shrunk to ≤ 240 px, extension memory well under the limit.
- **Status (R8, #112):** restyle, Tinted/Clear silhouette and StandBy are built. The 1-tap intents, the medium counts + pads and the small sleep-running state are deferred to the proposed **R8b** (new `WidgetProjection` fields + data-writing widget intents → D4 review + founder approval).
- **Status (R8b, `ADR-036`):** founder approved the plan (2026-12-01). Small: Hranjenje pad, sleep-running "Spava 0:42 · od 13:20" + Završi san; medium: today's 3 counts over 3 pads; app-process `LiveActivityIntent`s, a 60 s repeat guard, StandBy stays read-only.

### 6.7 App icon
Hedgehog icon from the art brief (I1 light, I2 dark, I3 tinted) as a classic asset-catalog AppIcon with Any/Dark/Tinted slots. Must read at 29–60 pt.

## 7. Hedgehog engine

| Behaviour | Day | Night Calm | Reduce Motion |
|---|---|---|---|
| Breathing (idle) | belly swells about 1.8% via a Metal `.distortionEffect` on the belly region; feet planted; **4.5 s** | 5.8–6 s, ≤ 1% | static |
| Breathing (sleeping) | 5.5 s | 6 s; 3 drift dots at 22% opacity | static |
| Blink | hard swap open → half → closed → half → open (**180 ms**), every **4–9 s**, about 1 in 8 a **12–16 s** pause, 1 in 8 a double blink (`ADR-037`) | slower, every **6–11 s** | single static open frame |
| Ears | twitch ±4°, 280 ms, 80 ms behind head moves; then **6–14 s of stillness** | off | off |
| Tap | purr haptic + ear wiggle + happy eyes (≈ 280 ms) | breath slows only | static |
| Witness (after a feed or diaper log; at most one per 60 s burst, `ADR-037`) | clip V2 (1.6 s) or rig: 2.5° tilt + slow blink + blush | 1.2° nod, no blush | none |
| Sleep start / stop | clip V3 curl (3.0 s) / V4 wake (2.4 s) | V3 yes, V4 → instant | crossfade 160 ms |
| Wave | clip V1 in onboarding + once per morning 07–10 | never | none |
| Reader / Shelter | clips V5 / V6 on Nauka empty and waits > 2 s / privacy, backup, empty, error | slow still | static |

- **One continuous animation per screen** (`ADR-024`); a running timer surface counts as one.
- Pause everything when offscreen, backgrounded, in Low Power Mode or under Reduce Motion; idle `TimelineView` ≤ 30 Hz; clips play at 12 fps and always end on the matching still.
- `.accessibilityHidden(true)`, `allowsHitTesting(false)` except the Home tap target, and it never blocks a log.
- **Budgets:** all mascot art in the app ≤ **10 MB**; rig RAM ≤ 12 MB; widgets/Live Activity use separate ≤ 240 / ≤ 120 px assets.
- Assets: rig layers and eye states as PNG; clip frames as HEIC with alpha (ImageIO, Apple-native) or PNG if HEIC fails the budget/quality check. Naming: `mascot_rig_<part>_<day|night>`, `mascot_clip_<name>_<nn>`.

## 8. Copy rules (unchanged, enforced by `lint-copy.py`)
Zero `!`, zero emoji, no guilt/streak/score words, gender-neutral Serbian (no gendered past-tense "you" verbs), names only in the nominative, full CLDR plurals (one/few/other), 24 h clock, decimal comma. Morning bubble and Lock Screen strings are new keys, flagged for the proofreader.

## 9. Premium review rubric (each 1–5; merge needs ≥ 4 on every applicable row)
1. First-glance hierarchy: one focal point, no card soup.
2. Colour and contrast: tokens exact, WCAG ≥ 4.5:1, Night ink `#D2CEC4`.
3. Type: tabular numbers, no truncation in sr-Latn at AX5, New York in Nauka.
4. Ergonomics: logging in the thumb zone, 44 pt minimum targets, concentric corners.
5. Depth: plum shadows by day, tonal rims at night, glass only on floating chrome.
6. Motion: §4 tokens, interruptible, 0 ms saves, no hitches.
7. Haptics: §5 patterns, max one per action, Night Calm clamp.
8. Mascot: §7 behaviour, stillness, budgets, pauses offscreen.
9. Copy: §8 rules, bilingual parity.
10. Data viz: shape + colour, midnight bridging, cached ring.
11. System surfaces: 8 h rule, Tinted-safe, sanitized data.
12. Accessibility: VoiceOver labels, AX5 reflow, Reduce Motion/Transparency, Voice Control input labels on the 3 pads.
