# Mali Ritam Mascot Specification & Asset Pipeline (`ADR-024`)

> **Status:** Character direction **LOCKED** (Founder Decision #3 & #11, `2026-11-25`, [`ADR-024`](../../ios/DECISIONS.md)). **Shipped in Session 11 (`PREMIUM-UI-011`):** all 16 required Day/Night transparent PNG imagesets (`mascot_<state>_<day|night>.imageset`, `@2x`/`@3x`, `46–80 KB` each, `953.9 KB` / `0.93 MB` total <= `2.0 MB` budget) are integrated under `ios/LittleRhythmApp/Resources/Assets.xcassets/Mascot/` and rendered by `MascotView.swift`. Optional `peek` was skipped for Build #2 per Session 11 Founder Gate.
> **Session 1 Scope Note (historical):** Documentation and pipeline contract only were committed in Session 1. Raw source JPEGs are preserved as staging masters in [`incoming/`](incoming/) (never bundled into the app target).

> **Build #1 redesign (`ADR-034`, 2026-11-29):** the hedgehog becomes a layered rig with a belly warp and AI-made one-shot clips (12 fps frame sequences); mascot budget raised to **≤ 10 MB**; Home keeps the small hedgehog after the first entry. Art brief: [`2026-11-29-build1-art-and-animation-brief.md`](2026-11-29-build1-art-and-animation-brief.md); behaviour: [`../../docs/design/2026-11-29-build1-premium-redesign-spec.md`](../../docs/design/2026-11-29-build1-premium-redesign-spec.md) §7. Where this README conflicts, `ADR-034` wins. **R4 batch 1 outputs** (rig layers, widget/Live Activity assets, AppIcon) and their manifest: [`build1/`](build1/README.md).

---

## 1. Locked Character Brief — Gouache Hedgehog 02

- **Character:** **Gouache Hedgehog 02** — a warm, gender-neutral sitting hedgehog with a **cream face**, **sage and slate spines**, and a **terracotta belly**, painted in a **soft storybook gouache** style that harmonizes directly with our Calm Premium palette (linen `#F7F4EF`, botanical sage `#216052`, slate `#3B505C`, terracotta `#A85832`).
- **Identity Rules:** Strictly **gender-neutral** and **not a baby** (zero bows, pacifiers, diapers, stethoscopes, thermometers, bottles, or gendered blue/pink accessories). Quiet, cozy, observant bedside companion — calm, never hyper or cartoonishly frantic.
- **Signature Pose:** **Sleeping / curled-up** (`sleeping`) is the mascot's signature pose, featured prominently at night and on sleep-related or sparse rhythm empty states.
- **Shipped Asset Catalog Coverage (`Assets.xcassets/Mascot/`):** All 8 required states × Day & Night (`16` imagesets): `idle`, `blink` (rebuilt 1:1 from `idle` so only eyelids change during the `0.12 s` crossfade), `wave`, `privacy`, `sleeping` (static painted dots masked out so SwiftUI drift dots animate cleanly without doubling), `searching`, `reading`, and `resting`. Optional `peek` is skipped for Build #2 (revisit after moms test). Staging source masters remain unbundled in [`design/mascot/incoming/`](incoming/).

---

## 2. Raroque Prompt Pack & Style-Mix Method (For Generating / Refining Missing Variants)

Per Founder Decision #3 (Raroque method: **30+ prompts, deliberate style mixing, strict curation** — never ship a single-prompt AI output):

- **Style Lock Formula:** `warm storybook gouache illustration + matte paper grain + soft hand-painted edges + minimal botanical palette (cream #F7F4EF face, muted sage #216052 & slate #3B505C spines, warm terracotta #A85832 belly) + isolated on clean solid background for transparent cutout + cozy quiet bedside mood + zero text, zero watermarks, zero props suggesting gender or medicine`.
- **Day vs. Night Prompt Adjustment:**
  - **Day (`day`):** Soft warm morning daylight, creamy highlights, readable directly on `#F7F4EF` / `#FCFBF8`.
  - **Night (`night`):** Dimmed warm moonlit gouache (lower highlight luminance so it never glares at 3 a.m.), gentle warm rim separation readable directly on Night v3 `#101413` / `#161B1A` (never pure white halos or harsh neon outlines).
- **Exact Twin Requirement for `blink`:** Generate/paint `blink` by modifying **only** the eyelids of the approved `idle` frame so every spine, contour, and pixel aligns 1:1 during the `0.12 s` eyelid crossfade (zero jitter).

---

## 3. Required States & Variants

Every required state ships with **both** a `day` and a `night` variant using the canonical naming convention **`mascot_<state>_<day|night>`**:

> **Superseded (`2026-12-05`, PR M4, `FD #28`):** the Build #1 rig, poses and clips ([`build1/`](build1/README.md), [`motion/`](motion/README.md)) replaced these Session 11 stills. Only `mascot_resting_*` is still drawn (the Ritam export canvas), so it is the only one left in the app catalog; the other 14 unreferenced PNGs were removed to keep the mascot art inside the 12 MB cap. Their 2048 px masters stay in [`incoming/`](incoming/README.md). The table below is kept as history.

| State | Canonical Asset Names | Primary Surfaces | SwiftUI Animation Behavior |
|---|---|---|---|
| **`idle`** | `mascot_idle_day`, `mascot_idle_night` | General empty/waiting states, Home empty/first-day state, default fallback | Breathe scale `1.0 <-> 1.02` (`3.2 s` `easeInOut` repeat) + eyelid crossfade to `blink` every `4–7 s` (`0.12 s`) |
| **`blink`** | `mascot_blink_day`, `mascot_blink_night` | Paired eyelid-closed twin of `idle` (exact same pose/pixels otherwise) | Crossfaded over `idle` for `0.12 s` every `4–7 s` (remains active during Night Calm) |
| **`wave`** | `mascot_wave_day`, `mascot_wave_night` | Onboarding, first-run welcome | Gentle SwiftUI rotation/scale sway on appear (single/slow calm cycle; respects Night Calm & Reduce Motion) |
| **`privacy`** | `mascot_privacy_day`, `mascot_privacy_night` | Privacy assurance, encrypted backup / export progress & waiting states | Calm gentle breathe (holding a small lock or acorn; zero clinical or cloud imagery) |
| **`sleeping`** *(Signature)* | `mascot_sleeping_day`, `mascot_sleeping_night` | **Signature pose** — night empties, sleep-related empties, `Ritam` "not enough data yet" state | Slow breathing scale (`1.0 <-> 1.02`, `3.2 s`) + subtle drifting `z`/dot marks via SwiftUI `TimelineView`/`phaseAnimator` (paused in Night Calm & Reduce Motion) |
| **`searching`** | `mascot_searching_day`, `mascot_searching_night` | Empty filter/search results in `Zapisi` | Gentle subtle settle on appear + calm `idle` breathe |
| **`reading`** | `mascot_reading_day`, `mascot_reading_night` | `Nauka` empty/filtered states or loading states | Calm `idle` breathe (cozy book, zero text on pages) |
| **`resting`** | `mascot_resting_day`, `mascot_resting_night` | Empty `Zapisi` day/history state | Calm `idle` breathe |
| **`peek`** *(Optional — Session 11)* | `mascot_peek_day`, `mascot_peek_night` | Optional small "save-moment peek" inside capture sheets (**deferred to Session 11 decision**) | Quick non-blocking spring peek tied to `celebrate` (`<= 0.7 s`), static/omitted under Reduce Motion |

---

## 4. Placement Rules (Founder Decision #11, Verbatim Policy)

> *"I love the hedgehogs, especially the sleeping one. Use them as much as possible and animate them. Follow Raroque's guide: waiting screens and empty data must never be boring, use our animated mascot."*

- **Required Surfaces (Core Brand Element):** Show the animated hedgehog on **EVERY** empty state, loading/waiting state, onboarding, first-run, backup/export progress, the `Ritam` "not enough data yet" state, and `Nauka` empty states. Use **`sleeping`** as the signature pose at night and on sleep-related empties.
- **Home (`Početna`) Boundary:** Keep the mascot **off Home's main logging surface** once entries exist so 2-tap logging stays spotless and uncluttered; **allow** it on Home's **empty / first-day state** (zero entries recorded yet).
- **Capture Sheet Save-Moment Peek:** Allowed as an **optional** small peek inside capture sheets; final call deferred to **Session 11**.
- **Excluded in This Redesign:** Widgets (`LittleRhythmWidgets`), Lock Screen Live Activities, CSV/JSON/text exports, and `Dnevna razglednica` stay **mascot-free** in this redesign.
- **Future Scope (Out of This Redesign):** The mascot should later appear in **widgets (and possibly Live Activities)** as a planned future item, with its **own ADR** when we get there; that work is explicitly out of this redesign's scope.

---

## 5. Export Spec, Budgets & Repo Pipeline (`incoming/` -> `Assets.xcassets`)

### Technical Asset Specification
- **Master Format:** Transparent **PNG**, **sRGB** color profile, **`1024 × 1024 px`** square source with balanced optical padding (clean alpha edges, zero white fringe on `#101413`).
- **App Bundle Delivery:** Either:
  - Raster `@2x` + `@3x` `.imageset` slices (**`<= 150 KB` per imageset**), **OR**
  - Single-scale **PDF** with `"Preserve Vector Data"` enabled (if vectorized cleanly without losing gouache warmth).
- **Total Mascot Bundle Budget:** **`<= 2.0 MB`** combined across all states and Day/Night variants.
- **Naming Convention:** `mascot_<state>_<day|night>` (lowercase ASCII snake_case, e.g., `mascot_sleeping_night.imageset`).

### Incoming -> Session 11 Integration Pipeline
1. **Founder Curation & Delivery (Off-Repo -> `design/mascot/incoming/`):** The founder drop is staged in [`incoming/`](incoming/) (11 state JPEGs + contact sheet). Backgrounds are still solid and five required night variants are still missing. Remaining founder/Session 11 prep: generate the missing night paintings, run background removal or token matching (`#F7F4EF` / `#101413`), color-temperature night pass, and `blink` pixel alignment, producing transparent PNG/PDF masters. Incoming stays staging-only — **never** bundled directly into the iOS target.
2. **Session 11 Conversion (`ui` lane):** the `ui` lane converts/optimizes approved files from `design/mascot/incoming/` into `ios/LittleRhythmApp/Resources/Assets.xcassets/Mascot/*.imageset` with explicit `light` / `dark` appearance slots (or explicit `mascot_<state>_<day|night>` sets bound to `NurseryPalette.resolvedTheme`), verifies every imageset is `<= 150 KB` and total mascot footprint is `<= 2 MB`, and wires the SwiftUI mascot component.

---

## 6. Animation & Accessibility Contract (Zero Third-Party SDKs)

- **Apple-Native SwiftUI Only:** Animate exclusively with native iOS 17+ SwiftUI primitives (`keyframeAnimator`, `phaseAnimator`, explicit `.animation(_:value:)`, opacity layer crossfade for `blink`, gentle scale/rotation/offset transforms for `breathe`/`wave`, SwiftUI dot shapes for sleeping drift).
- **Strictly Forbidden:** **Zero** Lottie, **zero** Rive, **zero** GIF/WebP/APNG decoders, and **zero** third-party animation packages (`AGENTS.md` Invariant #1).
- **Accessibility & Motion Caps (`ADR-024`):**
  - Always apply **`.accessibilityHidden(true)`** — the mascot is purely emotional warmth and **never** conveys required status or clinical information alone.
  - **Reduce Motion (`@Environment(\.accessibilityReduceMotion)`):** Render **100% static** (disable breathe, drift dots, wave, and blink crossfade).
  - **Single Continuous Loop Cap:** At most **one** continuously animated element visible on screen at a time (never run mascot `idle` breathe alongside an active `timerActive` pulse on the same screen).
  - **Night Calm (`21:00–07:00` local):** Disable continuous `idle` breathe/drift motion; keep only the gentle `4–7 s` blink crossfade.
  - **Zero 2-Tap Blocking:** Mascot views must never intercept taps or delay input (`allowsHitTesting(false)`).

---

## 7. Pre-Integration Curation Checklist (Every Asset Must Pass All 10 Checks)

- [x] **Character consistency:** Same hedgehog proportions, face shape, spine silhouette, and gouache brushwork across all states.
- [x] **Small-size legibility:** Silhouette and expression stay clearly readable when scaled down to **`48 × 48 px`**.
- [x] **Day & Night surface harmony:** Clean transparent edges with zero halo/fringe on both Day `#F7F4EF` / `#FCFBF8` and Night v3 `#101413` / `#161B1A` (and legacy `#121817`).
- [x] **Zero text or logos:** No letters, numbers, watermarks, signatures, or readable book text.
- [x] **Not a baby:** Zero pacifiers, cribs, diapers, or baby clothing.
- [x] **No gendered or medical props:** Zero pink/blue gender cues, bows, stethoscopes, thermometers, syringes, or medicine bottles.
- [x] **Original IP safety:** No visual resemblance to recognizable third-party characters or copyrighted storybook IP.
- [x] **Exact `blink` twin:** `mascot_blink_*` aligns pixel-for-pixel with `mascot_idle_*` except closed eyelids (verified via 4× amplified pixel diff).
- [x] **Calm mood:** Soft, cozy, bedside expression — never hyper, startled, sad, or guilt-inducing.
- [x] **Size & format budget:** Transparent sRGB cutouts sliced `@2x`/`@3x` (`360 px` / `540 px`) -> `46–80 KB` per imageset (`<= 150 KB`), total mascot bundle `953.9 KB` (`0.93 MB <= 2.0 MB`).

---

## 8. Lane Ownership

- **`ops` lane (rules and docs):** Owns `design/README.md`, `design/mascot/README.md`, prompt packs, curation checklists, and Session 11 review sign-off.
- **`ui` lane (iOS UI):** Owns `ios/LittleRhythmApp/Resources/Assets.xcassets/Mascot/*.imageset` conversion and all SwiftUI mascot views/animations (Session 11).
