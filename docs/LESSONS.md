# Lessons

Short dated lessons for AI agents, one line each: the mistake → the rule that prevents it.
Add one when an agent was corrected or repeated a mistake; newest at the bottom.

<!-- Example (format is fixed: `- YYYY-MM-DD: <mistake> → <rule>`):
- 2026-12-06: Edited files while still on `main` → Run `git branch --show-current` and branch before the first edit.
-->
- 2026-12-11: A test set `isExcludedFromBackup = true` through Foundation and expected the app to clear it at once, so macOS's delayed second write re-marked the file and the flake was read as a storage bug → Plant a "legacy" backup mark with `LegacyBackupFlagFixture`, never with Foundation.
- 2026-12-20: Estimated a new SwiftUI slice at 330 app lines and landed at about 570, because doc comments and blank lines were left out → Estimate new SwiftUI files with about 30% doc comments and blanks before promising a line gate.
- 2026-12-20: A UI test with `-UITestClockISO` started and ended a sleep, and the store refused it because the frozen clock made the end equal the start (live timers also count real time from the frozen start) → Run tests that start and stop timers on the real clock; pin the clock only for layout captures without live timers.
- 2026-12-21: A new UI test passed three times, yet it took a screenshot and waited on labels while the 4.5 s pill counted down, so its `Poništi` tap landed right at expiry and failed under load → Tap a timed control first, take stills on a later one, and run new UI tests with `-test-iterations` before trusting a pass.
- 2026-12-21: The nursing start pill kept a copy of the timer from the moment it started, so after the parent corrected the side it still named the old one; the independent review found it, my tests only opened and cancelled the sheet → When UI text names live data, test the path that changes that data, not only the path that looks at it.
- 2026-12-21: The one-minute rule for the start pill ran in the sheet's `onDismiss`, which fires after the closing animation, so the old pill still took taps for half a second → Tie a safety limit to the moment the thing appears, not to a screen event that comes later.
- 2026-12-21: Two launch clips ran at the real evening hour because zsh passed the unquoted `$ARGS` as one word and the app ignored the pinned clock, and three "English" stills showed the state a previous test had left → Read the clock, language and record state off the first frame before using a capture as evidence.
- 2026-12-21: `bootstrap()` marked an unopened store as ready, so after a retry the new first-Home step saved default settings over the real ones; my tests covered a locked and a failed read but not a failed open, and the independent review found it → Before saving a whole settings object, prove it was loaded, and test every way the first load can fail.
