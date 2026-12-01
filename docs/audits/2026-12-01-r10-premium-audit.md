# R10 Premium Audit (Build #1, spec §9)

> **Session:** R10 of [`../plans/2026-11-29-build1-premium-redesign-sessions.md`](../plans/2026-11-29-build1-premium-redesign-sessions.md) · **Spec:** [`../design/2026-11-29-build1-premium-redesign-spec.md`](../design/2026-11-29-build1-premium-redesign-spec.md) §9 · **Founder device pass:** [`../plans/2026-12-01-r10-founder-iphone-checklist.md`](../plans/2026-12-01-r10-founder-iphone-checklist.md)
> **Audited:** `main` at `df726a5` (all of R0–R9, R8b, S4–S7) plus the R10 fix PR. **Evidence:** Codemagic `ios-screenshots` build `__BUILD__` (Simulator, synthetic seed data only), Linux `./scripts/check.sh`, Core `swift test`, and source review.
> **Screenshots side by side with the B1 designs:** [canvas, page "R10 audit"](https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#page-r10).

## Verdict

__VERDICT__

## Rubric (1–5; gate: mean ≥ 4.6, no row < 4)

Scores are for what a Simulator, Linux and the source can prove. Feel-based rows (haptics, mascot life, Lock Screen, Tinted/StandBy) also need the founder iPhone pass; a **No** there reopens the row.

__TABLE__

## Fixed in R10 (one PR)

- **Night captions ≥ 13 pt (row 3, spec §2).** Every 11–12 pt caption in app UI (36 places) still used `.caption` / `.caption2`, including the Undo pill count, the Home first-log hint, Zapisi day headers and badges, the feed "next side" badge and Settings captions. They now go through one `.calmCaption(...)` modifier (`ios/LittleRhythmApp/Design/Typography.swift`): unchanged by day, `.footnote` (13 pt) at night. `scripts/lint-copy.py` rejects any new `.font(.caption…)` / `.number(.caption…)` in app UI (red-to-green proven locally). The Ritam export image is exempt (never a Night screen).
- **Screenshot coverage (R10 plan).** `ios-screenshots` now also runs `R9AccessibilityUITests` (AX5 · Serbian Day and AX5 · English Night: Welcome, Home, Nauka reader, Ritam, each with an Xcode accessibility audit), with a 45-minute budget.

__FINDINGS__

## Post-pilot tech debt (bigger than R10's budget)

__DEBT__

## Still `BLOCKED (needs device)`

Everything in the [founder iPhone checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md): haptic feel on a nightstand, hedgehog life and tap, 9-hour sleep Live Activity and the 7 h 45 min calm card, Lock Screen `Završi san`, widgets in Tinted and StandBy red mode, live VoiceOver order, Voice Control on the 3 pads, Smart Invert, first log under 20 s, S6 diagnostics share. Instruments RAM ≤ 12 MB for the rig stays a Mac-only check (`BLOCKED (no Mac — iPad/iPhone only)`).
