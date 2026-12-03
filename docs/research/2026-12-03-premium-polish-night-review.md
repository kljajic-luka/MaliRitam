# Premium-Polish Review for Build #1: Night "No-Flash, Low-Buzz" (Reference Only)

> **Status:** External research, **reference only**. ADR numbers win; on conflict, ask, never implement the external number (`AGENTS.md`).
> **Source:** A premium-polish research brief the Product Owner pasted into a Claude Code session on `2026-12-03`. This file is a condensed record of it. The brief's author could not read the repository or canvas artifacts, so its "our numbers" came from a product summary. This record checks each item against the repository.
> **Outcome:** `Founder Decision #25` + [`ADR-037`](../../ios/DECISIONS.md) (Night Polish PR).

## Thesis

At 3 a.m., premium mostly means what the app leaves out: no bright flash, no surprise buzz, no layout jump, no need to look. Polish can't rescue a slow or error-prone flow (Tuch et al. 2012: poor usability lowers perceived beauty), so the order is speed and forgiveness first, then calm visuals, then delight.

## Evidence the brief relied on (abridged)

- **Light at night:** brightness matters more than tint (Schöllhorn, Cajochen et al., *Communications Biology* 2023); children show stronger melatonin suppression than adults (Higuchi et al., *JCEM* 2014). These studies are in school-age children, not infants, so they support a dim default as UX courtesy, not as health advice. Individual sensitivity varies more than 50-fold (Phillips et al., *PNAS* 2019).
- **Dark UI in dim rooms:** better comfort, no change in reading performance (dark mode study reported via Gadget Hacks).
- **Haptics (Apple HIG, WWDC19/21):** be consistent, never surprise, avoid overuse, make haptics optional. The three principles are causality, harmony and utility: a haptic must land with its cause.
- **Springs (WWDC23):** bounce 0 is the default; about 15% "doesn't feel very bouncy".
- **Blink:** adult interblink interval mean 7.4 s, SD 5.2, range 1.9–17.6 s (PubMed 30893187, 240 fps smartphone camera, 10 adults).
- **Market:** leading trackers put predictions behind paywalls, charge for the second caregiver, or show ads. Partner sync is the most-praised feature in reviews. Offline-first competitors are getting more numerous, so craft has to set Mali Ritam apart.

## Checked against the repo (`2026-12-03`)

| Brief item | Repo state before this PR | Result |
|---|---|---|
| Night haptic diet | Night Calm envelopes already clamp sharpness `<= 0.28` with lower intensity; scrub `selectTick` fires only on event crossings | Already built |
| Undo 8 s at night | `UndoToastState.rapidUndoWindowSeconds = 8.0` | Already built |
| Haptics switch | `UserPreferences.hapticsEnabled` exists and gates every haptic | Already built |
| Scrub readout above thumb | Floating readout 50 pt above thumb | Already built |
| No white system surfaces at night | `RootView` already forces `.dark` in Night theme; UIKit share sheet and Safari jumps were gaps | **Done:** `ADR-037` §2 |
| Night hero clock time | Hero always showed a ticking interval | **Done:** `ADR-037` §1 |
| One causal save moment | Save haptic and Undo pill already land in the same step on every save path; by day the pad press tick doubled up with the save | **Done:** press tick retired + lint guard (`ADR-037` §3) |
| Distinct undo feel | `undoSoft` had the same two-tap shape as `logCommit` | **Done:** single soft tap (`ADR-037` §3) |
| Hedgehog more random, more still | Uniform 3.8–7.2 s, 15% doubles, no witness cap | **Done:** `ADR-037` §4 |
| iOS 27 Live Activity (`isDynamicIslandLimitedInWidth`, StandBy tint) | Built on Xcode 27.2 (`ADR-038`): 28 pt limited-width glyphs, StandBy edge-to-edge Night ink with large numbers | **Done in code** (`FD #25` part 2); device look `BLOCKED (needs TestFlight on iPhone)` |
| Liquid Glass slider (ultraclear ↔ tinted) check | Needs iOS 27 device/Simulator | `BLOCKED (needs TestFlight on iPhone)` |
| Differentiate Without Color on the Ritam ring | Not reviewed in this PR | Deferred to B1.x |
| Icon Composer 2 rebuild, extra-large widget | New surfaces | Post-pilot |

## Rejected or unchanged by design

- **Running-timer haptic "heartbeat":** rejected (breaks causality and "never a surprise").
- **Predictions / forecasts:** stay out (non-clinical constraint).
- **Changing screen brightness from the app:** rejected (the system and the user own brightness); emitted light is cut through the Night palette.

## Pilot verification ideas adopted

- At least 2 two-parent households; a partner-sync weight question; a "night surprises" question ([`pilot/PILOT_KIT.md`](../pilot/PILOT_KIT.md)).
- Signals the polish is working, with no analytics needed: parents log eyes-off, nobody mentions brightness, "mirno" comes up unprompted, and nobody calls the hedgehog "needy".
