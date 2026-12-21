# Raroque Method & Anti-AI Craft Guide (`ADR-025` / `ADR-024`)

Companion reference for [`.agents/skills/premium-ui/SKILL.md`](../SKILL.md) and [`docs/design/TACTILE_CRAFT_V4_ROADMAP.md`](../../../../docs/design/TACTILE_CRAFT_V4_ROADMAP.md).

## 1. Worked Raroque Iteration Loop for Mali Ritam

1. **Anchor Before Coding:** Re-read `ADR-025` (`ios/DECISIONS.md`), `docs/design/TACTILE_CRAFT_V4_ROADMAP.md`, and the relevant screen section of `ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md`. Identify the **single dominant focal element** on the screen and the exact interaction that must finish in `<= 2` taps with **`0 ms` modal hold**.
2. **One-Shot ~60% (Structure & Data):**
   - Wire immutable `Sendable` view state from `LittleRhythmCore` / `@MainActor` store.
   - Build the single-column `20 pt` inset layout: unbox passive Home telemetry onto the raw canvas (`24–32 pt` rhythm + `0.5 pt` hairlines), reserve elevated tonal surfaces for interactive instruments (`68–72 pt` 3-pad deck), keep concentric inner `<` outer radii, and wire `AX5` `ViewThatFits` / `dynamicTypeSize.isAccessibilitySize` reflow first.
   - Confirm `lint-copy.py` (contrast + bilingual copy) and Swift 6 strict concurrency pass before layering animations.
3. **Section-by-Section Last 40% (Delight Without Noise):**
   - **Pass A (Type & Hierarchy):** Enforce `3:1` `.largeTitle` SF Pro Rounded Bold hero contrast on `"Danas"`, `.fontDesign(.rounded)` on titles and numbers, `.monospacedDigit()` on all numeric readouts, and `<= 2` weights besides `1` hero number.
   - **Pass B (Color, Specular Lip & Glass Boundary):** Apply `tintFeed` / `tintDiaper` / `tintSleep` + `*Ink` only on allowed surfaces, subtle `0.5 pt` Night top specular rim on primary bedside pads only, and restrict Liquid Glass strictly to the tab bar + floating `UndoToastHost` capsule.
   - **Pass C (Motion, Toast & Haptics Sub-Steps):** Break each interaction into numbered sub-steps in the PR body (`MotionResolver` v4 Kowalski tokens, `0 ms` dismiss -> `+60 ms` `.numericText()` roll -> `+110 ms` floating Undo pill, `playsHapticsOnly = true` post-commit envelope + Nightstand clamp, `160 ms` Reduce Motion fallback) and isolate `1.0 s` `TimelineView` ticks in leaf `LiveElapsedText` views.
   - **Pass D (Empty & Waiting States):** Replace flat empty/loading placeholders with our animated gouache hedgehog 02 view (`design/mascot/README.md`) while keeping Home's active logging surface clean.
   - **Pass E ("Can I do this better?"):** Check every edge case — sparse single entry, empty day (`"—"`), rapid-fire double logging (toast coalescing), long Serbian diacritics (`č ć š ž đ`), `AX5` wrapping, Reduce Motion active-timer badge, Night Calm (`21:00–07:00`), and `+150 ms` `.high` VoiceOver speech.

## 2. Anti-AI Tell Audit (Pre-PR Self-Check)

Before requesting an independent review, verify **every** box:

- [ ] **No AI gradients, blobs, or card-glass:** Zero linear/radial background gradients, zero gradient text, zero Liquid Glass on scrolling content cards/rows.
- [ ] **No "card soup" on Home:** Passive `"Danas"` and `"Poslednji zapisi"` breathe on the raw canvas with `0.5 pt` hairlines; interactive pads carry distinct `68–72 pt` tactile elevation.
- [ ] **Zero modal save stall or layout-jumping banner:** Modal saves `dismiss()` at `0 ms`; Undo floats in `.overlay(alignment: .bottom).zIndex(999)` with swipe/rubber-band & rapid-fire coalescing.
- [ ] **Concentric radii & purposeful spacing:** Outer `20 pt`, inner `12–16 pt`, chips & Undo pill `.capsule`; `NotebookSpacing` (`4 / 8 / 12 / 16 / 20 / 24 / 32`) groups tightly and separates cleanly.
- [ ] **Leaf-isolated timers & Kowalski springs:** `1.0 s` `TimelineView` lives strictly inside leaf `LiveElapsedText` views; `0.0` bounce on routine `select`/`number`; `appear` stagger runs at most once per launch and turns off during Night Calm.
- [ ] **Audio-safe Nightstand haptics:** `playsHapticsOnly = true`, 6 sculpted envelopes, Night Calm `sharpness <= 0.20–0.28` + suppressed night press-in.
- [ ] **Icon, copy & App-Review discipline:** SF Symbols only (`.replace.downUp.byLayer` on swaps), calm factual `sr-Latn`/`en` copy, zero streaks/guilt, zero sentiment-gated review prompts.
