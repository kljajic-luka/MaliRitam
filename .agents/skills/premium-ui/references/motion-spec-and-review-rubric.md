# Motion Spec Template & 1–5 Review Rubric (`ADR-025` / `ADR-024`)

Companion reference for [`.agents/skills/premium-ui/SKILL.md`](../SKILL.md) and [`docs/design/TACTILE_CRAFT_V4_ROADMAP.md`](../../../../docs/design/TACTILE_CRAFT_V4_ROADMAP.md).

## 1. PR Body Motion & Haptics Spec Template

Copy this block into every `ui` lane PR that touches SwiftUI transitions, springs, keyframes, symbol effects, mascot animations, or haptics:

```markdown
## Motion & Haptics Spec (`ADR-025` / `ADR-024`)

| Surface / Trigger | Token | Curve / Keyframes | Numbered Sub-Steps | Haptic (`Taktilni odziv`-gated) | Night Calm (`21:00–07:00`) | Reduce Motion Fallback | Blocks 2-Tap? |
|---|---|---|---|---|---|---|---|
| `<View / action>` | `press` / `select` / `tab` / `appear` / `celebrate` / `number` / `draw` / `idle` / `timerActive` | `<exact ADR-025 curve>` | 1. ... 2. ... 3. ... | `<NurseryHaptics (playsHapticsOnly) / .sensoryFeedback / None>` | `<S<=0.28, I*0.60, bounce×0.5, stagger-off>` | `<160ms crossfade / static badge>` | `No (0ms hold)` |

### Global Motion & Performance Proof
- Max spring bounce introduced: `<= 0.35` (`0.0` on routine `select`/`number`; `<value>`)
- Max simultaneously running continuous animations on screen: `<= 1` (`<which one>`)
- `1.0 s` `TimelineView` isolated in leaf `LiveElapsedText` (never wrapping `ScrollView`): `Yes`
- Explicit `.animation(_:value:)` only (zero bare `.animation(_:)`): `Yes`
- Visual / motion simulator check status: `BLOCKED (needs Mac/device)` outside a local Mac session (or link to Codemagic / Tier 4 video artifact once unblocked)
```

## 2. Eight-Dimension Review Rubric (`1–5` Scale)

Independent reviewers score every UI PR in the review summary. **Passing bar:** `>= 4/5` on every applicable dimension, zero `<= 2/5` scores, and zero broken `AGENTS.md` / `ADR-025` / `ADR-024` invariants.

| Dimension | `1–2` (Block Merge) | `3` (Needs Revision) | `4–5` (Approve) |
|---|---|---|---|
| **1. Motion & Timers** | Bare `.animation(_:)`, `bounce > 0.35`, routine toggle bounce, `> 0 ms` modal save hold, `1s` `TimelineView` wrapping `ScrollView`, or layout-jumping top Undo bar. | Uses SwiftUI springs/effects without exact `ADR-025` token mapping or missing Night Calm damping / PR Motion Spec sub-steps. | Exact `ADR-025` Kowalski tokens, `0 ms` modal dismiss + floating Undo pill, leaf `LiveElapsedText`, Night Calm damping, `160 ms` Reduce Motion crossfade + static active badge. |
| **2. Haptics** | Ungated `.sensoryFeedback` bypassing `"Taktilni odziv"`, missing `playsHapticsOnly = true`, haptic before SQLite commit, night sharpness `> 0.28`, or haptic on scroll/tick/`appear`/idle. | Gated properly, but missing sculpted envelope or Night Calm dual-axis clamp. | `playsHapticsOnly = true` + foreground `prewarm()`, 100% routed through `"Taktilni odziv"` wrapper, exact `ADR-025` 6-envelope recipes & Nightstand clamp, post-commit only. |
| **3. Typography & Canvas** | Fixed font sizes, missing `.monospacedDigit()`, ALL CAPS badges, rounded body prose, stacked `1 pt` "card soup" on Home, or `> 2` weights cluttering screen. | Rounded applied inconsistently or Home `"Danas"` lacks `3:1` `.largeTitle` hero contrast. | Canvas-first Home (`3:1` `.largeTitle` hero time on raw canvas + `0.5 pt` hairlines), tactile 3-pad instrument deck, `.fontDesign(.rounded)` titles & numbers, `.monospacedDigit()`, Dynamic Type through `AX5`. |
| **4. Color & Glass** | Hardcoded hex in views, gradients, Liquid Glass on scrolling content cards, tints used as full-screen washes, or WCAG contrast `< 4.5:1` / `< 3.0:1`. | Uses semantic tokens, but Night v3 glare or widget parity drifts. | Strict `NurseryPalette` Day + Night v3 tokens, Liquid Glass restricted strictly to tab bar + floating `UndoToastHost` capsule, `scripts/lint-copy.py` 100% green. |
| **5. Icons** | Emoji used as UI icons, mixed weights in same context, or custom tab bar replacing iOS 26 Liquid Glass tab bar. | SF Symbols used, but missing `.hierarchical` on category icons or `.replace.downUp.byLayer` on swaps. | Native SF Symbols only, `.regular` rows / `.semibold` primary CTAs, `.hierarchical` category icons, `.symbolEffect(.replace.downUp.byLayer)` swaps, outline -> `.fill` + single bounce on tab bar. |
| **6. Illustration / Mascot** | Mascot on Home main logging surface (with entries), in Widgets/Live Activities/exports, uses Lottie/Rive/GIF, or missing `.accessibilityHidden(true)`. | Mascot appears on empty state but misses night variant, sleeping signature pose, or Night Calm idle damping. | Locked gouache hedgehog 02 on empty/waiting/onboarding/sparse states, sleeping signature pose at night, Apple-native SwiftUI animation, day+night variants, clean Home logging surface. |
| **7. Copy & Reviews** | Missing `sr-Latn`/`en` parity, gendered baby copy, clinical verdict, streak/guilt phrasing, `0` instead of `"—"` on sparse days, or sentiment-gated review prompts (`5.6.1`/`3.2.2`). | Bilingual parity present, minor tone stiffness or developer jargon. | Calm, warm, factual `sr-Latn` (Ekavica) + `en` parity, 3-layer pediatric separation intact, un-gated Settings feedback/review links, `scripts/lint-copy.py` clean. |
| **8. Accessibility** | Target `< 44 pt` (or primary `< 52 pt`), `AX5` clipping, Reduce Motion ignored, VoiceOver timer chatter, cut-off post-save speech, or edit/delete hidden solely behind swipe/long-press. | Reflows mostly cleanly, minor VoiceOver label grouping improvement needed. | `>= 52 pt` (`68–72 pt` Home pads) / `>= 44 pt` targets, clean `AX5` `ViewThatFits` / `VStack` reflow, `+150 ms` `.high` VoiceOver announcement + Home Undo rotor, `4.5 s` / `9.0 s` adaptive toast timeout, visible edit/delete. |
