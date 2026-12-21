# One-Tap Bedside Home: Spec

> **Status:** Decided by the Product Owner on `2026-12-07` (`FD #30`, [`ADR-042`](../../ios/DECISIONS.md)) in two interactive rounds (D1–D13, the recommended option every time). Ships in **`v1.0.0-beta.2`**, before the Wave 1 moms. TestFlight Build #1 (`v1.0.0-beta.1`) goes to the founder's iPhone unchanged.
> **Mockup:** [`assets/2026-12-07/one-tap-bedside-home-mockup.html`](assets/2026-12-07/one-tap-bedside-home-mockup.html). Open it in a browser. It shows Day 14:20 and Night 03:12 side by side, and has a ¼× speed, Reduce Motion, feeding mode and SR/EN switches. A timeline lights up every step of a log. It is a sketch, not app code, and has no real data.
> **Build plan:** [`../plans/2026-12-07-one-tap-bedside-home-sessions.md`](../plans/2026-12-07-one-tap-bedside-home-sessions.md).
> **Amends:**
> - Build #1 spec §6.1 ([`2026-11-29-build1-premium-redesign-spec.md`](2026-11-29-build1-premium-redesign-spec.md)): pads go from 64 pt to 76 pt, a pad tap stays on Home, and Night Home shows the hero and pads only.
> - `ADR-026` decision 1 / `FD #10` (`CRAFT-007`): holding a Home pad opens the full sheet instead of the hold-to-start-timer menu.
>
> Everything else in `ADR-034`, `ADR-037`, `FD #27` and `FD #28` stands.

![Tray open by day (Pelena) and at night (Hranjenje, with the fact "Poslednja: Leva")](assets/2026-12-07/mockup-tray.png)

![After a log: the pill "Pelena · mokra" with Izmeni and Poništi by day; at night a sleep runs and the pad reads "Završi san"](assets/2026-12-07/mockup-logged.png)

## 0. Why

Every log already takes two taps. What breaks the flow is the sheet that slides up over the screen, a hold-to-start-timer shortcut nobody can see, and a Home screen that stacks up to ten sections above the pads. The goal is "the goal right now", in the Product Owner's words:

- a clean Home;
- logging that never leaves Home and feels seamless for a parent at 3 a.m.;
- premium motion in the moment of logging.

Everything else is secondary.

## 1. Founder answers (verbatim decisions; never re-ask)

| # | Question | Answer |
|---|---|---|
| D1 | What should one tap on a log pad do? | One tap when there is nothing to choose; two taps in place (no sheet) otherwise. |
| D2 | Should Hranjenje match the feeding mode chosen in onboarding? | Yes, match the feeding mode. |
| D3 | What stays on Home? | Bedside first, extras further down. |
| D4 | At night (21:00–07:00), how bare should Home be? | Hero and pads only. |
| D5 | Where should premium motion be felt first? | The moment of logging. |
| D6 | Where do the details go (bottle mL, "it was 20 min ago", notes)? | One tap away, never in the way: Izmeni on the pill; holding a pad opens the full sheet. |
| D7 | When should this land? | Build #1 goes unchanged to the founder's iPhone; this ships in beta.2 before the moms. |
| D8 | Where should a pad's choices open? | Above the pads, not in place of them. |
| D9 | How tall should the pads be? | 76 pt. |
| D10 | While a nursing timer runs, should the Hranjenje pad become Završi podoj? | Yes, the same rule as sleep. |
| D11 | At night, keep the quiet Prikaži sve link under the hero? | Keep it. |
| D12 | How does the logging moment feel? | Feels right; keep these timings. |
| D13 | By day, what goes in the space between Danas and Poslednji zapisi? | Keep the calm space. |

## 2. Pads: what one tap does (D1, D2, D10)

| Pad shows | When | One tap | Taps to log |
|---|---|---|---|
| **Spavanje** | no sleep running | starts the sleep timer now | 1 |
| **Završi san** | a sleep is running | ends and saves the sleep | 1 |
| **Pelena** | always | opens the tray: Mokra · Prljava · Oboje. A choice saves. | 2 |
| **Hranjenje** (`breastfeeding`) | no nursing running | opens the tray: Leva · Desna, with the fact `Poslednja: Leva`. A side starts the nursing timer. | 2 |
| **Hranjenje** (`formula`) | no nursing running | saves a bottle with the usual amount (`effectiveDefaultBottleVolumeMl`), which the pad shows under its label (amended `2026-12-20`) | 1 |
| **Hranjenje** (`combo`) | no nursing running | opens the tray: Leva · Desna · Flašica (the usual amount under Flašica). A side starts the timer; Flašica saves. | 2 |
| **Završi podoj** | a nursing timer is running (any mode) | ends and saves the feed, like the live strip's Sačuvaj podoj | 1 |

Rules:

- **Formula pad amount (Product Owner, `2026-12-20`, PR 3):** in `formula` mode the Hranjenje pad shows the usual amount under its label (for example `90 ml`), so a parent can see what one tap saves. The three pads keep equal widths; the First Light wide bottle pad stays open for a later decision.
- **The tray** opens above the pads (D8) and is anchored to the tapped pad.
  - It is a matte surface (`elevated` token, pad radius), never Liquid Glass (FD #22.6).
  - Its choices are 76 pt tall, tinted like their pad, with Increase Contrast variants.
  - The feed tray shows `Poslednja: Leva` as a small caption. This is the factual `feedLastSideBadge` bound to `lastRecordedSingleBreastSide` (FD #27 D8). It is never a suggestion and never "Sledeća".
  - The three pads stay visible and tappable. The tapped pad keeps its pressed look while its tray is open.
  - A light scrim dims the content above the tray (not the pads).
- **Closing the tray** saves nothing. It closes when:
  - the same pad is tapped again;
  - another pad is tapped (that pad then does its own action);
  - the parent taps the scrim, scrolls, leaves Home, or a sheet opens;
  - the app goes to the background.

  The tray has no timeout and never saves on its own.
- **Double-tap guard** (pure Core rule with tests): the sheet used to absorb a sloppy double tap, so the guard does that job now.
  - After a pad saves or changes its word (Spavanje ↔ Završi san, Hranjenje ↔ Završi podoj), that pad ignores taps for **1.0 s**. This includes the formula one-tap save.
  - A second tap on the same pad within **0.35 s** of opening its tray is ignored, so a double tap leaves the tray open.
  - Ignored taps do nothing: no haptic, no copy.
- **Running timers:** the hero shows the running timer. That is rule R2: it is the only "in progress" signal on screen. The pad shows only its stop word. Switching sides and pausing stay on the hero's live timer surface, unchanged. When both timers run, each pad shows its own stop word and the hero keeps today's compact dual-timer card.
- **Zajedno:** the pads act on the shared timers exactly as today's buttons do. The earliest-start rule and its calm note are unchanged (FD #27).
- **Feeding mode** changed in Settings: the Hranjenje pad follows on the next render.

## 3. Home layout (D3, D4, D11, D13)

**Day.** At the default text size on a 6.1" iPhone, the first screen holds everything below with no scrolling:

1. Header.
2. Hero with the hedgehog, plus the morning bubble from 07:00 to 11:00.
3. The Zajedno banner, when present.
4. Danas.
5. A calm, empty space (D13: no new content).
6. The `Poslednji zapisi` heading, peeking just above the pads.
7. The pinned pads and the tab bar.

Below the fold, in today's order: Poslednji zapisi + Svi zapisi, the weekly change card (09:00–20:00, FD #27), the divider, the Zajedno hug row, Dnevna nega i vreme na stomaku, and the feedback or backup card. Nothing moves to another tab. On smaller screens or larger text, the first screen simply scrolls; nothing is cut or hidden.

**Night.** Top to bottom:

1. Header.
2. Hero (the still clock time, per `ADR-037`).
3. The Zajedno banner, when present.
4. A quiet **`Prikaži sve`** link.
5. The pads.

Danas, the entries, care, the hug row and the cards are not shown.

- `Prikaži sve` fades them in under the hero (`appear` token, no stagger at night), and **`Sakrij`** hides them again.
- The choice is screen state only. It resets when the parent leaves Home or the app goes to the background, and is never stored.

**What counts as night.** Home is bare only when both are true:

- the Night look is showing (automatic hours, the moon toggle or system Dark Mode);
- the local time is in the Night Calm window, 21:00–07:00 (`MotionResolver.isNightCalm`).

So a phone in Dark Mode keeps the full Home at 15:00, and tapping the sun at 05:30 brings the full Home back.

**Unchanged:**

- the empty first-run Home (`HomeEmptyStateCard`);
- the one-time feed pad hint (`HomeFeedPadHintStrip`);
- the first-log settle.

**AX3 and larger** (the pads already stack from AX1; the tray follows them there too, Product Owner, 2026-12-21, PR 3):

- The pads stack vertically, as today, and the tray stacks its choices vertically above them, below the header.
- If the stacked tray does not fit between the header and the pads, that pad opens its full sheet instead. On a small phone this means the full sheet at every accessibility size; a large phone keeps the stacked diaper tray up to about AX3.
- The no-scroll Day first screen does not apply at these sizes.

## 4. The logging moment (D5, D12: keep these timings)

t = 0 is the moment the store confirms the write. Saves are durable before any visual and nothing waits for an animation; the 0 ms commit rule is unchanged. The tray starts folding back at the tap itself, and everything else is keyed to t = 0.

| t | Day | Night Calm (21:00–07:00) | Reduce Motion |
|---|---|---|---|
| tap | pad press 0.97, 100 ms easeOut; release spring 0.18 s, bounce 0 | 0.98, 120 ms; release 0.22 s | opacity 0.88, 100 ms |
| tap (tray pads) | tray unfolds out of the pad: `select` spring 0.22 s, bounce 0, from scale (0.86, 0.5) and +12 pt; choices follow at +40 ms, then +28 ms each | 0.26 s | 0.16 s crossfade |
| 0 | **one haptic**, today's per-action pattern (diaper saved, feed saved, timer started, sleep stopped); tray folds back, spring 0.18 s, bounce 0 | Night Calm haptic clamp; fold 0.22 s | haptic unchanged; 0.16 s fade |
| +60 ms | the Danas number rolls (`number` 0.28 s, bounce 0) and the hero updates | 0.32 s; Danas is hidden, so only the still clock time updates | 0.16 s crossfade |
| +110 ms | the pill rises: spring 0.35 s, bounce 0.16, from +28 pt and scale 0.94 | bounce 0.08 | 0.16 s fade |
| +120 ms | the pad icon becomes a soft check for 1.0 s, then returns (`select` spring) | same, `select` 0.26 s | 0.16 s crossfade |
| +150 ms | the hedgehog takes one deep breath with happy eyes (`FD #28` D2) | the sleeping hedgehog takes one slow, small breath | the hedgehog stays still |

Rules:

- **Hedgehog:** at most one reaction per 60 s burst (`ADR-037`). Starting or ending a timer keeps today's curl and wake behaviour instead of the breath.
- **Timer start:** no pad check. The pad's word crossfades to Završi san or Završi podoj (`select`), and the hero becomes the live timer at +60 ms.
- **Undo:**
  - The entry is removed at once.
  - One `undoSoft` haptic, a different shape from a save (`ADR-037`).
  - The pill slips down: spring 0.22 s, bounce 0.
  - The numbers and the hero roll back at +60 ms.
- **Interruptible:** a new tap cancels the visuals still pending from the last log, never its save.
- **No new loops:** the hedgehog stays the one living element on the screen (repeat period ≥ 2 s). No bounce on frequent actions (FD #22.5), and no sound anywhere.

## 5. The pill: Izmeni · Poništi (D6)

| After | Pill text (sr-Latn / en) | Izmeni opens | Poništi |
|---|---|---|---|
| diaper | `Pelena · mokra / prljava / mokra i prljava` / `Diaper · wet / dirty / wet and dirty` | `EventEditSheet` for that entry | deletes the entry (today's undo) |
| bottle | `Flašica · 120 mL` / `Bottle · 120 mL` (existing key) | `EventEditSheet` (change the amount) | deletes the entry |
| nursing started | `Dojenje · leva / desna` / `Nursing · left / right` | the running feed's sheet (side, pause) | discards the timer; no second pill |
| feed ended | `Hranjenje · 12 min` / `Feed · 12 min` | `EventEditSheet` | deletes the entry |
| sleep started | `Spavanje · od 14:20` / `Sleep · from 14:20` | `EditActiveSleepSheet` (fix the start time) | discards the timer; no second pill |
| sleep ended | `San · 1 h 2 min` / `Sleep · 1 h 2 min` | `EventEditSheet` | deletes the entry |
| edit saved | `Izmena je sačuvana` / `Change saved` | (no buttons) | (none) |

- Only the timer-start rows are new store behaviour. Today a timer start shows no pill. Poništi on a fresh start discards the draft silently, with the undo haptic.
- A discard of a running timer from its own sheet keeps today's "Vrati" pill.
- A timer-start pill closes when the app goes to the background (Product Owner, 2026-12-21). The pill's clock pauses there, so a Poništi hours later would wipe a long sleep or feed.
- Izmeni pauses the pill; Otkaži brings it back for its remaining time. A timer-start pill lives at most one minute, also behind its sheet (Product Owner, 2026-12-21), for the same reason as in the background.
- Changing the side of a nursing feed while its start pill is up counts as a saved correction: the pill reads "Izmena je sačuvana", with no Poništi. Later it is an ordinary side change and shows no pill.
- A feed or sleep shorter than a minute reads `< 1 min` (VoiceOver: `manje od minuta` / `less than a minute`).
- `Izmena je sačuvana` is shared with twelve-UX polish PR 3 ([plan](../plans/2026-12-06-twelve-ux-details-polish-plan.md)). Whichever PR lands first adds the one key, and the other reuses it.
- These stay as today:
  - Liquid Glass on iOS 26, with a solid fallback;
  - visible for 4.5 s (9 s with VoiceOver or accessibility text sizes), paused while touched;
  - swipe down to dismiss (24 pt or 110 pt/s);
  - the Home VoiceOver rotor action;
  - one save haptic and the pill in the same step (the `lint-copy.py` guard).

## 6. Holding a pad opens the full sheet (D6; amends `CRAFT-007`)

- Holding any pad for 0.5 s opens its full sheet: `FeedCaptureSheet`, `DiaperCaptureSheet` or `SleepCaptureSheet`, or for a running timer, that timer's sheet. The hold plays one `selectTick`.
- This replaces the `.contextMenu` "Pokreni tajmer…" hold (`holdForTimerAction`), whose job the tap now does. With it goes the last place that used `suggestedNextBreastSide`.
- The sheet stays the home of everything else:
  - backfill ("it was 20 min ago");
  - notes and stool details;
  - an unspecified diaper;
  - a finished feed without a timer;
  - an amount other than the usual one;
  - a finished sleep.
- Edit and delete are never only behind the hold (`ADR-024` (j)): Izmeni on the pill and Zapisi stay visible.
- **VoiceOver and Voice Control:**
  - Each pad keeps its label and `accessibilityInputLabels`, and gains a named action, `Sve opcije` / `All options`, that opens the same sheet.
  - Tray choices are buttons with their own labels and input labels (Mokra, Leva, Flašica…).
  - Focus moves to the first choice when a tray opens and back to the pad when it closes, and the escape gesture closes the tray.

## 7. Copy

New strings use `L10n` `pick()` (no `Localizable.xcstrings` edits by lanes), and every one carries a proofreader flag. The pill sentences live in Core (`SerbianFormatter+BedsidePill.swift`, flag `home.pill`), so the package tests cover both languages:

| Use | sr-Latn (Ekavica) | en |
|---|---|---|
| nursing pad while running | Završi podoj | End feed |
| pill action | Izmeni | Edit |
| edit confirmation | Izmena je sačuvana | Change saved |
| diaper pill | Pelena · mokra / prljava / mokra i prljava | Diaper · wet / dirty / wet and dirty |
| nursing started | Dojenje · leva / desna | Nursing · left / right |
| feed saved | Hranjenje · 12 min | Feed · 12 min |
| sleep started | Spavanje · od 14:20 | Sleep · from 14:20 |
| sleep saved | San · 1 h 2 min | Sleep · 1 h 2 min |
| night link | Prikaži sve / Sakrij | Show everything / Hide |
| VoiceOver action | Sve opcije | All options |

Reused as-is:

- Hranjenje, Pelena, Spavanje;
- Završi san (lint-guarded);
- Mokra, Prljava, Oboje;
- Leva, Desna;
- `Poslednja: Leva` (lint-guarded);
- `Flašica · %@`;
- Poništi.

Rules: Build #1 spec §8 (no "!", no emoji, gender-neutral, names in the nominative, 24 h clock, full CLDR plurals) and the `lint-copy.py` word lists.

## 8. Unchanged (out of scope)

- Widgets, Lock Screen, Live Activities and StandBy. The widget pads keep their 60 s guard (`ADR-036`).
- What the capture sheets contain, `EventEditSheet`, and Zapisi.
- SQLite v3 with zero DDL, plus backup, privacy and logging. Nothing new is stored: the night link is screen state, and the pad rules read the existing feeding mode, bottle default and timers.
- The rules for the hero, the morning bubble, the weekly card and Zajedno (FD #27). The hedgehog engine and its program (FD #28, FD #29).
- Liquid Glass only on the tab bar and the pill; no sound; the night clock-time hero (`ADR-037`).
- The FD #11 permanent rejects stay rejected. The tray is not the Liquid Glass quick-log morph: it is matte, keeps the three pads and adds no tap.

## 9. Edge cases

- **A write fails:** the tray has already closed. There is no haptic, check or pill, and today's error message shows.
- **The store is still saving the previous entry** (`isSubmitting`): the tap is dropped, as today.
- **Locked data** (`canPersistUserWrites` false): the pads behave as today.
- **A partner's change lands while a tray is open:** the tray closes if its pad changed meaning, for example the partner started the nursing timer.

## 10. Verification (the beta.2 PRs)

- **Core tests** (Linux and macOS):
  - the pad action rule for every pad × timer state × feeding mode;
  - the double-tap guard;
  - the night rule: Night look × the 20:59/21:00 and 06:59/07:00 boundaries, and a DST night;
  - the pill summary model in both languages, with plurals.
- **UI tests** (Tier 3):
  - one-tap sleep start and end;
  - the diaper tray (2 taps);
  - breast tray → timer → Završi podoj;
  - formula one tap and combo Flašica;
  - Izmeni → edit sheet, and Poništi after a timer start;
  - hold → sheet, and the `Sve opcije` action;
  - night Prikaži sve / Sakrij.

  Update the tests that tap a pad and expect a sheet (for example `CraftForgivenessUITests`). Keep the identifiers `home.action.feed|diaper|sleep` and add `home.tray.<pad>.<choice>`.
- **`lint-copy.py`:**
  - keep the Završi san and Poslednja guards;
  - add a guard that Home pads no longer use `holdForTimerAction`;
  - add a guard that the nursing stop word on Home comes from one `L10n` key.
- **Review:** every UI PR body carries a Motion Spec table ([`premium-ui` skill](../../.agents/skills/premium-ui/SKILL.md)) and scores ≥ 4 on every row of the Build #1 spec §9 rubric.
- **Founder iPhone (beta.2 TestFlight):** a one-thumb 3 a.m. pass:
  - log each pad with eyes half closed;
  - try a sloppy double tap on Spavanje;
  - undo a sleep start;
  - hold a pad for the sheet;
  - check the night bare Home and Prikaži sve.

  `BLOCKED (needs TestFlight on iPhone)` until then.
