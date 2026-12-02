# Premium Audit v2: every row 5/5 (Build #1, spec §9)

> **Follows:** [R10 premium audit](2026-12-01-r10-premium-audit.md) (gate: mean ≥ 4.6, no row < 4) · **Spec:** [`../design/2026-11-29-build1-premium-redesign-spec.md`](../design/2026-11-29-build1-premium-redesign-spec.md) §9 · **Canvas:** [Build #1 page, "Audit v2" board, beside the B1 designs](https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#artboard-AuditV2Backlog)
> **Audited:** `main` at `6d20aa0` (app code unchanged since R10 `#128`). **Evidence:** Codemagic `ios-screenshots` builds `6b0fca42` (first recorded run) and `6b0fd37b` (verification run after the strip fix), Simulator with synthetic seed data only: 23 screenshots, 8 per-journey screen recordings and their frame strips, plus source review. This PR changes CI and docs only.

## What changed in the evidence

`ios-screenshots` now builds once and runs 8 journeys, each with its own Simulator screen recording, result bundle and row in `logs/journeys.tsv`:

| Journey | What it shows |
|---|---|
| `01-screenshot-matrix` | The labelled screenshot matrix (Day, Night, sheets, Ritam, Nauka, Zapisi, handoff) |
| `02-home-motion-tour` | Feed save + Undo, nursing timer save + Undo, every tab, Ritam day strip and segments sheet, Zapisi filters |
| `03-onboarding-empty-mascot` | Welcome, Skip, empty Home, empty Ritam and Zapisi |
| `04-reduce-motion` | The same first run with Reduce Motion |
| `05-night-belgrade-0317` | Welcome at 03:17 Belgrade, first log, Ritam, sticker and postcard export |
| `06-bedside-flows` | Feed, nursing, sleep timer, Nauka, Ritam flows with audits |
| `07-ax5-sr-day` / `08-ax5-en-night` | Largest text (AX5) in Serbian Day and English Night, with Xcode audits |

`scripts/ci/frame_strips.py` turns each recording into a 12-frame overview and pages of change frames, each stamped with its time, so motion can be judged on an iPad or by an agent without playing video. Artifacts: `motion/*.mp4`, `strips/*.png`, `strips/strips.json`.

## Verdict

**Still passes the R10 gate (no row below 4), but 4 of the 12 rows are at 5/5.** Mean **4.33** (R10: 4.67). The recordings reopen rows 1, 2, 9 and 12, which R10 scored 5 from stills and source. Rows 7, 8 and 11 can only reach 5 on a real iPhone (and a Mac for Instruments), so no PR closes them.

## Rubric against the 5/5 bar

| # | Row | R10 | v2 | Evidence (v2) | What 5/5 needs | Backlog |
|---|---|---|---|---|---|---|
| 1 | First-glance hierarchy | 5 | **4** | Two chrome rows on Home (`Za smenu · ⋯ · ⚙` capsule above the name row; B1 has one header row). Empty first-run Home shows 5 dashes (hero + 3 tiles + list line). With nursing + sleep running at night, the timer card pushes Danas under the pads (`04-home-active-sleep-and-feed-dark`). | One header row; a calm empty state; Danas stays visible with two timers. | #3, #5, #7 |
| 2 | Colour and contrast | 5 | **4** | Tokens and contrast hold (Nauka citation measured 7.08:1 on the capture). But at 03:17 the welcome is Night v3 and Home switches to bright Day straight after "Preskoči za sada" (`05-night-belgrade-0317`, ~15 s): `autoNightHoursEnabled` defaults to off, so a 3 a.m. parent in system Light mode never sees Night v3 unless they tap the moon. | Night v3 at night by default; no bright switch after a night welcome. | #1 |
| 3 | Type | 5 | 5 | Tabular hero and tiles, New York in the reader, no AX5 truncation in either language. | Holds. Zapisi's ragged day summary (R10 debt) is the only blemish. | #9 |
| 4 | Ergonomics | 5 | 5 | Pads in the thumb zone; Undo pill clears the pads; AX5 stacks pads and the 2×2 tab bar. | Holds. | — |
| 5 | Depth | 5 | 5 | Plum shadows by day, rims at night, glass on the tab bar and Undo pill. | Holds; the top toolbar capsule goes with #7. | (#7) |
| 6 | Motion | 4 | 4 | Now seen, not just tested: (a) on Undo the hero sub-line flips back to "Dojka, desna · 07:24" while the value still reads "< 1 min" and rolls for about half a second (`02`, 73.5–74.3 s); (b) on save the "Poslednji zapisi" rows blank for one frame, then the new row fades in across the section header (`02`, ~70.2 s); (c) tab switches double-expose two different layouts during the 180 ms fade (`02`, Home → Ritam at 78.2 s; the Nauka → Zapisi frame at 102.9 s is held longer only because the test was querying the UI). Hitches still need the device. | Hero, Danas and list change as one; no blank frame; tab fade without double exposure. | #4, #8 |
| 7 | Haptics | 4 | 4 | Patterns unchanged; no new evidence possible in the Simulator. | Founder iPhone pass on a nightstand. | device |
| 8 | Mascot | 4 | 4 | Recordings show the splash hedgehog, the welcome pose, the sleeping hero at night and the empty-Ritam hedgehog; no frames trigger on idle breathing (calm, as intended). V1/V2/V5/V6 still run on the rig. | Device feel + Instruments rig RAM (Mac). | device / Mac |
| 9 | Copy | 5 | **4** | One screen, two words for one action: the running sleep timer says "Zaustavi" while the pad below says "Završi san". Danas tile labels mix cases ("Spavanje" vs "hranjenje", "mokra pelena"). New strings still wait for the proofreader. | One word per action; one case rule on tiles; proofreader sign-off. | #2 |
| 10 | Data viz | 5 | 5 | Ring, midnight block and day strip as designed. The matrix's light Ritam screenshot is caught mid draw-in (test timing, not app). | Holds. | (#6) |
| 11 | System surfaces | 4 | 4 | No new evidence possible (Lock Screen, Tinted, StandBy). | Founder iPhone pass. | device |
| 12 | Accessibility | 5 | **4** | AX5 pair green in both runs. `03` passed in `6b0fca42` and failed in `6b0fd37b` on the known intermittent audit flag on the `Zapisi` tab label. Two journeys red in both runs: `02` because the Xcode audit flagged the Nauka citation for contrast right after the tab fade (measured 7.08:1 on the settled capture, so most likely mid-fade), `06` because the test taps navigation button 0, which is now `Za smenu` instead of Back. Matrix capture `05-home-ax5-accessibility-light` is not actually at AX5. | All 8 recorded journeys green, so every audit claim has a passing run behind it. | #6 |

## Ranked polish backlog (one PR each, ranked by what a parent feels at 3 a.m., then cost)

Each PR ends with a fresh `ios-screenshots` run; its "after" capture goes into the matching slot on the canvas board.

| Rank | PR (one each) | Rows | Size | Gate | Done when |
|---:|---|---|---|---|---|
| 1 | **Night stays Night.** New installs default to automatic Night hours (21:00–06:29), and Home after a night welcome stays Night v3 until 07:00. Moon/sun toggle unchanged. A `UserPreferences` default only, no DDL. | 2, 1 | S | **Founder yes** (changes a recorded default, `ADR-027` WOW #1) | `05-night-belgrade-0317` shows Night v3 on Home after Skip; `ThemeResolver` tests cover the default. |
| 2 | **One word, one case.** "Završi san" / "End sleep" on the running sleep timer (not "Zaustavi"); Danas tile labels in one case. | 9 | S | Proofreader flag | No "Zaustavi" for sleep on Home; `lint-copy.py` guard; sr/en parity. |
| 3 | **Two timers at night.** Compact running-timer card so Danas stays above the pads with nursing and sleep both running (rule R2: one in-progress signal). | 1 | M | — | `04-home-active-sleep-and-feed-dark` shows Danas tiles above the pads. |
| 4 | **Save and Undo move as one.** Hero value and sub-line swap together (no 60 ms value lag on Undo), the "Poslednji zapisi" list never blanks, and new rows enter inside the list, never across the header. | 6 | M | — | Change strip of `02` around save/Undo has no mismatched or blank frame. |
| 5 | **Calm first-run Home.** Replace the dashed hero, dashed tiles and empty-list line with one empty state (hedgehog + one line + the existing hint), per `FD #7` mascot-on-empty rule. | 1, 8 | M | Proofreader flag (new keys) | `02-home-empty-light` and `03` show no dashes. |
| 6 | **All 8 journeys green (tests only).** Bedside flow taps Back by identifier; Nauka and empty-Zapisi audits wait for the tab fade; matrix captures Ritam after the draw-in and either sets AX5 for `05-home-ax5` or drops it. Clears the P2 flow-test debt. | 12, 10 | S | — | `journeys.tsv` all `0`. |
| 7 | **One header row.** Fold `Za smenu · ⋯ · ⚙` into the B1 header (name + age chip left; moon + one menu right). | 1, 5 | M | **Founder look** on the canvas first | Home matches the B1 header; VoiceOver order unchanged; handoff still one tap from the menu. |
| 8 | **Tab switch without double exposure.** Outgoing content fades faster than the incoming fades in (amend spec §4 "tab switch"). Confirm on the iPhone first: 180 ms may read fine at full frame rate. | 6 | S | Spec §4 amendment + device look | `02` strips show no frame with both screens at once. |
| 9 | **Zapisi day summary on its own row** (R10 debt). | 3 | S | — | No ragged right-aligned wrap in `10-zapisi-*`. |

**Not a PR (device / Mac):** rows 7, 8, 11 reach 5 only through the [founder iPhone checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) and an Instruments pass (`BLOCKED (no Mac — iPad/iPhone only)`).

If PRs 1–6 and 8–9 land and the founder iPhone pass is all "Yes", every row can reach 5; row 1 also needs PR 7.

## Checked and left as is

- A second launch splash in the first strip set was a strip-tool bug (fast seeking on sparse Simulator video), not the app. Fixed in this PR; strips now decode each video once.
- Language chip at AX5 looked like it hit the status bar in one strip frame; the settled capture shows it below the status bar (scroll position, not layout).
- Danas "1 hranjenje" lowercase was kept in R10 as a plural unit; v2 still asks for one case rule because the sleep tile reads "Spavanje" (PR 2).
