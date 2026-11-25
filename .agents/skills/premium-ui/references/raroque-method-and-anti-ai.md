# Raroque Method & Anti-AI Craft Guide (`ADR-024`)

Companion reference for [`.agents/skills/premium-ui/SKILL.md`](../SKILL.md).

## 1. Worked Raroque Iteration Loop for Mali Ritam

1. **Anchor Before Coding:** Re-read the relevant screen section of `ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md` and `ADR-024`. Identify the **single dominant focal element** on the screen and the exact interaction that must finish in `<= 2` taps.
2. **One-Shot ~60% (Structure & Data):**
   - Wire immutable `Sendable` view state from `LittleRhythmCore` / `@MainActor` store.
   - Build the single-column `20 pt` inset layout, shared `20 pt` ledger container with `1 pt` hairlines, `12 pt` controls, `>= 52 pt` primary rows, and `AX5` `ViewThatFits` / `dynamicTypeSize.isAccessibilitySize` reflow first.
   - Confirm `lint-copy.py` (contrast + bilingual copy) and Swift 6 strict concurrency pass before layering animations.
3. **Section-by-Section Last 40% (Delight Without Noise):**
   - **Pass A (Type & Hierarchy):** Apply `.fontDesign(.rounded)` to titles and numbers, `.monospacedDigit()` to all numeric readouts, and audit weight count (`<= 2` weights besides `1` hero number).
   - **Pass B (Color & Tints):** Apply `tintFeed` / `tintDiaper` / `tintSleep` + `*Ink` ONLY on icon chips, quick-capture tiles, `Zapisi` icons, or `Ritam` summaries; verify Night v3 readability (`#101413` / `#161B1A`).
   - **Pass C (Motion Sub-Steps):** Never write a monolithic animation modifier in one shot. Break each animated interaction into numbered sub-steps in the PR body (trigger, state mutation, curve from `ADR-024`, post-commit haptic, Night Calm damping, Reduce Motion fallback) and code each step explicitly with `.animation(_:value:)`.
   - **Pass D (Empty & Waiting States):** Replace flat empty/loading placeholders with our animated gouache hedgehog 02 view (`design/mascot/README.md`) while keeping Home's active logging surface clean.
   - **Pass E ("Can I do this better?"):** Check every edge case — sparse single entry, empty day (`"—"`), long Serbian diacritics (`č ć š ž đ`), `AX5` wrapping, Reduce Motion enabled, Night Calm (`21:00–07:00`), and VoiceOver reading order.

## 2. Anti-AI Tell Audit (Pre-PR Self-Check)

Before requesting Account C review, verify **every** box:

- [ ] **No AI gradients or blobs:** Zero linear/radial background gradients, zero gradient text, zero floating blur orbs.
- [ ] **No card-wall disease:** Ledger rows live inside one shared `20 pt` surface separated by `1 pt` hairlines; at most `1` shadowed/elevated element exists on screen.
- [ ] **Nested radii discipline:** Outer container `20 pt`, inner controls `12 pt`, chips `.capsule` (inner `<` outer everywhere).
- [ ] **Non-uniform purposeful spacing:** Uses `NotebookSpacing` (`4 / 8 / 12 / 16 / 20 / 24 / 32`) to group related items tighter (`4–8 pt`) and separate sections wider (`16–24 pt`).
- [ ] **Zero gratuitous entrances:** `appear` stagger (`0.04 s`, max `5` items) runs **at most once per app launch**, never replays on every tab switch, and turns off during Night Calm (`21:00–07:00`).
- [ ] **Zero decorative motion loops:** At most `1` continuously animated element on screen (`idle` mascot OR `timerActive`, never both competing), period `>= 2.0 s`, zero luminance flashing (`> 3x/s`).
- [ ] **Icon & copy discipline:** SF Symbols only (no emojis as UI icons), uniform weight per context, calm factual Serbian/English copy with zero greetings/streaks/targets/guilt.
