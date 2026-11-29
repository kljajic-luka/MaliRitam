# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Product vision](design/2026-11-29-product-vision-and-gap-analysis.md) · [Delight & direction](design/2026-11-29-delight-and-visual-direction.md) · [Feel-spec gap audit](design/2026-11-29-feel-spec-gap-audit.md)

- **Handoff:** 2026-11-29 · Account B (docs-only feel-spec gap audit) · branch `docs/feel-spec-gap-audit`
- **Hardware:** iPad + iPhone only (no MacBook — never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **PR #84 & PR #85 (merged):** product vision & gap analysis (`Founder Decision #16`, `ADR-029`) and delight layer & Cute Pastel direction (`Founder Decision #17`, `ADR-030`).
2. **This PR (docs-only):**
   - [`design/2026-11-29-feel-spec-gap-audit.md`](design/2026-11-29-feel-spec-gap-audit.md): audited the 29 Nov Mockup B feel spec (https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#page-pastelb) against `NurseryHaptics.swift`, `UndoBannerView.swift` + `UndoToastState.swift`, `MotionResolver.swift` (`21:00–07:00`), and `NurseryTheme.swift` (`#101413`), dropping already-shipped foundations and the Ritam bar-chart section (`Founder Decision #15` governs), splitting the **Build #1 Pastel skin** (§3.1) from post-pilot/Wave 2+ gaps (§3.2–§3.9), and marking open/proposed items (§4).
   - `Founder Decision #19` (`#18` stays reserved; 13 calls) and [`ADR-031`](../ios/DECISIONS.md): softened pastel all in (`#216052` retired; 5-mom check = sanity check), Night v3 `#101413` + `#E4E6E1` + dusty accents, **Pastel skin allowed in Build #1** (amending `FD #13` & `ADR-030`), Home numbers only + ranges/sources in `"Zašto?"` (post-Build-#1 after pediatrician sign-off), inline sources preserved on developmental cards, guardrailed longest-sleep celebration (`<= 1 / 14 d`, `>= +30 min`, daylight, off switch), static night ring, neutral pattern card, hedgehog allowed on widgets/StandBy/Live Activities, `Pitaj` = `v1.2` separate subscription.

## Verification

- **PASS (Linux devbox):** `python3 scripts/check-docs-drift.py`, `python3 scripts/lint-copy.py`, `./scripts/check.sh`.
- **BLOCKED (no Mac — iPad/iPhone only):** macOS Xcode build / simulator & device checks (N/A for docs-only PR; zero Swift, schema, or copy-key changes).

## Next Single Mission

1. **Pastel skin for Build #1 (`Account A`, `Founder Decision #19` · `ADR-031`):** softened Day pastel tokens (`#216052` retired in UI), dusty lavender/sand/sage accents on Night v3 `#101413` (`#E4E6E1` ink kept), night `"Hranjenje"`/`"Završi san"` `>= 4.5:1` contrast fix, and calm copy (zero exclamation marks, one age format) — see [`design/2026-11-29-feel-spec-gap-audit.md`](design/2026-11-29-feel-spec-gap-audit.md) §3.1. Keep `"Zašto?"` ranges, `Uspomene`/photos, sleep record, weekly card, Concept C `Ritam`, and `Pitaj` out of Build #1.
2. **Pre-Pilot Queue (`Founder Decision #13`, items `#2`–`#5`):** unchanged after Pastel skin, see [`TASK_BOARD.md`](TASK_BOARD.md).
3. **Note:** Founder Decision row **`#18`** remains reserved.
