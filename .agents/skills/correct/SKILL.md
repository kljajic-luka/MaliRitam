---
name: correct
description: Turn a mistake into a check, so it cannot happen a third time. Use when an agent was corrected, when a mistake from docs/LESSONS.md came back, or when a reviewer finds the same kind of problem twice.
---

# Correct

A rule that agents must remember fails again. Move the mistake to the highest layer that can stop it.

1. **Name it.** One sentence: what happened, what it broke, where. Then `grep -n` for its key words in `docs/LESSONS.md` and `.agents/rules/`.
   - **First time:** add a lesson and go to step 2. The check can wait, the lesson cannot.
   - **It is there already:** prose did not work. This time a check is the deliverable.
2. **Take the first layer that works:**
   | Layer | When | Where |
   |---|---|---|
   | Type | The wrong state can be made impossible to write | `LittleRhythmCore`, e.g. an enum instead of two flags |
   | Lint or CI | A pattern in the text shows it | `ios/.swiftlint.yml` for Swift syntax, `scripts/lint-copy.py` for rules over the whole tree, `scripts/check-docs-drift.py` for docs and rules |
   | Test | Only running the code shows it | The suite of that module, or a UI test plus its entry in the `verify-app` feature map |
   | Docs | None of the above can see it | The lesson line alone, `[check: none, <why>]` |
3. **Prove it red, then green.** Put the old mistake back and watch the check fail. Search the whole tree with the new check: a repeated mistake often has a second live copy. Fix those too, or list them.
4. **Write the lesson** in `docs/LESSONS.md`, in the format at the top of that file. `scripts/check-docs-drift.py` fails when the named check is gone.
5. **Delete the prose** the check replaces in `AGENTS.md` and `.agents/rules/`. Leave a pointer to the check, not a copy of the rule.

**Stop when** the check needs exceptions for more than one or two honest cases, or takes over a minute in `check.sh`. Then take the next layer down and say so.

A PR that repairs a merge of the last 48 hours says `Repairs #N` on its own line in the body: `scripts/ci/flow_metrics.py` counts it.
