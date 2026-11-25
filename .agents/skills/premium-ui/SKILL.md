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

1. **Normative numbers & rules:** [`ios/DECISIONS.md`](../../../ios/DECISIONS.md) (`ADR-024 — Calm Premium Design Direction`).
2. **Screen-by-screen design contract:** [`ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md`](../../../ios/docs/03-DESIGN-SYSTEM-QUIET-NOTEBOOK.md) (v3).
3. **Mascot brief, states & SwiftUI animation rules:** [`design/mascot/README.md`](../../../design/mascot/README.md).
4. **Always-on SwiftUI & iOS guardrails:** [`.agents/rules/little-rhythm-ios-guardrails.md`](../../rules/little-rhythm-ios-guardrails.md) and [`.agents/skills/swiftui-pro/references/mali-ritam-overrides.md`](../swiftui-pro/references/mali-ritam-overrides.md).

Whenever prose conflicts with a number in `ADR-024`, **`ADR-024` wins**.

## 3. The Raroque Method (Disciplined Indie Craft)

Inspired by indie developer Chris Raroque (*Luna*, *Amy*, *Ellie*), adapted for a 3 a.m. bedside baby app:

1. **Reference screenshot -> One-shot ~60% -> Section-by-section last 40%:** Anchor layout, hierarchy, and proportion against a concrete reference before coding; build the structural ~60% cleanly first, then refine the last 40% one section at a time (spacing, type pairing, icon weight, corner nesting, empty states, dark-mode warmth).
2. **Never one-shot an animation:** Write numbered sub-steps (trigger -> state transition -> spring/keyframe curve -> haptic hook -> Night Calm damping -> Reduce Motion fallback -> VoiceOver behavior) and implement and verify each sub-step individually.
3. **Iterate many times & ask *"Can I do this better?"*:** Treat the first compiling view as a rough draft. Inspect every alignment, tap target (`>= 52 pt` / `>= 44 pt`), AX5 reflow, and empty/sparse state (`"—"`).
4. **Layer polish over versions:** Ship clean foundation tokens first (Session 5), then layer screen craft (Sessions 7–12) and real-iPhone last-40% tuning (Session 14) rather than stuffing unrelated visual experiments into one oversized PR.

See [`references/raroque-method-and-anti-ai.md`](references/raroque-method-and-anti-ai.md) for worked SwiftUI checklists.

## 4. Anti-AI Checklist (NO vs. YES)

### NO (Reject on Sight)
- Purple, indigo, or pastel gradient backgrounds; gradient text.
- Custom glassmorphism blobs or stacked translucent blur cards behind text (keep only the native iOS 26 Liquid Glass tab bar).
- Identical shadowed card wrappers around every list row.
- One uniform corner radius everywhere (ignoring inner `<` outer nesting).
- Identical spacing everywhere (flattening visual hierarchy).
- Generic fade-and-slide entrance animations slapped onto every view or replayed on every tab switch.
- Mixed SF Symbol weights in the same row/context, or emoji used as UI icons.
- Generic AI filler copy (*"Track your journey!"*, greetings/hero banners on Home, streaks, targets, grading badges).
- One-prompt generic AI art, stock baby clip art, or Lottie/Rive/GIF third-party decoders.

### YES (Calm Premium Craft)
- **One dominant focal element per screen** (e.g., large SF Pro Rounded relative time in Home's `"Danas"` summary; 24h concentric clock on `Ritam`).
- **Shared `20 pt` surface + `1 pt` hairline dividers** as the default for ledgers; at most **one** elevated shadowed element per screen; **`12 pt`** controls; `.capsule` chips.
- **Subject-derived palette & category tints only where allowed:** warm linen Day + warmer/dimmer Night v3 + terracotta/botanical/slate tints on icon chips, quick-capture tiles, `Zapisi` row icons, and `Ritam` (never full-screen washes).
- **Motion only on meaningful moments** using the 9 named `ADR-024` tokens (`press`, `select`, `tab`, `appear`, `celebrate`, `number`, `draw`, `idle`, `timerActive`), capped at `bounce <= 0.35`, Night Calm damped (`21:00–07:00`), and Reduce Motion safe.
- **Disciplined SF Symbols** (`.regular` lists, `.semibold` primary actions, `.hierarchical` category icons, outline -> `.fill` tabs) and curated **gouache hedgehog 02** mascot on empty/waiting/onboarding states.

## 5. Motion Spec Table Template (Required in Every UI PR Body)

Include this exact table in every PR that adds or changes animation or haptics (full template in [`references/motion-spec-and-review-rubric.md`](references/motion-spec-and-review-rubric.md)):

```markdown
### Motion & Haptics Spec (`ADR-024`)
| Surface / Trigger | Token | Curve / Keyframes | Sub-steps (numbered) | Haptic (`Taktilni odziv`-gated) | Night Calm (`21:00–07:00`) | Reduce Motion Fallback | Blocks 2-Tap? |
|---|---|---|---|---|---|---|---|
| e.g. Feed save CTA | `celebrate` | `spring(duration: 0.5, bounce: 0.35)`, scale `1->1.12->0.98->1` (`<=0.7s`) | 1. Commit SQLite 2. Trigger symbol replace 3. Run scale keyframes 4. Show Undo banner | `playFeedSaved` (post-commit) | `bounce × 0.5` | Checkmark crossfade `0.2s` | No |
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

The Product Owner has **iPad + iPhone only (no MacBook)** and CI runs on a **`$0` budget** (macOS tiers are manual-only while monthly Actions quota resets):

- **In Linux devbox sessions:** Run `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main`, `python3 scripts/lint-copy.py`, and `python3 scripts/check-docs-drift.py`. Never claim visual layout, motion feel, or haptics passed on Linux.
- **Label unavailable checks honestly:**
  - `BLOCKED (no Mac — iPad/iPhone only)` — Xcode build, iOS Simulator `XCUITest`, `performAccessibilityAudit()`, Tier 4 screenshot matrix, and Tier 4 simulator motion video recording.
  - `BLOCKED (needs TestFlight on iPhone)` — real CoreHaptics tactile feel, 3 a.m. dark-room OLED glare comfort, and one-thumb reach on physical iPhone.
- **When visual checks unblock:** Inspect Tier 4 screenshots + simulator motion video in Session 13 (after Actions quota reset), then complete real-device 3 a.m. QA on Build #1 via TestFlight and fold notes into Session 14.
