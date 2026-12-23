# First Light: Native Decisions, Gap Map and Visual Gate

> **Status:** Decided by the Product Owner on `2026-12-21` (`FD #32`, [`ADR-043`](../../ios/DECISIONS.md)). Items marked **Pending** are not approved: the app keeps today's behavior until the Product Owner decides.
> **What this is:** the bridge between the six chosen First Light browser studies and the real app. It records what was decided, what still differs, and which session owns each difference. It changes no app code and is **not a visual PASS** for the app.
> **Baseline:** app views from commit `95e3e9a6ffc399f28384c441f7e7f42f0af5621d` (one-tap bedside Home PR 4 before its last fix; checked against the merged version `7f6e1f0`, see §8), iPhone 17e Simulator, iOS 27.2, `2026-12-21`.
> **Session names:** First Light sessions carry the prefix `FL-` here, because `FD #28` already uses `M1` to `M6` for the hedgehog PRs.

## 1. What the Product Owner decided (never re-ask)

| ID | Question | Decision | Overturns |
|---|---|---|---|
| **FL-D1** | Home layout | **Wide feeding pad and an open lake.** The time sits directly on the scene, with no hero card. | `FD #30` item 1 equal widths (`2026-12-20`); the bedside spec §2 note that kept the wide pad open; `ADR-034` spec §6.1 item 2 (hero card surface) |
| **FL-D2** | First launch | **The real empty Home replaces the three Welcome steps.** Language, CSV import, the privacy line and both legal links stay visible on it. | `ADR-034` spec §6.4 and the three-step Welcome shipped after it |
| **FL-D3** | Night Home | **The blossom lakeshore, fully still.** Only running timer digits change. | `FD #29` item 1 Burrow, on Home; `FD #28` night idle set and night breath (`ADR-024` §7.9 amendment), on Home; the bedside spec §4 night breath at +150 ms |
| **FL-D4** | Start of P1 | P1 is written on top of the open PR 4 branch instead of waiting for it. It covers P1 only. | The packet's start condition, for this docs PR only |

**FL-D1 in detail**

- Width ratio about **1.58 : 1 : 1** as measured in the Home study (the first-launch and night studies draw about 1.5), feeding pad first, in every feeding mode, by day and at night, also while a timer runs. App order stays Hranjenje, Pelena, Spavanje. Height stays 76 pt.
- Measured fit on a 390 pt phone (20 pt insets, 8 pt gaps): the wide pad is about 147 pt and each narrow pad 93 pt, which leaves about 77 pt for text. `Završi san` needs about 75 pt, so it fits with almost nothing to spare. On a 375 pt screen there is about 73 pt, so it relies on today's 0.75 minimum scale. `Završi podoj` (about 90 pt) gains room.
- From AX1 the pads stack at full width, as today.
- Everything else in `ADR-042` stands: one-tap rules, tray, guards, hold for details, pill, bare Night Home.

**FL-D3 in detail**

- The scene, the petals and the hedgehog do not move at night: no breath, blink, nose twitch, drift dots or reaction after a log.
- How a pressed pad, the tray, the pill and a tap on the hedgehog respond at night is **not** decided: Q18.
- The curled pose is scenery. Only a running timer says that a sleep is logged.
- By day `FD #28` stands. Its tested Core rules stay in the code; Home simply does not use the night set. Other screens and widgets are unchanged.

**Answered at the FL-H5 start gate (Product Owner, `2026-12-21`, question cards; never re-ask)**

| ID | Question | Answer | Changes |
|---|---|---|---|
| **Q15** | Release and start | First Light ships **after `1.0.0-beta.2`**, in the next beta. Its code may be built and reviewed now, but **no First Light PR merges until `v1.0.0-beta.2` is tagged** on the app code of `main` `5338a132` (the same app code as the audited `7f6e1f0`). The tag itself is a separate release mission that needs its own authorization. **Amended later on `2026-12-21` (Product Owner, chat):** FL-H5 was merged before the tag and without the visual gate, on the Product Owner's direct call (`#203`, `#204`). So `v1.0.0-beta.2` must be tagged on `4dfea1d2` or earlier app code, and a visual check of FL-H5 on `main` is still owed. | The earlier "no First Light code starts" wording |
| **Q1** | Large daytime number | **Time since the last feed stays large**, with the clock time below it. Night keeps the clock time (`ADR-037`). Approved exception to the Home study. | Nothing in the app |
| **Q2** | Danas | **One quiet line** of today's totals instead of three colored tiles. | `ADR-034` spec §6.1 item 3 (soft tiles) |
| **Q3** | Bubble, banner, peek, calm space, pill | **All three stay, in today's order.** The calm space is part of the open scene. The pill gets its own room **above** the `Poslednji zapisi` heading, so it covers no text. | Where the pill rests on Home (bedside spec §5) |
| **Q4** | Two timers | Each timer keeps its `•••` menu, nursing keeps Leva and Desna in view, the **two extra stop buttons go** (the pads stop each timer), and the **hedgehog stays as scenery**. One running timer was not part of the question and keeps its stop button. | The compact two-timer card (`CALM-UX-003`, Premium Audit v2 item 3) |
| **Q5** | Pad icons | **Today's drop, leaf and moon stay above the label** on all three pads, also on the wide pad. No new art. Approved exception to the studies. | Nothing in the app |

**Answered at the FL-F1 start gate (Product Owner, `2026-12-21`, question cards; never re-ask)**

| ID | Question | Answer | Changes |
|---|---|---|---|
| **Q16** | Words on the first screen | Title **`Prvi zapis` / `Your first entry`**, today's privacy line under it, **no hint**, import link **`Uvezi zapise (CSV)` / `Import history (CSV)`**. The longer privacy line and `(CSV)` are approved exceptions to the first-launch study. | The empty card's sentence and hint |
| **Language** | Where the language control sits on the empty Home | A **small round `EN` / `SR` button** (44 pt, names the language it switches to) left of the moon, **only while Home is empty**. Settings keeps the switch. Approved exception to the study's `English` text button. | The `SR · EN` pill on Welcome |

**Answered for the rest of First Light (Product Owner, `2026-12-21` and `2026-12-22`, question cards; never re-ask)**

The Product Owner had the Home, Zapisi and Ritam boards of the local preview (study, app of that day, new version) before the `2026-12-22` answers.

| ID | Question | Answer | Changes |
|---|---|---|---|
| **Q6** | `Pokreni san` and chevrons | **`Spavanje` stays; pads whose tap opens choices get a small chevron.** | The plain pads |
| **Q7** | Scene art | **The larger day and night pair painted in Codex** on `2026-12-21`. AI-made art in the app is accepted. Scene art has its own **2 MB limit**, apart from the 12 MB mascot cap. | No scene art |
| **Q8** | Night clock | **Warm cream** (`#EFDDC8`, shipped by FL-N1), still to be checked for glare on a real iPhone. | `#D2CEC4` |
| **Q9** | Greeting and ripple | **FL-M1B adds the daytime greeting and one ripple after a daytime save.** | `FD #28` M2, M3, M5 and M6 stay queued |
| **Q10** | Later `FD #29` stages | **Paused** until First Light is on the phone. | `ADR-041` stays Proposed |
| **Q12** | Zapisi | **Day map above a continuous list.** Older days stay reachable by scrolling, the care row and today's rows stay, and at equal times the touched category comes first. | The list alone |
| **Q13** | Ritam dial | **Midnight stays on top.** Approved exception to the study. | Nothing in the app |
| **Q14** | Weekly facts | **Numbers, with the counts always shown** (shipped by FL-R2; **amended `2026-12-23` in FL-Q3**, see below). A fact the weekly report holds back is left out alone, with its reason in place of the numbers. | Sentence and rings |
| **Q17** | Ritam controls | **Arrows for days and for entries.** Sharing and the night, day and longest line stay. The clock title goes. | The title |
| **Q18** | Night Home and touch | **Fully still.** A pressed pad only changes shade, the tray and the pill fade in without sliding, and a tap on the hedgehog does nothing. | `FD #30` D12 timings, at night only |
| **Q19** | Launch screen at night | **Stays as it is, recorded as an iOS limit** (`2026-12-22`). iOS picks the launch colour from the phone's appearance before the app runs, never from the hour: cream in Light mode, dark in Dark mode. | Nothing in the app |
| **Merges** | Who merges the remaining visual PRs | **An agent may merge without a new yes** when an independent reviewer has passed the exact head, every required check is green and the result matches the boards. The Product Owner gets the pictures after each merge. Tier T3 files still need the Product Owner's yes. | §6 steps 5 and 7, for the visual PRs from FL-F2 to FL-R2 |

**Answered after the FL-Q2 final audit (Product Owner, `2026-12-23`; never re-ask)**

| # | Question | Answer | Changes |
|---|---|---|---|
| **1** | Empty Zapisi (two hedgehogs) | **Only the hedgehog in the painted header.** The `Još nema zapisa` card keeps its words and loses its drawing (shipped by FL-Q3). | The resting hedgehog inside the empty Zapisi card |
| **2** | 30% logging-rate reason in the week view | **A short reason in view with no rates; the two rates (`ova nedelja: 7,0 · prošla: 4,0`) stand behind `Zašto?`** for both the sleep fact and the evenings fact (shipped by FL-Q3). | The inline rates added in FL-R2 |
| **3** | Running-week counts (`od 7` vs nights/evenings so far) | **Amends Q14 and the accepted week board:** the running week counts only the nights and evenings so far (`2 od 2 noći` on a Wednesday with both past nights logged, not `2 od 7`), taking the passed-night / passed-evening rule from `WeeklyChangeEvaluator`. A finished week stays `od 7`. On a Monday before any night or evening has passed, it reads `"još nije prošla nijedna noć"` / `"no night has passed yet"` (and `"još nije prošlo nijedno veče"` / `"no evening has passed yet"`) so it never reads `0 od 0`. VoiceOver and `Zašto?` read the same numbers (shipped by FL-Q3). | The accepted week board's `od 7` for the running week (`Q14`) |
| **4** | Still night on Home (`HomeNightStillness`) | **Stays as built:** Night look at any hour, or 21:00 to 07:00 in the Day look. | Confirms FL-N1's reading of Q18 |

**Answered from the D01 bottle study (Product Owner, `2026-12-23`, question cards; never re-ask)**

| ID | Question | Answer | Changes |
|---|---|---|---|
| **Q11, control** | How to correct a bottle amount | **Presets with fine steps:** 30, 60, 90, 120, 150, 180, with -5 and +5 beside the number. The amount comes first, Save is always in view, and time, contents, method and note are rows below. One line under a changed amount says what it was and that the next bottle stays the same. No amount stays apart from zero. | The amount below time, method and contents; Save at the end of the scroll |
| **Q11, Undo** | Buttons after a correction | **None**, as in `FD #30`. An edit never changes the usual amount. | Nothing in the app |
| **FL-L2 scope** | Edit sheets that share the code | **Only a saved bottle gets the new layout** (shipped by FL-L2). Diaper, sleep and tummy time stay as they are; a nursing entry switched to a bottle gets the new control in today's sheet. The time row holds the full time control with its slider and older date. | - |
| **FL-L3 scope** | What holding the feeding pad opens | **The full study sheet with formula feeding:** the amount first, rows below it, Save always in view. Saving at once logs the usual amount, so the separate quick button is gone there. Breastfeeding and mixed feeding keep today's sheet with the timers and get the same control under `Više detalja`. | The quick button and the folded details, with formula feeding only |
| **FL-L2 and FL-L3, nursing** | A bottle switched to nursing in the bottle form | **Side and durations replace the amount** (approved exception, plan of FL-L2 on `2026-12-23`). The study shows only the side; the app keeps its duration steppers, so no saved field is lost. | - |
| **FL-L3, line** | A word when a new bottle changes the usual amount | **Yes, the study's line:** `Sledeća flašica biće 95 ml.` It never says what it was, because nothing was saved before. | The usual amount changed without a word |

The study is `D01-chosen-presets.html` (on the Product Owner's Mac, outside the repo), SHA-256 `61514a516e4766fba7feb3dc2299779ee1c0cbc50f85a4b58e8fd842d58bae61`. FL-L3 brought the same control to the detailed entry.

Nothing in §5 is open.

Q4 in FL-H5 covers the controls and the hedgehog. The studies' side-by-side layout and the night stillness stay with FL-N1.

## 2. Settled earlier (not reopened)

| Topic | Rule that wins | Source |
|---|---|---|
| Pad order and 76 pt height | Hranjenje, Pelena, Spavanje. The studies' order is not adopted. | `ADR-042`, study brief ("retain the existing app order") |
| `Prikaži sve` position | On the painted night Home it rests just above the pads, as on the accepted Home boards. This replaces the earlier place under the hero (`FD #30` D11, `2026-12-20`). Shipped with FL-M1A (`#210`) | Home boards the Product Owner had before the `2026-12-22` answers |
| Two running timers | Side by side, each with its clock, start time and `•••` menu. Home no longer shows the total nursing time or the sleep place there. Shipped with FL-M1A (`#210`) | The same boards |
| Word on the formula pad | `Hranjenje` with the usual amount under it, not the study's `Bottle` | Bedside spec §2, Product Owner `2026-12-20` |
| Dimmed screen behind the open tray | Stays. The study does not dim. | Bedside spec §2 |
| Confirmation pill | Glass capsule, not the studies' green bar | PR 4 plan |
| After an edit | `Izmena je sačuvana` with no buttons | `FD #30`, bedside spec §5 |
| Tab bar, `•••` menu, moon and sun button | Stay on every tab. The studies leave them out. | `ADR-034` §6.1 |
| Type, colors, surfaces | The app's own fonts and tokens. The studies' serif titles and green chips are not adopted. | `ADR-031`, `ADR-034`, First Light START |
| English words | `Diaper` and `Little Rhythm`, not `Nappy` and `Mali Ritam` | Shipped copy |
| Animation tools | SwiftUI only, no new SDK. `ADR-041` (Rive) stays Proposed and no First Light session may depend on it. | `AGENTS.md` invariant 1 |
| Landscape | The blossom shore (center column of the atlas) replaces the flat hills drawn in the Home and Already home studies | Blossom brief |

## 3. First launch map (FL-D2, owner FL-F1)

| Part | Today | After FL-F1 | Must stay true |
|---|---|---|---|
| Entry | `RootView`: storage error, then loading, then Welcome while `hasCompletedOnboarding` is false, then the tabs | The same order without the Welcome branch | A locked, loading or failed store never shows an empty Home |
| Language | `SR · EN` pill on Welcome; Settings | The round `EN` / `SR` button in the header of the empty Home; Settings unchanged | Switching saves `preferredLocale` at once |
| CSV import | Welcome link and Settings, both open `OnboardingCSVImportSheet`. After an import from Welcome the parent still has to leave Welcome. | The link `Uvezi zapise (CSV)` above the pads opens the same sheet, and Home shows the imported history right after it closes | Cancel changes nothing. An import is never celebrated as a first log. |
| Privacy | The line "Podaci ostaju samo na ovom iPhone-u i u tvojoj rezervnoj kopiji. Bez naloga i praćenja." / "Records stay only on this iPhone and in your own device backup. No account, no tracking." | The same line under the title `Prvi zapis` | Backup wording stays correct (`ADR-032`) |
| Legal | Privacy Policy and Terms on Welcome; Settings | Both links on the empty Home; Settings unchanged | Night links keep `NightSafeLink` |
| Name, birth date | Welcome step 2; Settings | Settings only | Optional, never requested |
| Feeding mode | Welcome step 3; Settings | Settings only. New installs start as `combo` with no known last side. | The usual bottle is the app's own default, never the studies' 120 mL |
| `Ubeleži hranjenje odmah` | A Welcome button that opens the feed sheet | Removed: the pads are already there | |
| Completion flag | Set by finishing, skipping, the quick feed or joining Zajedno | Still needed: the late-night look, the pad hint and the review prompt read it. Proposed: set once, when the first writable Home appears, without the soft tick that `completeOnboarding()` plays today. | Never derived from an empty journal. Undoing the only entry never replays a greeting. |
| Reset | `Obriši sve podatke` returns to Welcome | Returns to the empty Home with default settings | Erase itself is unchanged |
| Existing installs | Flag already true | No visible change | No migration, zero DDL |

Tests that open or skip Welcome today and must change with FL-F1: `WelcomeCaptureUITests`, `CraftForgivenessUITests`, `R9AccessibilityUITests`, `LittleRhythmAppUITests`, `MotionTourUITests`, `FullAppTourUITests`, `BedsidePadsTrayUITests`, `BedsideMomentPillUITests` and `LittleRhythmVisualQATests`.

## 4. Gap and owner map

Every row compares the chosen study with the baseline. **Decided** means the target is approved and only the work is missing. **Pending** points to §5.

| Sheet | Chosen study | App today | Owner | Status | Done when |
|---|---|---|---|---|---|
| BL1 | Feeding pad about 1.58 times wider | Three equal pads | **FL-H5** | Decided (D1) | Ratio measured; the longest Serbian words fit at 375 and 390 pt |
| BL1 | Time directly on the scene, hedgehog below it | White hero card, hedgehog beside the time | **FL-H5** | Decided (D1) | No card surface; the time keeps its place through save, edit and undo |
| BL1 | Large clock time by day ("Last feed at 09:12") | Large elapsed time ("1 h 12 min") with the clock below | **FL-H5** | Decided (Q1): elapsed time stays large, approved exception | Shown as an approved exception in the pairs |
| BL1 | Quiet one-line totals | Three colored Danas tiles | **FL-H5** | Decided (Q2): the quiet line | One line, same numbers as today |
| BL1 | No morning bubble, banner or list peek | Bubble 07:00 to 11:00, Zajedno banner, `Poslednji zapisi` peek | **FL-H5** | Decided (Q3): all three stay | Each one has a place that never covers the time or the pads |
| BL1 | Calm water between the time and the pads | An empty calm space below Danas (`FD #30` D13) | **FL-H5** | Decided (Q3): part of the open scene | The space shows the scene, with no surface |
| BL1 | Tray: joined Left and Right, bottle apart, `Last side · Left` above | Same grouping. The last-side line exists in the app but is not in this capture: the test records had no nursing entry. | **FL-H5** | Structure matches; line not captured | Recaptured with a known last side and the wide pad |
| BL1 | The confirmation covers nothing | The pill covers the `Poslednji zapisi` heading | **FL-H5** | Decided (Q3): room above the heading | The pill never covers readable text |
| BL1 | Icon beside the label on the wide pad | Icon above the label | **FL-H5** | Decided (Q5): icon stays above the label, approved exception | Shown as an approved exception in the pairs |
| BL1 | One ripple on the water after a save, by day | No water, no ripple | **FL-M1B** | Decided (Q9) | Never at night or with Reduce Motion; never delays a tap |
| BL1 BL3 | Painted shore behind Home | Plain paper background | **FL-M1A** | Decided (D1), art chosen, Q7 | Art matches the center column; the text stays readable |
| BL2 | Empty Home is the first screen | Three Welcome steps, then an empty card | **FL-F1** | Decided (D2) | §3 passes for clean, returning, locked, importing and reset installs |
| BL2 | Title `Prvi zapis` / `Your first entry`, line `Nalog nije potreban.`, link `Uvezi zapise` / `Import history` | `Ovde je mirno dok ne stigne prvi zapis.` with the hint `Dodirni „Hranjenje“ za prvi unos.`; the import link is only on Welcome | **FL-F1** | Decided (Q16): study title, longer privacy line and `(CSV)`, approved exceptions | Product Owner answer recorded; both languages fit |
| BL2 | Large hedgehog on the shore | Small hedgehog inside a card | **FL-H5** size, **FL-M1A** art | Decided (D1, D2) | No card; size and place compared with the study |
| BL2 | `Start sleep` / `Pokreni san`, small chevrons on pads that open choices | `Sleep` / `Spavanje`, no chevrons | **FL-F2** | Decided (Q6) | Product Owner answer recorded |
| BL2 | Bottle and nappy line icons | Drop and leaf symbols | **FL-F2** | Decided (Q5): today's symbols stay, approved exception | Shown as an approved exception in the pairs |
| BL3 | First daylight stretch about 2.9 s, later one blink | A waving still on Welcome, one morning wave on Home | **FL-M1B** | Decided in the study; `FD #28` overlap decided (Q9) | Any tap interrupts it; no haptic; never replays after Undo or import |
| BL4 | Still blossom night, warm clock | Dark card, breathing hedgehog, gray clock | **FL-M1A** art, **FL-N1** stillness | Decided (D3); clock color decided (Q8) | Two frames 10 s apart differ only in timer digits |
| BL4 | Two timers side by side, stop only on the pads | One card with side switch, two stop buttons and two menus | **FL-N1** layout, **FL-H5** controls | Decided (Q4): stop only on the pads, side switch and `•••` stay | Each stop ends only its own timer; side, pause and edit stay reachable |
| BL4 | The sleeping hedgehog stays on the shore while two timers run | Hidden while two timers run | **FL-N1** stillness, **FL-H5** presence | Decided (Q4): the hedgehog stays | The art never suggests a logged sleep |
| BL4 | Pads without a press bounce, no extra hedgehog cue | Night Calm press motion; a tap on the hedgehog gives one soft purr haptic and a slower breath for a few seconds | **FL-N1** | Decided (Q18) | Product Owner answer recorded |
| BL4 (extra still, §8) | Dark from the first frame | At night with the phone in Light mode, the launch screen is cream until Home draws | **FL-N1** | Decided (Q19): recorded as an iOS limit | Nothing to build |
| BL5 | Painted header, day arrows, map above the list | Continuous day sections, care row, no map | **FL-Z1** | Decided (Q12) | Marks match the visible rows; private care never appears on the map |
| BL5 | Rows: name over detail, time on the right | Time on the left, `•••` on the right | **FL-Z1** | Decided (Q12) | Product Owner answer recorded |
| BL5 | Sliding across the map selects an entry, a row tap edits | A row tap, `•••` or a swipe edits; there is no selection | **FL-Z2** | Decided (Q12) | Selecting never writes or opens an editor |
| BL5 | Two entries at 14:51 in a fixed order | The list sorts by the full time. When two entries have exactly the same time, an arbitrary id decides, so that order means nothing to a parent. | **FL-Z2** | Decided (Q12) | One fixed rule, the same in the list and on the map |
| BL6 | Shore in the ring center, day rows already on the first screen (five visible) | Larger ring, text center, days below the fold | **FL-R1** | Decided (Q13) | Exact facts replace the art on selection; Audio Graph and VoiceOver stay |
| BL6 | Day arrows, earlier and later arrows. No share button, no clock title, no night, day and longest line. | Share button, `24-časovni sat ritma` title, night, day and longest line. No arrows. | **FL-R1** | Decided (Q17) | Sharing is never dropped by accident |
| BL6 | Two weekly facts as large numbers, a painted strip, the date range and a `Why?` link | One sentence with counts, then small rings | **FL-R2** | Decided (Q14) | Same numbers and hiding rules as `WeeklyChangeReport` |

The studies cover neither AX sizes nor a regular-size phone. Each owner adds those pairs under §6.

## 5. Pending decisions

Rows marked **Answered** are decided: see §1. Nothing else here is approved. The owner asks the Product Owner before building, with at most three choices.

| ID | Open question | Proposal | Affects | App until then |
|---|---|---|---|---|
| Q1 | Clock time or elapsed time as the large daytime number? | **Answered `2026-12-21`, see §1.** Was proposed: Keep elapsed time large with the clock below it. `ADR-037` chose clock time for night only. | FL-H5, FL-F2 | Elapsed by day, clock at night |
| Q2 | Danas as the study's quiet line or today's tiles? | **Answered `2026-12-21`, see §1.** Was proposed: The quiet line: less color competing with the pads | FL-H5 | Tiles |
| Q3 | Where do the morning bubble, the Zajedno banner and the list peek go on the open scene, does the calm space (`FD #30` D13) become part of it, and where does the pill go so it does not cover the peek? | **Answered `2026-12-21`, see §1.** Was proposed: Keep all three, in today's order, let the calm space show the scene, and leave room for the pill above the peek | FL-H5 | Unchanged |
| Q4 | With two timers, where do the side switch, pause and edit live, and does the hedgehog stay? | **Answered `2026-12-21`, see §1.** Was proposed: Keep the side switch visible, drop the second set of stop buttons, and keep the hedgehog as scenery | FL-H5, FL-N1 | The timer card stays |
| Q5 | New bottle and nappy icons, and the icon beside the label on the wide pad? | **Answered `2026-12-21`, see §1.** Was proposed: Keep today's symbols above the label, no new assets | FL-H5, FL-F2, FL-Z1 | Drop and leaf, above the label |
| Q6 | `Pokreni san` and chevrons? | **Answered `2026-12-21`, see §1.** Was proposed: Keep `Spavanje`: `Pokreni san` needs about 84 pt and a narrow pad has about 77. Try the chevrons. | FL-F2 | Unchanged |
| Q7 | Scene art: source, rights, size | **Answered `2026-12-21` and `2026-12-22`, see §1.** Was proposed: The atlas has only 512 × 512 px per scene, and a full-width scene needs about 1,320 px. Make larger day and night art, record the tool and rights, then set a separate scene budget: the 12 MB mascot cap (app and widget art together) has only 766,213 bytes left, about 0.77 MB. PR M6 would free about 1.25 MB more. | FL-M1A, FL-M1B, FL-N1, FL-Z1, FL-R1 | No scene art ships |
| Q8 | Warm cream night clock? | **Answered `2026-12-21`, see §1.** Was proposed: Try it as a token, checked for contrast and glare on a real iPhone | FL-N1 | `#D2CEC4` |
| Q9 | Which open `FD #28` PRs (M2, M3, M5, M6) still ship, and does a save ripple the water by day? | **Answered `2026-12-21`, see §1.** Was proposed: FL-M1B owns the greeting on Home and tries the ripple; the others stay queued for daytime | FL-M1B | M1 and M4 are merged, the rest are not built |
| Q10 | Do the later `FD #29` stages (character bible, Rive audit, rigging) continue? | **Answered `2026-12-21`, see §1.** Was proposed: Pause them until First Light is on the phone | FL-M1A, FL-M1B | `ADR-041` stays Proposed |
| Q11 | Undo for a correction, and the detailed bottle control (D01) | **Answered `2026-12-23`, see §1.** | FL-L1 to FL-L3 | No buttons after an edit |
| Q12 | Zapisi: single day with arrows or continuous days? Care row? Row layout? Order at the same minute? | **Answered `2026-12-22`, see §1.** Was proposed: Keep older days reachable by scrolling, keep the care row and today's rows, and use the History brief's rule for equal times: the touched category first, then a fixed order by entry | FL-Z1, FL-Z2 | Unchanged |
| Q13 | Ritam: the study turns the night dial so 18 is on top | **Answered `2026-12-22`, see §1.** Was proposed: Keep midnight on top, so the clock always reads the same way | FL-R1 | 00 on top |
| Q14 | Weekly facts as numbers or a sentence? | **Answered `2026-12-22`, see §1.** Was proposed: Numbers, with the counts always shown | FL-R2 | Sentence and rings |
| Q15 | Which release carries First Light, and when does it open? | **Answered `2026-12-21`, see §1.** Was proposed: PR 4 is merged. Proposed: after its read-only audit is done and `1.0.0-beta.2` is protected by a tag | Every code session | No First Light code starts |
| Q16 | Words on the first screen: title, hint and import link | **Answered `2026-12-21`, see §1.** Was proposed: The study's `Prvi zapis` / `Your first entry`, with the privacy line under it, which already says that no account is needed. Drop the hint. Keep `CSV` in the import link so parents know which file works. | FL-F1 | Today's empty card and Welcome |
| Q17 | Ritam: arrows, share button, clock title, night, day and longest line | **Answered `2026-12-22`, see §1.** Was proposed: Add both pairs of arrows. Keep sharing and the night, day and longest line. Drop the title. | FL-R1 | Unchanged |
| Q18 | Night Home: how do a pressed pad, the tray, the pill and a tap on the hedgehog respond? | **Answered `2026-12-22`, see §1.** Was proposed: From the Low Light brief: no press bounce and no extra mascot cue, so a pressed pad only changes color and a tap on the hedgehog does nothing. Our addition: the tray and pill fade in without sliding. **Clash:** the Product Owner confirmed today's timings in `FD #30` D12 ("Feels right; keep these timings"), so this would change them at night only. | FL-N1 | Night Calm motion (bedside spec §4); a tap on the hedgehog gives one soft purr haptic and a slower breath |
| Q19 | Cream launch screen at night when the phone is in Light mode | **Answered `2026-12-22`, see §1.** Was proposed: iOS picks this color from the phone's appearance, not from the hour. Record it as a limit unless FL-N1 finds one color that is calm in both. | FL-N1 | Cream in Light mode, dark in Dark mode |

## 6. Visual gate (every visual PR from here on)

A visual PR may merge only after the Product Owner has seen the chosen study beside the running app and a fresh reviewer has confirmed the match **on the exact PR head**. This covers layout, copy that changes rendering, art, themes, gestures, transitions and shared components, including splits and fixes. Tests, scores and descriptions do not replace the comparison.

1. **Plan:** name the screens, the study and state for each, the approved exceptions, and the elements that must match. A visual with no approved reference stops for a design decision.
2. **Capture:** study on the left, app from the PR head on the right. Same records, time, timers, language and appearance. Whole screen, never only a crop. Label device, iOS, text size, full SHA and date.
3. **Cover:** Day and Night, `sr-Latn` and `en`, a compact and a regular phone, large text up to AX5, and each state the PR touches: empty, active, saved, failed, interrupted, restored. Motion needs clips of both sides from the same trigger, plus stills at contact, peak and rest, and a Reduce Motion check.
4. **Judge:** an independent reviewer opens both sides and marks every row `MATCH`, `APPROVED EXCEPTION`, `MISMATCH` or `MISSING`. Only the Product Owner can approve an exception.
5. **Decide:** PASS needs only `MATCH` and `APPROVED EXCEPTION`. `MISMATCH` means fix and repeat. `MISSING` means BLOCKED. A new head cancels the old verdict and approval. Check the live head again right before the merge.
6. **Older gaps:** a gap in §4 may stay only if this PR neither owns nor changes it, the comparison shows it, and the PR links it to its owner. No new regression and no open-ended "polish later".
7. A PASS never authorizes a merge, except as answered under **Merges** in §1. `FD #20`, independent review and the Product Owner's merge call still apply. The Simulator cannot prove haptics, glare or one-handed reach: label those `BLOCKED (needs Mac/device)`.

Copy this table into the PR and the handoff:

| Surface and state | Study and state | App SHA and device | Pair or clip | Difference | Verdict and approval |
|---|---|---|---|---|---|
| | | | | | `MISSING` until reviewed |

## 7. Order of work

`P1` (this PR) → **`FL-H5`** → `FL-F1` → `FL-F2` → `FL-M1A` → `FL-M1B` → `FL-N1` → `FL-L1` to `FL-L3` (D01 answered on `2026-12-23`; L1 and L2 are one PR) → `FL-Z1` → `FL-Z2` → `FL-R1` → `FL-R2` → final audit.

**FL-H5 · Wide pad and open Home** is new. It goes first so the first-launch work builds on the final pads.

- **Goal:** the wide feeding pad, and the time and hedgehog without a card, on today's paper background. No scene art: that is FL-M1A.
- **Start condition:** Q15 is answered and met, and Q1 to Q5 are answered as far as they touch Home. All six were answered on `2026-12-21` (§1). FL-H5 is merged (`#203` wide pad, `#204` open Home), ahead of the tag and without a visual PASS, on the Product Owner's call.
- **Likely files:** `Views/Home/HomeQuickCaptureActions.swift`, `HomeHeroCard.swift`, `HomeEmptyStateCard.swift`, `HomeDanasBlock.swift`, `HomeLiveTimerSurface.swift`, `HomeBedsideLayout.swift`, `Views/HomeView.swift`, and their UI tests.
- **Keep:** every rule of `ADR-042`, one haptic per action, zero DDL.
- **Split** into pad width, then open hero, if the plan exceeds 450 net Swift lines.

## 8. Evidence

The sheets and their inputs stay on the Product Owner's Mac, outside the repo, as evidence set `FL-P1-BASELINE-2026-12-21`. The private relay carries the path. Records are synthetic and match the studies. The app views are unchanged from the baseline commit; only the debug-only test seeder was extended in a scratch copy.

| ID | Study | SHA-256 of the study | SHA-256 of the sheet |
|---|---|---|---|
| BL1 | `Still-Water-Home.html` | `547d9906715b5f39f2074b82ab760a2587ced83621dcff64c5d9fd333a22ea0b` | `800be3c647ff0cb40b7ac0e1aad952850f71cc00329f91f069fe498283de2b87` |
| BL2 | `Already-Home.html` | `2b83958e6cadb044ec158c525ea331fb3a2ecd3ad7a83d65ce23dc73207cae37` | `0d52e918dec9eeb014052879548352a073aeb7b3c1a1e15a88068bd5e3f97abd` |
| BL3 | `Blossom-Visits.html` | `b7737f5294275cb04e3220b477c463951e4cb7d6a960548b94b87e64fd78d4e1` | `2996a0f6763c14928d610daa3027ecebb5a7c275aa1ecf6be4219a9a0b436971` |
| BL4 | `Low-Light.html` | `30b9c7bf032ade80bd786e43d6d95d1b08ae3945528e79e48b9de5f471df148f` | `885a313be4cda190f30a3538e1907f4fa0982553ce3f65583896b0ba1d904957` |
| BL5 | `Slide.html` | `6c914cc8bc1a2465d3a55fb8dad9540a6ad1b7798ed23b709a279040b37af30a` | `6e31e00e3b8b2be70516cd205e728320befc2bb0eeb356b9d47504e9196c3975` |
| BL6 | `Still-Water-Rhythm.html` | `40ada9088bf3c99df6af99b0ddcc322c4bded75184263490aec09627a9f3eeb4` | `3da4240a5ce61f9ba58753ce85e11e1fb1667b055ceaf129424c115e66683e6f` |

Blossom atlas (`Still-Water.png`): `d46413835b4c767fa512014ce429bead729d1bc431f6679b1f3853b7c8e3a812`.

Launch screen still for Q19 (`night-launch-screen-light-mode.png`, in the same set, not on a sheet): `30d2240948d213de86d200fab4b1eff5cf092cb298766b549eac6b787843fea6`.

Limits:

- One phone size, default text size, Simulator only.
- The study frames are 367 to 400 pt wide and shorter than the app's 390 × 844, so compare composition, not exact positions.
- The app has no greeting to film, so BL3 compares stills.
- The confirmation pills in BL1 ("After one tap on the bottle") and BL3 came from test records, not from a real tap. The pad's one-second check shows in the BL3 still and not in the BL1 still.
- Two pairs do not have fully equal records: the BL1 tray has no known last side, and the BL3 return study has one entry while the app has a full day.
- The BL4 two-timer stills were taken at an app clock of 03:02 instead of 03:08, because live timers need the real clock. Their status bar shows the Mac's time.
- PR 4 merged as `7f6e1f0` after these captures. Between `95e3e9a` and that commit the app code changed only how long a timer-start pill lives (`AppStore+BedsidePill.swift`, `AppStore.swift`, `RootView.swift`, `BedsideMoment.swift`). No sheet shows a timer-start pill and no layout, copy, color or art changed, so nothing was retaken and the checksums stand.
