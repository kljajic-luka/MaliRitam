---
name: verify-caregiver-journeys
description: Verify a Mali Ritam caregiver journey and capture reproducible evidence. Use for R10 first logging, widget quick-log and sleep discard, or overnight Ritam changes.
---

# Verify caregiver journeys

Use this recipe with [independent review](../independent-review/SKILL.md) and the [R10 session plan](../../../docs/plans/2026-11-29-build1-premium-redesign-sessions.md#r10-premium-audit--polish-gate).

1. From the repo root, check out the revision under review in an isolated worktree and record `git rev-parse HEAD`. Use synthetic fixtures and a dedicated test install with synthetic records. Follow [PII hygiene](../../rules/pii-session-hygiene.md).
2. Choose the affected journeys. Run `./scripts/check.sh --base <base>` for the normal local gate. To rerun a listed Core suite, use `swift test --package-path ios/LittleRhythmCore --filter <Suite>`.
3. Read the steps and `.xcresult` for that revision in [Codemagic](../../../codemagic.yaml). The PR gate runs the Build #1 accessibility tests on matching changes. Use the existing `ios-screenshots` workflow during the scheduled R10 QA pass for its visual and functional scenarios. Record a skipped or unavailable check as `BLOCKED` with the reason. Capture iPhone results separately using the [device runbook](../../../ios/QA_DEVICE_RUNBOOK.md).

## First log in Day and Night at large text

- **Expected** — A caregiver opens straight into the empty `Početna`, finds the feed action, saves a feed, and sees exactly one entry in `Zapisi`.
- **Linux / Codemagic** — Linux checks bilingual copy. On Simulator, `R9AccessibilityUITests/testAX5SerbianDay` and `testAX5EnglishNight` check the first screen and Home layout and hit targets at AX5. The `ios-screenshots` run of `LittleRhythmAppUITests/testQuietBedsideNotebookFlowsAndAccessibilityAudits` exercises feed save and undo at its standard setting. Record which steps ran.
- **Physical iPhone** — Start from the empty `Početna` on a fresh test install in each theme at AX5. Tap `Hranjenje` → `Zabeleži sada`, and check `Zapisi`. Time first launch to save against the R10 target of under 20 seconds. Check one-thumb reach, clipping, and live VoiceOver order.

## Widget quick-log and sleep discard

- **Expected** — Two quick feed taps in the widget repeat window create one feed. Discarding a running sleep clears the widget timer and leaves no completed sleep entry.
- **Linux / Codemagic** — `WidgetQuickLogTests` covers repeat suppression and clearing the running projection on discard. `WidgetProjectionStoreTests` checks the sanitized projection. Codemagic builds the app and extension and runs the Core suites.
- **Physical iPhone** — Enable the widget and add it to the Home Screen. With no recent feed, tap its feed pad twice within 60 seconds and check `Zapisi` for one new feed. Start sleep from the widget, confirm the timer and Live Activity appear, then discard in the app. Check that the widget clears and `Zapisi` has no new sleep entry.

## Overnight timing in Ritam

- **Expected** — `Noćas` shows sleep across midnight as one continuous block, with correct elapsed time and a live total while sleep is running.
- **Linux / Codemagic** — `RhythmConceptCTests` covers overnight wrapping and both Belgrade DST transitions. `RhythmConceptCGeometryTests` checks that the overnight block remains marked active under clock skew. The R9 AX5 Simulator scenarios cover Ritam layout and accessibility. They do not exercise overnight timing or thumb scrubbing.
- **Physical iPhone** — In Night mode, inspect `Ritam` → `Noćas` with a synthetic sleep spanning midnight, starting the timer before midnight for the live check. Compare the ring and elapsed time with the entry, scrub across midnight with one thumb, and check the readout, VoiceOver, and haptic feel.

## Evidence

For each surface used, record `journey | tested SHA (or iPhone build and source SHA) | command/test or device steps + artifact | PASS / FAIL / BLOCKED (reason) | observed result`. Include the iPhone model, iOS version, theme, language, and text size for device evidence. Extend the recipe with the same three bullets for another journey once there is a test or device check to point to.
