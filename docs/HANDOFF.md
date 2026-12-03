# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness gate](pilot/READINESS.md) · [Night polish review](research/2026-12-03-premium-polish-night-review.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-03 · Claude Code session · Night Polish PR [#139](https://github.com/kljajic-luka/MaliRitam/pull/139) (`Founder Decision #25`, `ADR-037`) on `claude/optimistic-gauss-oyg3rn`: the one pre-TestFlight night PR the Product Owner chose after a brainstorm on an external premium-polish review.
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Still clock-time hero at night:** `HomeFeedHeroPresentation.nightClock` (core) + `HomeHeroCard` show "Poslednje hranjenje" + "02:14" in Night theme (VoiceOver "Poslednje hranjenje u 02:14" / "Last feed at 02:14"); empty/stale rules unchanged. Founder picked "hranjenje" over "obrok" for consistency.
2. **No bright surfaces at night:** new `Views/Components/NightSafeLink.swift` (day = open URL; night = dark in-app source card + "Otvori u Safariju") used by Nauka citations and Settings safe-sleep links; `ActivityShareSheet` sets `overrideUserInterfaceStyle` from the palette.
3. **One haptic per action:** daytime pad press-in tick removed (`BedsidePadButtonStyle`, `HapticEvent.padPressIn`, `playPrimaryPadPressIn`); `undoSoft` is now one soft transient (different shape from `logCommit`). New `check_night_polish_guards` in `scripts/lint-copy.py` (save haptic → `showUndoBanner` within 2 lines, no `await` between; no press tick; no raw `Link` in Nauka), proven red on a deliberate `await` insertion.
4. **Calmer hedgehog:** right-skewed blink gaps (day 4–9 s, night 6–11 s, 1 in 8 a 12–16 s pause, 1 in 8 double blink) + one witness per 60 s (`MascotDirector.allowsWitness`, ledger in `MascotView`).
5. **Docs:** `ADR-037`, `FD #25` (incl. the Xcode decision), Spec §5/§6.1/§7 amendments, research note, pilot kit (≥ 2 two-parent households, partner-sync + night-surprise questions), `CHANGELOG [Unreleased]`, `READINESS` proofreader strings, `PROJECT_STATE`, `TASK_BOARD`, `GLAVNI_KOMPAS`.

## Verification

- **PASS (Linux):** `./scripts/check.sh --base origin/main` (all 7 stages, including the `LittleRhythmCore` Swift 6 tests with the new `NightPolishTests`).
- **Codemagic `ios-pr-check`:** required on the PR (zero bypass, `FD #20`); it compiles the app-only changes (`NightSafeLink`, `HomeHeroCard`, `MascotView`, haptics) that Linux cannot build.
- **BLOCKED (needs TestFlight on iPhone):** night hero readability, dark source card and share sheet in real night conditions, save vs. undo haptic distinctness eyes-off, blink naturalness. Add these to the founder iPhone pass.

## Next Single Mission

- `Account C — FD #25 part 2: run the manual Codemagic ios-xcode-latest-probe, move ios-pr-check + testflight-upload.yml to the newer Xcode, then add the iOS 27 Live Activity landscape Dynamic Island (isDynamicIslandLimitedInWidth) and StandBy tint layouts, before tagging Build #1.`

## Do not touch

`legacy-web/**`, signing secrets, raw art (`art/build1-raw` / iCloud only), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
