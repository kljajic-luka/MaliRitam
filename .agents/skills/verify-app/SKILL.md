---
name: verify-app
description: Prove a view change on the iOS Simulator. Opens Mali Ritam on a 375 pt Simulator of its own with synthetic data, drives it by accessibility label, and makes the screenshots (Day, Night, AX5) that the "UI proof" PR comment needs. Use before opening or reviewing any PR that changes views, design or copy, or when the app will not start.
---

# Verify the app

One script does the work: `scripts/ci/ui_proof.sh`. The `UI proof` job on the Mac runner runs the same script on every PR that changes a file listed under `ui_proof` in [`.github/risk-tiers.yml`](../../../.github/risk-tiers.yml), and writes one comment with a link to the screenshots. The required `Risk tier` check stays red until GitHub has a green `UI proof` job for the exact head. The comment is for people: editing it changes nothing.

**Before you start, give yourself a name.** `UI_PROOF_NAME` names your Simulator and your folder. It defaults to the worktree's folder name, so one agent per worktree needs nothing. A reviewer or subagent in a shared checkout sets its own: `export UI_PROOF_NAME=review-201`. Never use another session's Simulator or folder.

## 1. Launch

```bash
scripts/ci/ui_proof.sh launch                                              # Day Home, 14:20 in Belgrade
scripts/ci/ui_proof.sh launch home-populated-dark 2026-11-27T02:17:00Z     # Night Home, 03:17
```

It builds, makes and boots `UI proof <name>` (iPhone 13 mini, 375 pt), and opens the app with synthetic data and a frozen clock. Other scenarios are the `case` lines in `ios/LittleRhythmApp/State/UITestScenarioSeeder.swift`. Synthetic data only ([PII hygiene](../../rules/pii-session-hygiene.md)): the repository is public, and so are its screenshots.

## 2. Doctor

`scripts/ci/ui_proof.sh doctor` prints what usually breaks:

- **Out of memory:** a booted Simulator takes about 2 GB. When swap is nearly full, taps time out and tests never start. Turn off your own Simulators. `run` waits by itself while another proof runs on this Mac, and prints the load and swap after each part. Never shut down a Simulator you did not make.
- **`Metal Toolchain` not installed:** `xcodebuild -downloadComponent MetalToolchain`.
- **XcodeGen missing, or a file "not found" in the build:** the project is generated. `./scripts/gen-xcodeproj.sh` makes it again.
- **Wrong Xcode:** CI pins one version (`ADR-038`). Do not build the proof on another one.
- **App opens on the empty Home or shows old data:** the launch arguments did not arrive. Start it with `launch`, not from the Simulator's Home Screen.
- **Your Simulator is stuck:** `cleanup`, then `launch`. The first boot of a new Simulator is slow.

## 3. Drive

Tap by accessibility label or identifier, never by guessed coordinates. If a control has neither, that is a bug for VoiceOver users too: fix it in the view.

- **By hand:** use a Simulator tool that can read the accessibility tree (in Claude Code, `mcp__Claude_Code_iOS_Simulator__control` with `tap` and the label as `marker`, on the UDID that `launch` printed).
- **Repeatable:** a UI test in `ios/LittleRhythmUITests/`. Identifiers in use: `primary.tab.home|rhythm|science|history`, `home.action.feed|diaper|sleep`, `home.tray.*`, `ritam.day.*`, `nauka.article.*`, `zapisi.filter.*`. Freeze the clock with `-UITestClockISO`: a test on wall time changes at 21:00, when Home becomes the bare Night Home.

## 4. Evidence

```bash
scripts/ci/ui_proof.sh run                 # the tests your diff needs, then the screenshot page
scripts/ci/ui_proof.sh run --no-build      # again on the same build, for example to look for a flake
scripts/ci/ui_proof.sh run --all           # every surface, about 20 minutes
```

It runs the tests at the standard text size and again at the largest one (AX5), and always takes `UIProofCaptureUITests`: Home, Ritam, Nauka, Zapisi and the diaper choices, by day and at night. Open the `ui-proof.html` it names and **look at the pictures**: a green test does not see an ugly screen. A test that is skipped or never ran makes the proof `FAIL`. A failed test gets one second try, because other sessions slow this Mac down. The page and the comment name every test that needed it: read that line. The same test there twice in a week is a flaky test or a real bug that comes and goes, so fix it.

If your change is on a screen the stills do not reach, add a still with `XCTAttachment` to the test that covers it. If it changes motion or haptics, say so in the PR: a still cannot prove them.

On the PR, wait for the comment and open its link. After a failure, fix the cause and push. If the Mac was simply overloaded, run the failed job again: `gh run rerun <run id> --failed`. If no run exists for the head, for example after the PR's base branch changed, close and reopen the PR.

## 5. Cleanup

`scripts/ci/ui_proof.sh cleanup` deletes your Simulator and your folder, and nothing else. Do it before you finish.

## 6. Feature map

[`feature-map.json`](feature-map.json) is the one list of which tests cover which surface. `python3 scripts/ci/ui_proof.py plan <path>` shows what a file triggers. A touched surface runs its `smoke` and `tests`. A view or design file that no surface names is shared, so every surface runs its short `smoke` set.

- New view: add its file pattern to the surface it belongs to. New UI test: add it to `tests`, or to `ax5` when it needs the largest text size. Keep `smoke` short: one Mac serves every lane, and a shared file runs all of it.
- `skip` leaves out a test inside a listed class: one that proves no picture and only waits, or one that is red on `main` and listed in the debt file. Run it by name when you change what it checks.
- `scripts/ci/test-ui-proof.py` fails when the map names a test or file that does not exist.
- Tests that are red on `main` for a known reason stay out of the map until they are fixed. They are listed in [`docs/TECH_DEBT.md`](../../../docs/TECH_DEBT.md).

**What this cannot prove:** Home Screen widgets and Live Activities (no UI test opens them), haptics, spoken VoiceOver order, one-thumb reach and glare in a dark room. Label those `BLOCKED (needs Mac/device)` and use [verify-caregiver-journeys](../verify-caregiver-journeys/SKILL.md) on a real iPhone.
