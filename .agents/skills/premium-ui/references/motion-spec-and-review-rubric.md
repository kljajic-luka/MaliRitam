# Motion Spec Template & 1–5 Review Rubric (`ADR-024`)

Companion reference for [`.agents/skills/premium-ui/SKILL.md`](../SKILL.md).

## 1. PR Body Motion & Haptics Spec Template

Copy this block into every Account A PR that touches SwiftUI transitions, springs, keyframes, symbol effects, mascot animations, or haptics:

```markdown
## Motion & Haptics Spec (`ADR-024`)

| Surface / Trigger | Token | Curve / Keyframes | Numbered Sub-Steps | Haptic (`Taktilni odziv`-gated) | Night Calm (`21:00–07:00`) | Reduce Motion Fallback | Blocks 2-Tap? |
|---|---|---|---|---|---|---|---|
| `<View / action>` | `press` / `select` / `tab` / `appear` / `celebrate` / `number` / `draw` / `idle` / `timerActive` | `<exact ADR-024 curve>` | 1. ... 2. ... 3. ... | `<NurseryHaptics / .sensoryFeedback / None>` | `<bounce×0.5 / blink-only / stagger-off>` | `<exact ADR-024 fallback>` | `No` |

### Global Motion Cap Proof
- Max spring bounce introduced: `<= 0.35` (`<value>`)
- Max simultaneously running continuous animations on screen: `<= 1` (`<which one>`)
- Shortest repeating animation period: `>= 2.0 s` (`<value or N/A>`)
- Explicit `.animation(_:value:)` only (zero bare `.animation(_:)`): `Yes`
- Visual / motion simulator check status: `BLOCKED (no Mac — iPad/iPhone only)` (or link to Tier 4 video artifact once unblocked)
```

## 2. Eight-Dimension Review Rubric (`1–5` Scale)

Account C reviewers score every UI PR in the review summary. **Passing bar:** `>= 4/5` on every applicable dimension, zero `<= 2/5` scores, and zero broken `AGENTS.md` / `ADR-024` invariants.

| Dimension | `1–2` (Block Merge) | `3` (Needs Revision) | `4–5` (Approve) |
|---|---|---|---|
| **1. Motion** | Bare `.animation(_:)`, `bounce > 0.35`, flashing `> 3x/s`, repeating `< 2s`, >1 continuous loop, replays `appear` on tab switch, or delays 2-tap save. | Uses SwiftUI springs/effects without exact `ADR-024` token mapping or missing Night Calm damping / PR Motion Spec sub-steps. | Exact `ADR-024` tokens, numbered sub-steps, Night Calm (`21:00–07:00`) damping, explicit `.animation(_:value:)`, crisp Reduce Motion fallback, zero save delay. |
| **2. Haptics** | Ungated `.sensoryFeedback` bypassing `"Taktilni odziv"`, haptic fired before SQLite commit, or haptic on scroll/tick/`appear`/idle. | Gated properly, but mismatched haptic weight vs. `ADR-024` haptic map. | 100% routed through the single settings-gated wrapper; exact `ADR-024` haptic mapping; save haptics strictly post-commit; zero UI sound. |
| **3. Typography** | Fixed font sizes, missing `.monospacedDigit()`, ALL CAPS badges, rounded body prose, or `> 2` weights cluttering screen. | Rounded applied inconsistently or Serbian diacritics (`č ć š ž đ`) cramped at large sizes. | `.fontDesign(.rounded)` on titles & numbers, SF Pro default on body/labels, `.monospacedDigit()` everywhere, Dynamic Type through `AX5`, `<= 2` weights + `1` hero. |
| **4. Color** | Hardcoded hex in views, gradients, tints used as full-screen washes, or WCAG contrast `< 4.5:1` / `< 3.0:1`. | Uses semantic tokens, but Night v3 glare or widget parity drifts. | Strict `NurseryPalette` Day + Night v3 tokens, tints scoped to allowed surfaces, `scripts/lint-copy.py` 100% green including tint & widget pairs. |
| **5. Icons** | Emoji used as UI icons, mixed weights in same context, or custom tab bar replacing iOS 26 Liquid Glass tab bar. | SF Symbols used, but missing `.hierarchical` on category icons or outline -> `.fill` tab state. | Native SF Symbols only, `.regular` rows / `.semibold` primary CTAs, `.hierarchical` category icons, outline -> `.fill` + single bounce on native iOS 26 Liquid Glass tab bar. |
| **6. Illustration / Mascot** | Mascot on Home main logging surface (with entries), in Widgets/Live Activities/exports, uses Lottie/Rive/GIF, or missing `.accessibilityHidden(true)`. | Mascot appears on empty state but misses night variant, sleeping signature pose, or Night Calm idle damping. | Locked gouache hedgehog 02 on empty/waiting/onboarding/sparse states, sleeping signature pose at night, Apple-native SwiftUI animation, day+night variants, clean Home logging surface. |
| **7. Copy** | Missing `sr-Latn`/`en` parity, gendered baby copy, clinical verdict, streak/guilt phrasing, or `0` instead of `"—"` on sparse days. | Bilingual parity present, minor tone stiffness or developer jargon. | Calm, warm, factual `sr-Latn` (Ekavica) + `en` parity, 3-layer pediatric separation intact, `scripts/lint-copy.py` clean. |
| **8. Accessibility** | Target `< 44 pt` (or primary `< 52 pt`), `AX5` clipping, Reduce Motion ignored, VoiceOver timer chatter, or edit/delete hidden solely behind swipe/long-press. | Reflows mostly cleanly, minor VoiceOver label grouping improvement needed. | `>= 52 pt` / `>= 44 pt` targets, clean `AX5` `HStack -> VStack` reflow, full Reduce Motion fallbacks, single post-commit VoiceOver announcement, visible edit/delete. |
