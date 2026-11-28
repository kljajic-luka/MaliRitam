# Feed saved confirmation

- **Status** Approved by the Product Owner after the Day and Night mockup review, 2026-11-28.
- **Implementation** One pre-pilot Account A polish PR under Founder Decisions #13–14.
- **Design references** [Calm UX audit](2026-11-28-calm-ux-audit-and-decisions.md) and [ADR-024 / ADR-025](../../ios/DECISIONS.md).

## Caregiver outcome

After logging a feed one-handed at 3 a.m., a caregiver can glance at the familiar Undo capsule and immediately tell what saved. The confirmation is equally useful for a feed entered with an earlier time, when Home may still correctly show a different feed as the latest.

## Chosen approach

The Product Owner chose to make the existing Undo capsule specific. It is already in thumb reach, owns the recovery action, and appears for both current and earlier entries. We also considered briefly emphasizing Home’s “Last feed” line. That approach would put the cue in two different places depending on which feed is actually latest.

## Interaction contract

- After a feed is successfully stored via quick log, an earlier-time entry, or saving a nursing timer, the existing capsule shows **Hranjenje je sačuvano · Poništi** in Serbian Latin and **Feed saved · Undo** in English. Source both confirmation strings from one localization key. The action keeps its existing localization and one-tap behavior.
- Use the saved event’s type and the Undo state to choose the caption. A failed or cancelled save produces no feed confirmation. Diaper, sleep, and daily-care successes continue to use their existing captions. Deletion and restoration follow their existing feedback paths.
- On a successful save, update Home from the recorded event timestamps. Return from a quick-log sheet through the existing commit-and-dismiss flow. Show the capsule in its current position with its existing Day and Night styling, motion, and duration. The existing save haptic and VoiceOver announcement run after successful storage. Use the same localized feed caption for that single announcement.
- Rapid actions continue to reuse the same capsule and Undo applies to the current action. For a feed caption, omit the visual count so the singular message never appears to claim several feeds were saved or can be undone together.
- Respect the existing Night Calm and Reduce Motion behavior, readable contrast, minimum 56 × 44 pt Undo target, and accessibility-size stacking through AX5. The full caption and Undo must be readable and reachable on a narrow iPhone in both languages.

## Implementation scope

Limit production edits to the existing capsule view, its localized title selector and string catalog, and the two in-app feed save announcement calls in AppStore. Reuse the existing event type and Undo state. The quick-log sheet, bottle details, notes, timer controls, and Home continue to use their current entry points. Follow the established private SQLite, zero-SDK, no-outbound-network, and private-care isolation contracts. Check PR #72 when starting the implementation so any shared code and UI tests are based on its latest merged state.

## Verification

| Scenario | Expected result | Evidence |
|---|---|---|
| Quick feed, including first entry | After success, Home shows the localized feed confirmation. One tap on Undo removes only that entry. | Extend the existing feed-to-Undo UI test. |
| Feed logged earlier than the current latest feed | The capsule confirms the save. Home retains the true latest feeding time. | Simulator with synthetic chronological entries. |
| Nursing timer saved | The same caption appears after the timer produces a feed entry. | Exercise the existing timer-save UI test path. |
| Cancelled or failed save | The feed caption and success announcement are absent. | Existing failure path inspection and a cancellable simulator fixture. |
| Rapid feed and diaper saves | The most recent action controls the capsule caption and Undo target. A feed caption shows the singular message. | Synthetic feed→diaper and diaper→feed sequences. |
| Diaper, sleep, care, or delete | The current action-specific text and action semantics are retained. | Existing regression paths and title selector review. |
| Day and Night, Serbian and English, AX5, Reduce Motion | Readable full text, usable Undo target, and existing motion behavior. VoiceOver announces feed success once. | Codemagic simulator screenshots and physical iPhone spot check after TestFlight. |

Run the unified repo gate and documentation checks for the implementation branch. Local Xcode and simulator execution are **BLOCKED (no Mac — iPad/iPhone only)**. If cloud simulator evidence is unavailable, mark it pending. Physical one-thumb and dark-room checks are **BLOCKED (needs TestFlight on iPhone)** until the build is available.
