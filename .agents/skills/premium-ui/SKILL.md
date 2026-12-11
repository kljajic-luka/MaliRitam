---
name: premium-ui
description: Calm Premium (v3, ADR-024) SwiftUI craft, Raroque iteration method, Anti-AI checklist, motion/haptic PR spec template, 1-5 review rubric, and BLOCKED visual verification protocol for Mali Ritam / Little Rhythm.
---
# Calm Premium UI Skill (`/premium-ui`)

Use this skill on every SwiftUI design, animation, haptic, typography, color, icon, onboarding, empty-state, or mascot PR (Sessions 3–14 and all future UI polish).

## 1. When to Use

- Building or refactoring any SwiftUI screen, sheet, chart, tab transition, empty/loading state, or mascot component under `ios/LittleRhythmApp/`.
- Reviewing an Account A UI PR as Account C (pair with `/independent-review` and `/swiftui-pro`).
- Writing a UI Kickoff Spec or Motion Spec table for a PR body.

## 2. Source of Truth

1. **Normative numbers & rules:** [`ios/DECISIONS.md`](../../../ios/DECISIONS.md) (`ADR-025 — Tactile, Haptic & Canvas Craft v4` + `ADR-024 — Calm Premium Design Direction`) and [`docs/design/TACTILE_CRAFT_V4_ROADMAP.md`](../../../docs/design/TACTILE_CRAFT_V4_ROADMAP.md).
2. **Screen-by-screen design contract:** [`ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md`](../../../ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md) (v3/v4).
3. **Mascot brief, states & SwiftUI animation rules:** [`design/mascot/README.md`](../../../design/mascot/README.md).
4. **Always-on SwiftUI & iOS guardrails:** [`.agents/rules/little-rhythm-ios-guardrails.md`](../../rules/little-rhythm-ios-guardrails.md) and [`.agents/skills/swiftui-pro/references/mali-ritam-overrides.md`](../swiftui-pro/references/mali-ritam-overrides.md).

Whenever prose conflicts with a number in `ADR-025` or `ADR-024`, **`ADR-025` wins** (falling back to `ADR-024` where unchanged).

## 3. The Raroque Method (Disciplined Indie Craft)

Inspired by indie developer Chris Raroque (*Luna*, *Amy*, *Ellie*), adapted for a 3 a.m. bedside baby app:

1. **Reference screenshot -> One-shot ~60% -> Section-by-section last 40%:** Anchor layout, hierarchy, and proportion against a concrete reference before coding; build the structural ~60% cleanly first, then refine the last 40% one section at a time (spacing, type pairing, icon weight, corner nesting, empty states, dark-mode warmth).
2. **Never one-shot an animation:** Write numbered sub-steps (trigger -> state transition -> spring/keyframe curve -> haptic hook -> Night Calm damping -> Reduce Motion fallback -> VoiceOver behavior) and implement and verify each sub-step individually.
3. **Iterate many times & ask *"Can I do this better?"*:** Treat the first compiling view as a rough draft. Inspect every alignment, tap target (`>= 52 pt` / `>= 44 pt`), AX5 reflow, and empty/sparse state (`"—"`).
4. **Layer polish over versions:** Ship clean foundation tokens first, then layer screen craft and real-iPhone/Codemagic tuning (`CRAFT-001` .. `CRAFT-005`) rather than stuffing unrelated visual experiments into one oversized PR.

See [`references/raroque-method-and-anti-ai.md`](references/raroque-method-and-anti-ai.md) for worked SwiftUI checklists.

## 4. Anti-AI Checklist (NO vs. YES)

### NO (Reject on Sight)
- Purple, indigo, or pastel gradient backgrounds; gradient text.
- Custom glassmorphism blobs or Liquid Glass on scrolling content cards/lists (keep Liquid Glass strictly restricted to the native iOS 26 tab bar and `#available(iOS 26, *)` `.glassEffect(.regular, in: .capsule)` on the floating thumb-zone Undo pill).
- Vertical "card soup" (5–7 full-width `1 pt`-bordered containers stacked down `Početna`) or shadowed card wrappers around every list row.
- Layout-shifting top banners or `400 ms+` post-commit modal save holds that delay dismissal.
- `TimelineView` `1.0 s` ticks wrapping an entire `ScrollView` instead of an isolated leaf `LiveElapsedText` view.
- Live digits sharing a row with variable-width content, or 1 Hz timers using `.numericText()` / per-tick animation (`R1`), or duplicate "in progress" signals across Home surfaces while a timer runs (`R2`).
- Raw `CHHapticEngine()` without `playsHapticsOnly = true` or un-clamped high-sharpness night haptics (`> 0.28` sharpness during `21:00–07:00`).
- One uniform corner radius everywhere (ignoring inner `<` outer concentric nesting) or identical spacing flattening hierarchy.
- Generic fade-and-slide entrance animations slapped onto every view or replayed on every tab switch.
- Mixed SF Symbol weights in the same row/context, or emoji used as UI icons.
- Generic AI filler copy (*"Track your journey!"*, greetings/hero banners on Home, streaks, targets, grading badges, sentiment-gated review prompts).
- One-prompt generic AI art, stock baby clip art, or Lottie/Rive/GIF third-party decoders.

### YES (Calm Premium + Tactile Canvas Craft v4)
- **Canvas-first hierarchy & `3:1` hero contrast:** Passive telemetry (`"Danas"` `.largeTitle` SF Pro Rounded Bold elapsed readout below a quiet label, `"Poslednji zapisi"`, 24h clock) breathes directly on the raw `#FFF7EE` / `#101413` canvas separated by `24–32 pt` whitespace and `0.5 pt` (`1 / displayScale`) hairlines; elevated tonal surfaces belong to interactive instruments (**prominent `Hranjenje` pad + 2-up `Pelena` | `Spavanje` `68–72 pt` deck** with `0.5 pt` Night top specular rim).
- **`0 ms` commit-first save choreography + floating thumb-zone Undo capsule:** Modal saves commit to SQLite and `dismiss()` at `0 ms`, handing off to Home `.numericText()` roll (`+60 ms`) and root `.overlay(alignment: .bottom).zIndex(999)` `UndoToastHost` (`+110 ms`, rubber-band + flick dismiss, rapid-fire coalescing).
- **Audio-safe sculpted `CoreHaptics`:** `playsHapticsOnly = true`, 6 distinct envelopes (`<= 140 ms`), and dual-axis Night Calm (`21:00–07:00`) clamping (`sharpness <= 0.20–0.28`, `intensity * 0.60`, zero night press-in).
- **Kowalski frequency-gated motion:** `80 ms` `0.97` `press`, zero-bounce `.snappy` `0.22 s` `select` & `0.28 s` `number`, `.symbolEffect(.replace.downUp.byLayer)`, and `160 ms` `Reduce Motion` crossfades + static semantic active-timer badge.
- **Disciplined SF Symbols** (`.regular` lists, `.semibold` primary actions, `.hierarchical` category icons, outline -> `.fill` tabs) and curated **gouache hedgehog 02** mascot on empty/waiting/onboarding states.
- **R1 — Live-digit width safety:**
  - Live timer digits always get their own line, or a guaranteed full width (`.lineLimit(1)`, `.fixedSize()`, `.layoutPriority(1)`). They never share a row with variable-width text or controls.
  - 1 Hz timers never use `.numericText()` or a per-tick animation; use `.contentTransition(.identity)`.
  - `.numericText()` stays only for counters that change because something was saved.
- **R2 — One "in progress" signal:**
  - While a timer runs, the live row is the only place that says so.
  - Other surfaces hide their duplicate. For example, the Danas sleep line hides, and the "Poslednji podoj · pre X" hero hides while nursing runs.

## 5. Motion Spec Table Template (Required in Every UI PR Body)

Include this exact table in every PR that adds or changes animation or haptics (full template in [`references/motion-spec-and-review-rubric.md`](references/motion-spec-and-review-rubric.md)):

```markdown
### Motion & Haptics Spec (`ADR-025` / `ADR-024`)
| Surface / Trigger | Token | Curve / Keyframes | Sub-steps (numbered) | Haptic (`Taktilni odziv`-gated) | Night Calm (`21:00–07:00`) | Reduce Motion Fallback | Blocks 2-Tap? |
|---|---|---|---|---|---|---|---|
| e.g. Modal Feed save -> Home + Toast | `press` -> `number` -> `appear` | `0ms` dismiss -> `+60ms` `.snappy(0.28)` roll -> `+110ms` `spring(0.35, bounce: 0.16)` pill | 1. Commit SQLite (`0ms`) 2. Fire haptic & `dismiss()` 3. Roll Home counter 4. Float Undo pill | `playFeedSaved` (`playsHapticsOnly`) | `S <= 0.22`, `I * 0.62`, `bounce × 0.5` | `160ms` `.opacity` crossfade, instant digits | No (`0ms` hold) |
```

## 6. Review Rubric (Score `1–5` Per Dimension)

Account C reviewers score every UI PR across all **8** dimensions (`>= 4/5` required to approve; any `<= 2/5` or broken invariant blocks merge — detailed anchors in [`references/motion-spec-and-review-rubric.md`](references/motion-spec-and-review-rubric.md)):

1. **Motion** (exact `ADR-024` tokens, numbered sub-steps, `bounce <= 0.35`, Night Calm, explicit `.animation(_:value:)`, zero 2-tap delay)
2. **Haptics** (`NurseryHaptics` / `.sensoryFeedback` routed through the single `"Taktilni odziv"` toggle wrapper; post-commit only; zero scroll/tick/idle haptics)
3. **Typography** (SF Pro Rounded titles + numbers, SF Pro body, `.monospacedDigit()`, Dynamic Type only, `<= 2` weights + `1` hero, zero ALL CAPS, `č ć š ž đ`)
4. **Color** (semantic Day + Night v3 tokens, tints only on allowed surfaces, WCAG `>= 4.5:1` / `>= 3.0:1` verified by `scripts/lint-copy.py`)
5. **Icons** (SF Symbols only, disciplined weight per context, `.hierarchical` category icons, outline -> `.fill` + single bounce on native iOS 26 Liquid Glass tab bar)
6. **Illustration / Mascot** (gouache hedgehog 02 placement rules, SwiftUI-only animation, day+night variants, off Home main logging surface, excluded from Widgets/Live Activities/exports)
7. **Copy** (100% `sr-Latn` Ekavica + `en` parity, gender-neutral, non-clinical 3-layer split, sparse `"—"` honesty, zero streaks/guilt)
8. **Accessibility** (`>= 52 pt` / `>= 44 pt`, `AX5` reflow, Reduce Motion fallbacks, `.accessibilityHidden(true)` on mascot, VoiceOver clarity, edit/delete visible)

## 7. `BLOCKED` Visual-Verification Protocol

The Product Owner works on a **Mac again (since `2026-12-06`)** plus an iPad and an iPhone, and CI runs on a **`$0` budget** (macOS tiers are manual-only while monthly Actions quota resets):

- **In local Mac sessions:** Build the app, run the Simulator journeys and capture Day and Night screenshots yourself; never ask the Product Owner to type commands.
- **In Linux devbox sessions:** Run `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main`, `python3 scripts/lint-copy.py`, and `python3 scripts/check-docs-drift.py`. Never claim visual layout, motion feel, or haptics passed on Linux.
- **Label unavailable checks honestly:**
  - `BLOCKED (needs Mac/device)` (outside a local Mac session) — Xcode build, iOS Simulator `XCUITest`, `performAccessibilityAudit()`, Tier 4 screenshot matrix, and Tier 4 simulator motion video recording.
  - `BLOCKED (needs TestFlight on iPhone)` — real CoreHaptics tactile feel, 3 a.m. dark-room OLED glare comfort, and one-thumb reach on physical iPhone.
- **Codemagic visual gate (every UI PR):** Codemagic simulator captures for every UI PR MUST:
  - be taken `>= 1.2 s` after animations settle, in **BOTH** Day and Night
  - include, whenever the PR touches them: Home with both timers running (Night), Ritam Day + Night, every capture sheet, and the Home empty state.
- **When visual checks unblock:** Inspect Tier 4 / Codemagic screenshots + simulator motion video on iPad, then complete real-device 3 a.m. QA on Build #1 via TestFlight.
