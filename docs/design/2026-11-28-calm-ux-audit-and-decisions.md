# Calm UX Audit & Founder Decisions — 2026-11-28

> **Source:** A read-only audit and brainstorm with the Product Owner, using 15 Codemagic Day/Night simulator screenshots, the native-iOS craft playbook, and code-level root-cause analysis. No code changed in that session.
> **Status:** All items below are **decided by the Product Owner** unless marked *open*. Agents must not re-ask them.
> **Committed in repo:** `docs/design/2026-11-28-calm-ux-audit-and-decisions.md` (committed by PR-0), plus Founder Decisions **#14** (pre-pilot fixes) and **#15** (post-pilot Ritam redesign) in `docs/FOUNDER_DECISIONS.md`.

## 0. North star
A tired parent at 3 a.m. should see **one clear thing, one obvious action, and nothing that alarms or blames**. Premium comes from restraint, steady type, and a few precise details. It never comes from more elements.

Two rules came out of this audit and apply to every UI PR from now on:

- **R1 — Live-digit width safety.**
  - Live timer digits always get their own line, or a guaranteed full width (`.lineLimit(1)`, `.fixedSize()`, `.layoutPriority(1)`). They never share a row with variable-width text or controls.
  - 1 Hz timers never use `.numericText()` or a per-tick animation; use `.contentTransition(.identity)`.
  - `.numericText()` stays only for counters that change because something was saved.
- **R2 — One "in progress" signal.**
  - While a timer runs, the live row is the only place that says so.
  - Other surfaces hide their duplicate. For example, the Danas sleep line hides, and the "Poslednji podoj · pre X" hero hides while nursing runs.

## 1. Pre-pilot scope (Founder Decision #14) — light freeze compatible, UI-only, zero DDL

### PR-A `ux-p0-bugfix-sweep` (Account A)
| # | Bug (seen in screenshots) | Root cause | Fix |
|---|---|---|---|
| A1 | Live timer last digit ghosted or clipped ("00:42:0", with a faded 1; "Leva: 08:0", with a faded 1) | `Views/Components/LiveElapsedText.swift:20-33,65-80` runs `.numericText()` + `.motion(.number)` every 1 s. There's no `lineLimit` or `fixedSize`, and it shares an HStack with a long header (`HomeActiveSleepStrip.swift:42-63`, `HomeActiveFeedStrip.swift:47-76`). | Apply rule R1: `.contentTransition(.identity)` for 1 Hz timers, `.lineLimit(1).fixedSize().layoutPriority(1)`. If PR-C isn't merged first, move the digits onto their own line in both strips. |
| A2 | "Beleška (opciono, do 160 znakova)" appears as both label and placeholder (Feed, Sleep, Diaper, EditActiveSleep) | `Views/CaptureSheetComponents.swift:288-297` passes `title` as the placeholder too | Use the existing, unused `l10n.notePlaceholder` ("Kratka beleška…") as the placeholder |
| A3 | Nauka disclaimer card has a blank 52 pt gap on the left | `NaukaView.swift:65-88` reserves a 52 pt `MascotView(.reading)` slot that renders invisibly | Remove the mascot slot. The disclaimer becomes a quiet info line. The mascot stays on Nauka empty states. |
| A4 | Home recent row: "· pre 25 / minuta" wraps under the "Nastavi" pill | `HomeRecentEntriesSection.swift:149-218`: the pill squeezes the freshness text | When the resume pill is shown, drop the freshness suffix (the hero already says "pre 25 min") |

### PR-B `ritam-arc-and-color-fix` (Account A)
| # | Issue | Fix |
|---|---|---|
| B1 | Day screenshot: today's sleep arcs are drawn off the ring (a slate arc above the ring over "00", a green dash outside it near 16 h) | `RhythmAnimatedSleepArc` / `RhythmSleepArcShape` (`Views/Ritam/RhythmClockCanvas.swift:178-226`) center on their own `rect.mid` and have their own trim/stagger, layered over a Canvas centered at `side/2` (`RhythmRadialClockView.swift:56-89`). Pass an explicit `center`, frame the arc layer to exactly `side×side`, and add a pure geometry `@Test` for the centering math. |
| B2 | Day mode: day sleep `#216052` and night sleep `#3B505C` are nearly identical in thin arcs | Change only the **Day** palette `chartDaySleep` (`Design/NurseryTheme.swift:61`) to a lighter sage (candidate `#4F8F7A`). Verify ≥ 3:1 non-text contrast on `#F7F4EF` and clear separation from `#3B505C` in `scripts/lint-copy.py` WCAG pairs. Night palette unchanged. |

The earlier "Ritam clarity polish" (fading older rings, a full legend, etc.) is **dropped**, because the ring will be redesigned after the pilot (§2).

### PR-C `home-compact-live-strip` (Account A)
Mockups: [mockup-home-live-strip.png](assets/2026-11-28/mockup-home-live-strip.png), [mockup-home-sleep-menu.png](assets/2026-11-28/mockup-home-sleep-menu.png), `home-live-strip.html`.

**Layout and surface**
- Both running timers sit on **one quiet surface** (`elevatedSurface`, about 22 pt radius), separated by a 0.5 pt hairline.
- No colored outlines and **no pulsing dots**: each timer gets a static 7 pt dot in its category ink.
- Each row has:
  - a title line: what it is (plus the sleep location), with "od HH:MM" on the right
  - **big digits on their own line** (rule R1)
  - one action row

**Sleep row:** `[Zaustavi]` (flexible width) + `[•••]` (48×48). The ••• sheet holds:
- location chips (Krevetac / Naručje / Kolica / Aktivan san)
- "Ispravi vreme početka"
- "Odbaci tajmer" at the bottom, quiet warning ink, followed by the existing Undo capsule

**Nursing row:**
- A **Leva | Desna two-part toggle on the digits line**, so it can never be confused with Save by position.
- "ukupno MM:SS" next to the start time.
- `[Sačuvaj podoj]` + `[•••]`. The ••• sheet holds Pauziraj/Nastavi, Ispravi vreme početka, and Odbaci (followed by Undo).

**Two timers running at once:** the **most recently started timer goes on top with full-size digits** (about `.largeTitle` rounded bold). The older one sits below, smaller (about `.title2`). The order is frozen while both run, so nothing jumps under the thumb. *(Not yet shown in the mockup; this is the decided behavior.)*

**Night Calm 21:00–07:00:** the main buttons use a **tonal fill** (dark accent tint with mint text and a 0.5 pt rim) instead of solid mint. By day they stay solid.

**Rule R2 on Home:**
- While sleep runs, hide the Danas "Spavanje" line, and the Spavanje pad shows "Ispravi vreme".
- While nursing runs, hide the big "Poslednji podoj" hero; Danas shows quiet rows.

**Unchanged:** 1-tap stop and save with no confirmation, the Undo capsule, the quick-capture deck below, Live Activities, VoiceOver actions, and `accessibilityIdentifier`s. Keep existing IDs where the elements survive, and update the UI tests that tap removed buttons so they go through the ••• sheet instead.

### PR-D `calm-copy-and-stale-hero` (Account A)
- **D1 Stale hero:**
  - When the last feed is more than 24 h old, the hero shows a quiet absolute date ("23. nov u 16:21") at `.title2`, and the "od početka" qualifier hides.
  - Under 24 h, nothing changes.
  - Implement as a pure function in `HomeDanasSummary` with a `@Test`.
- **D2:** Move "Privatno" and "Arhivirano" (`HistoryTimelineRows.swift:211,217`, currently hard-coded `pick(...)`) into `Localizable.xcstrings`.
- **D3:** Postcard copy changes "Pozdrav od nas!" to "Pozdrav od nas." (`FamilyPostcardFormatter.swift:38,163,173`). Flag it for the Serbian proofreader.
- **D4:** The empty Home says "nothing yet" once, not twice ("Još nema unosa za danas." plus "Dodirni dugme iznad…"). Keep one line.

### PR-E `zapisi-filter-peek` (Account A, about 1 h, may fold into PR-D)
- The Zapisi filter capsule is clipped at the screen edge with no scroll hint (`HistoryFilterBar.swift:18-41`).
- Give each chip its own background, drop the outer capsule, and add trailing content margins so the last chip visibly peeks.

### Pilot kit (Account C, pre-pilot queue item #4)
- At the Day-7 and Day-21 check-ins, ask: **"The last time you opened Ritam, what were you looking for?"**
- Then show [mockup-ritam-concept-c.png](assets/2026-11-28/mockup-ritam-concept-c.png) and ask **"Would this help?"**
- Do not ask "Do you compare days?", which is leading and biased by today's hard-to-read rings.
- Also ask at Day 7: **"Did anyone else (partner, grandparent, nanny) need to log or check the baby's day this week? How did you handle it?"** This tests the adversarial audit's top churn risk, the missing multi-caregiver sync (the v1.1 CKShare partner sync is already planned), without promising anything.

## 2. Post-pilot Ritam redesign — Concept C (Founder Decision #15, spec later via `/brainstorm`)
Mockups: [mockup-ritam-concept-c.png](assets/2026-11-28/mockup-ritam-concept-c.png), [mockup-ritam-arc-tapped.png](assets/2026-11-28/mockup-ritam-arc-tapped.png), `ritam-concept-c.html`.

**The ring and the strip**
- **One thick ring for the selected view**, plus a **7-row linear strip** (no scrolling) that is also the day picker. The day chips are removed.
- At the largest accessibility sizes, each strip label stacks above its bar.

**Colors and labels**
- **One sleep color.** Night (20:00–06:30) is shown only by a darker track segment.
- Day-mode sleep color is a softer slate, about `#5A7283` (verify ≥ 3:1 on linen). Night keeps `#8BA9BC`.
- The day/night split is shown in words under the ring: "noć 5 h 5 min · dan 3 h 45 min · najduži 2 h 55 min".
- **Two-item legend:** San, Hranjenje.
- The "Dodirni dan ili luk sna" hint stays until the first tap on an arc or row, then never returns.

**Ring marks**
- Feeds are small ticks just outside the ring.
- "Now" is a dot on the ring, not a dashed spoke from the center.
- The future part of today is a fainter track, so it reads as "not yet", not "missing".

**Interaction**
- Tapping an arc shows its times **in the ring's center** ("02:45–05:40 · 2 h 55 min", or "spava od 02:45 · već 32 min" for an ongoing sleep).
- The center reverts after 6 s or a tap on empty space.
- This **supersedes the v1.1 Clock Scrub loupe**; record that in the decision log.

**"Noćas" view**
- Opening Ritam between 21:00 and 07:00 shows **"Noćas · od 18:00"**: yesterday 18:00 → now, with sleeps that cross midnight merged into one arc.
- The strip rows it spans are softly highlighted.
- This is a display window only. **Midnight stays the boundary** for counts, the strip, CSV, and exports.
- Every view states its window in the center title ("Noćas · od 18:00" / "Danas · od ponoći"), so the two night numbers never look contradictory.

**Remaining behavior**
- **Motion:** the arcs draw in once (0.7 s, the `draw` token) on first open. It's instant under Reduce Motion and never replays on tab switches.
- **Sun rim:** removed from the in-app ring and kept only on the Sticker and Razglednica exports. This **amends Founder Decision #11 / ADR-027 WOW-002**; it needs a written amendment.
- **Kept:** the shared `RhythmRingRenderer`, no scores or targets or comparisons, and concentric multi-day art reserved for v1.1 Growth Rings.
- **Open, decide in the spec using pilot data:** whether the strip becomes the main view or a secondary one.

## 3. Already shipped — do not rebuild
- 0 ms commit-and-dismiss.
- Floating Undo capsule (4.5 s, or 9 s under VoiceOver/AX).
- Sculpted CoreHaptics with the Night clamp.
- 3-pad bedside deck.
- Canvas-first Home.
- Leaf `LiveElapsedText`.
- Reduce Motion static badge.

The external playbook's Top 10 is essentially done. Where it conflicts with an ADR, **ADR-025 wins**.
