# Lessons

Short dated lessons for AI agents, one line each: the mistake → the rule that prevents it.
Add one when an agent was corrected or repeated a mistake; newest at the bottom.

<!-- Example (format is fixed: `- YYYY-MM-DD: <mistake> → <rule>`):
- 2026-12-06: Edited files while still on `main` → Run `git branch --show-current` and branch before the first edit.
-->
- 2026-12-11: A test set `isExcludedFromBackup = true` through Foundation and expected the app to clear it at once, so macOS's delayed second write re-marked the file and the flake was read as a storage bug → Plant a "legacy" backup mark with `LegacyBackupFlagFixture`, never with Foundation.
