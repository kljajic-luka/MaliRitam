# Living hedgehog: motion spec (FD #28)

> **Status:** Decided by the Product Owner (`2026-12-05`, interactive session; recorded as `FD #28`). Design only: this PR ships no Swift. Implementation starts **after the three Zajedno lanes merge** ([`2026-12-05-zajedno-build1-parallel-sessions.md`](../plans/2026-12-05-zajedno-build1-parallel-sessions.md)), in the PR series of §8.
> **Session plan and decisions M1–M10:** [`docs/plans/2026-12-05-hedgehog-motion-design-session.md`](../plans/2026-12-05-hedgehog-motion-design-session.md). **Variant catalogue (all 18 variants, exact maths):** [`design/mascot/motion/VARIANTS.md`](../../design/mascot/motion/VARIANTS.md). **Motion lab** (what the Product Owner judged): [`design/mascot/motion/lab/`](../../design/mascot/motion/lab/) · private artifact `https://claude.ai/artifact/LYCxe3D4FYdcZDZSoFXNQP`. **Art to generate:** [`design/mascot/motion/VEO_PROMPT_PACK.md`](../../design/mascot/motion/VEO_PROMPT_PACK.md). **Art intake:** [`scripts/mascot/process_motion_clips.py`](../../scripts/mascot/process_motion_clips.py).
> Where this spec and an ADR disagree, the ADR wins, except two amendments that `FD #28` makes: the 10 MB → 12 MB mascot cap (`ADR-034` amendment, written in PR M4) and the night idle set of §4.1 (`ADR-024` §7.9 amendment: the calmer A2 behaviours at night, ear twitches day only as today; written in PR M1).

## 1. What the Product Owner chose

The pick line from the lab: **`A3 B2 C2 D2 H2 T3 E2 s0.15 w0.30 b0.014 sp0.006 l0.08`**, plus these answers:

| # | Topic | Decision |
|---|---|---|
| P1 | Moments | All five groups A–E (checkpoint 1). |
| P2 | Feeding pose | A **new blanket-cuddle still** (N1), not the existing leaf pose (checkpoint 1). |
| P3 | Bundle budget | Mascot cap **raised from 10 MB to 12 MB** (checkpoint 1). Amends `ADR-034`. |
| P4 | Depth tools | **Shader warp now**; painted head/spine plates are optional extras (checkpoint 1). |
| P5 | Awake life | **A3 Curious companion** by day; **the calmer A2 behaviour set at night** (checkpoint 3). Ear twitches stay day only, as today. |
| P6 | Sleeping | **B2 Dreaming.** |
| P7 | Widgets | **C2 Dream blur** (`.blurReplace`). |
| P8 | Save reaction | **D2 Deep breath** (renamed from the lab's "Proud breath" so no name praises or grades). |
| P9 | Hug received (in app) | **H2 Self-hug** (with the tiny painted heart N3). |
| P10 | Touch | **T3 Purr shiver.** |
| P11 | Depth | **E2 Layered** (shadow + ear depth): shadow opacity **0.15**, width **0.30**, belly swell **0.014**. **Spines move only in reactions** (T3, D2), never in the always-on breath (checkpoint 3). |
| P12 | New AI art | **3 stills + 2 clips:** N1 blanket cuddle, N2 heart hold, N3 tiny heart; K2 wake-and-stretch (replaces today's wake clip, day only), K3 snuggle into the blanket (day only; at night a crossfade to N1, to keep the budget). No heart clip (checkpoint 3). |

## 2. What changes compared with today

| Area | Today (`MascotDirector`, `MascotRigView`, `MascotBellyBreath.metal`) | After this spec |
|---|---|---|
| Breath curve | symmetric `0.5 − 0.5·cos`, period day 4.5 s / night 5.9 s; sleeping 5.5 / 6.0 s | asymmetric inhale/exhale/rest, per-breath jitter, sighs (§3.1); awake 3.6 / 4.7 s, sleeping 5.6 / 7.3 s (`M7`: one breath every 3–4 s awake) |
| Body warp | belly swell only (`swell` 0.018 day / 0.009 night) | one `mascotLivingBody` shader: chest rise + belly swell + head tilt + weight shift + nose twitch + squash; spine ring only during reactions (§3.2) |
| Depth | none | contact shadow under the rig (§3.3), ear follow-through and lift (§3.4) |
| Idle behaviour | blinks + ear twitches (day only) | + weight shift and a behaviour bag every 6–14 s by day (A3), A2 set every 12.8–32 s at night (§4.1); ear twitches stay day only |
| Sleeping | breath + night drift dots | + sighs, nose twitch every 18–35 s, re-curl every 60–120 s (§4.2); the dots stay as today |
| Save reaction | witness: 2.5° tilt + blink + blush, 1.6 s | **D2 Deep breath**, 1.5 s (§4.3) |
| Tap | happy eyes + both-ear twitch (day); breath ×1.4 (night) | **T3 Purr shiver** (day); night unchanged (§4.5) |
| Hug received | none | **H2 Self-hug** with the N3 heart (§4.4) |
| Widgets | static `mascot_widget_idle` | state stills with one `.blurReplace` transition per entry (§5) |
| Clips | V3 curl (day+night), V4 wake (day) | V3 kept; V4 → **K2 wake-and-stretch** (day); new **K3 snuggle** (day only; at night a crossfade) |

## 3. Shared model

All coordinates are unit coordinates of the 200 pt rig canvas (`design/mascot/build1/manifest.json` → `rig`). The Core state machine stays pure and testable (seeded `SplitMix64`, injected monotonic clock), as `MascotDirector` is today.

### 3.1 Breath `b(t)`

Phase `p = (t − t₀)/T` of the current breath:

```text
inhale  p < i          : b = 0.5 − 0.5·cos(π·p/i)
exhale  i ≤ p < 0.85   : b = 0.5 + 0.5·cos(π·(p − i)/(0.85 − i))
rest    p ≥ 0.85       : b = 0
i = 0.38 awake, 0.45 sleeping
```

Per breath (seeded): `T × (1 ± 0.08)`, amplitude `× (1 ± 0.12)`. A **sigh** (amplitude × 1.6, period × 1.3) every 6–9 breaths awake, every 5–8 asleep. Breaths start and end at `b = 0`, so the curve is continuous. Lagged breath `bL(t) = b(t − 0.08 s)` drives the ears.

| Constant | Awake day | Awake night | Sleeping day | Sleeping night |
|---|---|---|---|---|
| `T` (s) | 3.6 | 4.7 | 5.6 | 7.3 (5.6 × 1.3) |
| `chest` | 0.010 | 0.006 | 0.016 | 0.0096 |
| `swell` | 0.014 | 0.0084 | 0.022 | 0.0132 |
| belly centre / radius | (0.63, 0.70) / (0.20, 0.19) | same | (0.52, 0.55) / (0.40, 0.40) | same |

Night = amplitudes × 0.6, periods × 1.3, behaviour gaps × 1.6 (§6).

### 3.2 `mascotLivingBody` (replaces `MascotBellyBreath.metal`)

One stitchable distortion on the **composed** rig (base, ears, eye patch, blush), so every layer warps together. With every term at rest it is the identity; with only `swell` it equals today's belly breath.

```metal
#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static float2 rot(float2 v, float a) { float c = cos(a), s = sin(a); return float2(c*v.x - s*v.y, s*v.x + c*v.y); }

[[ stitchable ]] float2 mascotLivingBody(float2 position, float2 size,
    float2 C, float2 B, float2 Br, float2 H, float2 P, float2 N, float floorY,
    float chest, float swell, float spine, float theta, float dTheta, float phi, float nose, float sx, float sy) {
    float2 uv = position / size;
    float hW  = clamp((floorY - uv.y) / 0.62, 0.0, 1.0);          // 0 at the feet, 1 at the head
    float hdW = 1.0 - smoothstep(0.30, 0.66, uv.y);                // head weight
    float2 src = uv;
    src.y = uv.y + (floorY - uv.y) * chest;                         // chest rise from the floor
    src.x = C.x + (uv.x - C.x) * (1.0 + 0.35 * chest * hW);         // slight narrowing as it rises
    float2 d = (uv - B) / Br;                                       // belly swell (today's formula)
    float w = exp(-2.0 * dot(d, d)) * (1.0 - smoothstep(floorY - 0.14, floorY - 0.02, uv.y));
    src -= (uv - B) * swell * w;
    src = H + rot(src - H, -theta * hdW);                           // head tilt / look up
    src = P + rot(src - P, -phi * hW);                              // weight shift, feet locked
    float sW = smoothstep(0.20, 0.44, length(uv - C));              // spine ring (reactions only, P11)
    src -= (uv - C) * spine * sW;
    src = C + rot(src - C, -dTheta * sW * 0.6);                     // spines trail the head turn
    float nW = exp(-pow(length(uv - N) / 0.035, 2.0));              // nose twitch
    src.y += 0.010 * nose * nW;
    src.x = P.x + (src.x - P.x) / sx;                               // squash about the feet
    src.y = floorY - (floorY - src.y) / sy;
    return src * size;
}
```

SwiftUI: `.distortionEffect(ShaderLibrary.mascotLivingBody(.float2(size), .float2(C), …, .float(sy)), maxSampleOffset: CGSize(width: 0.06 * size.width, height: 0.06 * size.height), isEnabled: frame.isWarping)`. Angles in radians. `isEnabled` is false when every term is at rest (Reduce Motion, paused), as today.

`0.06` covers the measured worst case (0.058 of the canvas, at the ear tips during a look-up with a re-curl). Core clamps the uniforms so it can never exceed that: `θ` ±3°, `φ` ±1.6°, `chest` ≤ 0.040, `spine` ≤ 0.010, `sx`/`sy` within 0.97–1.03 (a unit test checks the clamps).

| Uniform | Awake | Sleeping |
|---|---|---|
| `C` spine-ring centre | (0.58, 0.55) | (0.52, 0.55) |
| `H` head pivot (neck) | (0.62, 0.60) | (0.62, 0.60) |
| `P` body pivot (feet) | (0.60, 0.9574) | (0.52, 0.9574) |
| `N` nose | (0.735, 0.475) | (0.735, 0.57) |
| `floorY` | 0.9574 | 0.9574 |

`H` and `N` were placed by eye on the art in the lab session.

### 3.3 Contact shadow (E2; drawn in SwiftUI under the rig, not warped)

`Ellipse()` filled with `EllipticalGradient(colors: [#3A2A22.opacity(α), .clear], center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5)` (fractions of the frame, so it stays elliptical), frame `(2·0.30·size) × (2·0.034·size)` centred at `(0.56, floorY − 0.004)`; sleeping: centre `(0.52, …)`, width × 0.40/0.30, height 0.040.

- `α₀` = **0.15 day / 0.28 night** (× 1.875 so it still reads on `#101413`).
- Breathes against the body: `.scaleEffect(x: 1 − 0.5·chest·b, y: 1)`, `opacity α₀·(1 − 0.12·b)`; slides `x += 0.04·sin φ·size` on weight shift.
- Reduce Motion: the same shadow, static (`b = 0`). The shadow is also baked into **no** asset: widgets stay shadow-free (`ADR-031` payload and height limits unchanged).

### 3.4 Ears (separate layers, E2)

Each ear rotates about its pivot (`rig.ear_pivots_unit`) by `twitch + depth`, **before** the warp:

- twitch (unchanged): `4°·sin(2πu)·(1 − u)` over 0.28 s, second ear +0.08 s, stillness 6–14 s (`MascotDirector` constants). **Day only, as today**; at night only the depth terms below move the ears.
- depth: `−1.4·(θL − θ)` (trail the head turn, settle after it) and lift `−0.006·bL·size` in y.
- `θL` = `θ` through a critically-soft spring `ω = 9 rad/s`, `ζ = 0.75` (one small overshoot, < 8%). Integrate it in Core with fixed sub-steps so tests are deterministic.

### 3.5 Blinks and eyes (unchanged)

`ADR-037` §4: day 4–9 s gaps, night 6–11 s, 1 in 8 a 12–16 s pause, 1 in 8 a double blink (0.12 s gap); steps 0.06 s day / 0.08 s night; slow blink = step × 2. Happy eyes = `eyes_happy`.

## 4. Chosen moments

Motion & Haptics Spec table (`.agents/skills/premium-ui/SKILL.md` §5 format):

| Surface / Trigger | Token | Curve / Keyframes | Sub-steps | Haptic | Night Calm (21:00–07:00) | Reduce Motion Fallback | Blocks 2-Tap? |
|---|---|---|---|---|---|---|---|
| Any mascot · always on (awake) | mascot life (own timings) | breath §3.1; φ = 0.9°·(0.6 sin(2πt/11 + a) + 0.4 sin(2πt/17 + b)) | 1. breath 2. blinks 3. ear twitches 4. weight shift 5. **A3** behaviour bag | none, ever | A2 bag, gaps × 1.6, amplitudes × 0.6, periods × 1.3 | R1 still + static shadow | No (`allowsHitTesting(false)` except the Home hero tap target) |
| Any mascot · sleeping | mascot life | breath §3.1 (i = 0.45) | 1. breath + sighs 5–8 2. nose twitch 18–35 s 3. re-curl 60–120 s 4. drift dots (night, as today) | none | amplitudes × 0.6, periods × 1.3 | S1 still + static shadow | No |
| Home hero · log saved (feed, diaper; today's witness triggers + 60 s burst gate) | **D2 Deep breath** | chest +0.022: in 0–0.6 s, hold to 1.1 s, out to 1.5 s (ease-in-out) | 1. deep inhale 2. happy eyes 0.55–1.1 s 3. spine ripple on the exhale | none (`logCommit` already fired) | chest +0.012, half eyes | nothing (static) | No: starts after commit, never delays it |
| Home hero · hug received (Zajedno `hugReceived`) | **H2 Self-hug** | squash sx 0.975 / sy 1.015 about P: in 0–0.4 s, hold, release 1.5–2.0 s | 1. squeeze 2. happy eyes 0.1–1.6 s + blush 0.7 3. N3 heart rises 0.10 and fades 0.3–1.5 s | **none** (Zajedno D19) | half eyes, blush 0.35 | crossfade 0.16 s to N2 still, hold 1.7 s, crossfade back | No |
| Home hero · tap | **T3 Purr shiver** | happy eyes 0–0.6 s; spine += 0.004·sin(2π·6t)·e^(−6t) for 0.6 s | 1. touch-down purr 2. happy eyes 3. spine ripple | `hedgehogPurr` once at touch-down (day 0.25/0.18, night 0.15/0.15), gated by Taktilni odziv | slow blink + breath T × 1.4 for 6 s (today's rule); no shiver, no happy eyes | nothing visual; purr still fires | No |
| Home hero · feed started (in app) | **K3 snuggle clip** | 25 frames @ 12 fps (2.0 s), 160 ms crossfades in/out | 1. clip 2. hold N1 still | none | **not played**: 0.16 s crossfade R1 → N1 (no night frames) | crossfade 0.16 s to N1 | No |
| Home hero · sleep timer stopped (day) | **K2 wake-and-stretch clip** | 37 frames @ 12 fps (3.0 s) | 1. clip 2. hold R1 | none | **not played**: 0.16 s crossfade S1 → R1 (today's rule) | crossfade 0.16 s | No |

### 4.1 A3 by day, A2 at night (P5)

Shuffle bag (no behaviour repeats until the bag is empty), one behaviour after a gap of **6–14 s by day** / **8–20 s × 1.6 at night**:

| Behaviour | Day (A3) | Night (A2) | Keyframes |
|---|---|---|---|
| Ear flick | ✓ | ✓ | one ear, 5°·sin(2πu)(1 − u) over 0.32 s |
| Slow blink | ✓ | ✓ | step × 2 |
| Head tilt toward you | ✓ | ✓ | θ → 2.5° (0.6 s ease-out), hold 1.2 s, back 0.8 s |
| Sigh | ✓ | ✓ | next breath is a sigh |
| Nose sniff | ✓ | — | 3 pulses `sin(π·u/0.12)`, starting 0 / 0.27 / 0.54 s |
| Look up | ✓ | — | θ → −2° (0.4 s), hold to 1.0 s, back by 1.4 s; half eyes 0–0.15 s and 1.25–1.4 s |
| Both-ear perk | ✓ | — | +5° both ears, 0.15 s up, hold to 0.3 s, down by 0.5 s |
| Shoulder lift | ✓ | — | chest += 0.012·sin(π·u/0.9) |

Night amplitudes × 0.6 apply to behaviours too. When the bag switches (day ↔ night), it is emptied and refilled. The A2 ear flick is a behaviour, not the always-on twitch: at night it is the only ear movement besides the depth terms (§3.4). This is the `ADR-024` §7.9 amendment written in PR M1.

### 4.2 B2 Dreaming

B1 breath (§3.1, sleeping) plus: nose twitch (2 pulses, 0.12 s each, 0.25 s apart) every 18–35 s; **re-curl** every 60–120 s: sx 1.015, sy 0.985, φ 0.8°, 1.0 s in, 0.8 s out (ease-in-out), with the tilt spring's follow-through. Sighs every 5–8 breaths. Night drift dots exactly as today (`MascotView`, night + sleeping only).

### 4.3–4.5 Reactions

Keyframes are in the table above and in `VARIANTS.md` §D (D2, H2, T3). A reaction plays on top of the always-on life and is dropped (not queued) if another is running. Only one burst gate exists: today's 60 s witness gate, which now gates D2.

## 5. Widgets (C2 Dream blur)

WidgetKit runs no timeline, frame sequence or shader. When a new timeline entry arrives, the system animates **once** from the old view to the new one, then the widget is still. So every widget moment is **still → still**:

```swift
Image(entry.mascot.assetName)                 // §5.1 table
    .resizable().scaledToFit()
    .id(entry.mascot)
    .transition(reduceMotion ? AnyTransition.opacity : AnyTransition(.blurReplace))
    .animation(entry.isStale ? nil : .smooth(duration: reduceMotion ? 0.16 : 0.7), value: entry.mascot)
Text(entry.line).contentTransition(.opacity)
```

### 5.1 State → still (both parents' widgets, including the partner widget)

| Entry state (priority top-down) | Still (widget catalog) | Source |
|---|---|---|
| Partner data stale > 30 min (Zajedno D15) | `mascot_widget_idle` — **no transition** (`entry.isStale` → `.animation(nil)`) | exists |
| Hug received ≤ 10 min ago (Zajedno) | `mascot_widget_heart` | N2 (new) |
| Sleep running | `mascot_widget_sleep` (24 pt in the small widget, as today) | exists (unused today) |
| Feed running | `mascot_widget_cuddle` | N1 (new) |
| Sleep ended ≤ 10 min ago / feed ended ≤ 10 min ago | `mascot_widget_awake_soft` (R1 with half eyes) | composite of rig layers |
| Night 21:00–07:00 (no timer) | `mascot_widget_sleep` | exists |
| Morning 07:00–10:00 | `mascot_widget_wave` | R8 pose |
| Evening 18:00–21:00 | `mascot_widget_reader` | P1 pose |
| Otherwise | `mascot_widget_idle` | exists |

- The timeline (one entry per minute for 60 min, `.atEnd`) also gets an entry at 07:00, 10:00, 18:00, 21:00 and 10 min after a timer ends, so the still changes on time. Times of day use the device's local time zone, as Night Calm does today.
- `WidgetProjection` gets two new fields, **`activeFeedStartedAtUtc`** and **`lastHugReceivedUtc`** (timestamps only: no partner name, no note). Both are wiped with the projection when widgets are disabled or data is erased, and covered by the projection sanitization tests (invariant 3). `lastHugReceivedUtc` is written by the Zajedno hug path, so PR M5 coordinates with Zajedno Lane 2.
- Tinted / Clear modes: reuse `mascot_widget_idle_tinted` (awake states) and `mascot_widget_sleep_tinted` (sleep, night). No new tinted art.
- StandBy keeps hiding the mascot. Lock Screen Live Activity keeps `mascot_liveactivity_sleep` unchanged (no animation; `ADR-031` §4b limits).
- New widget stills ship as **HEIC** (Any + Dark, `@2x` 160 px / `@3x` 240 px): PNG would cost about 3× and break the 12 MB cap.

## 6. Night, Reduce Motion, battery, accessibility

- **Night Calm** (21:00–07:00 or Night palette, today's rule): amplitudes × 0.6, periods × 1.3, behaviour gaps × 1.6, the A2 bag, no happy eyes from behaviours, night art (the graded `_night` layers). No flashing ever.
- **Reduce Motion:** no warp, no shadow motion, no blinks, no behaviours, no clips: R1 (awake) or S1 (sleeping) with the static shadow; reactions as in §4 (only H2 shows anything: a 0.16 s crossfade to the N2 still). Clips become 0.16 s crossfades: K2 → R1, K3 → N1. Widgets use `.opacity`.
- **Battery:** `TimelineView(.animation(minimumInterval: 1/30))`; paused off-screen (`onScrollVisibilityChange`), in background, in Low Power Mode and under Reduce Motion (today's `MascotDirector` rules, unchanged). One shader pass over a ≤ 200 pt layer; no per-frame image swaps except while a clip plays. Never a haptic on breathing or behaviours.
- **One loop per screen** (`ADR-024`): while a feed or sleep `timerActive` pulse is visible on Home, the hero holds its still pose and is **fully still, with no blinks** (`suppressContinuous` stops blinks too, as today); one-shot reactions and clips still play.
- **Accessibility:** VoiceOver labels unchanged (`accessibilityHidden(true)` on the art), `accessibilityIgnoresInvertColors(true)`, no new focusable elements.

## 7. Budgets

### 7.1 Bundle (cap 12 MB = 12,582,912 B, `FD #28`)

Measured on `2026-12-05` by `process_motion_clips.py` on the real takes (PR M4; per-item bytes in [`design/mascot/motion/manifest.json`](../../design/mascot/motion/manifest.json)). The estimates this table held before the art existed were within 2%.

| Item | Bytes |
|---|---|
| Before M4: all mascot PNG + HEIC, app + widget catalogs | 9,778,224 |
| − 14 unreferenced Session 11 `mascot_<state>_<day\|night>` PNGs (all but `mascot_resting_*`, removed in M4) | −859,598 |
| K2 wake-and-stretch (take 1), day, 37 frames, 288 px HEIC | +1,276,131 |
| K3 snuggle (take 1), day only, 25 frames | +796,003 |
| N1, N2 pose stills, day + night, 600 px HEIC | +409,518 |
| N3 heart sprite, day + night, 64/96 px PNG | +34,856 |
| Widget stills × 5 (Any + Dark, HEIC): cuddle, heart, wave, reader, awake_soft | +381,565 |
| **After M4** (V4 wake frames still in the catalog) | **11,816,699 (≈ 0.77 MB headroom)** |
| PR M6: − V4 wake frames, once the player plays K2 (`--retire-replaced`) | −1,248,636 → ≈ 10.57 MB |

**Why V4 stays until M6** (changed from the original plan, which deleted it in M4): today's player plays V4 by name, and `MascotClipPlayer.isAvailable` skips a clip whose frames are missing, so deleting V4 before M6 would turn the day wake into a hard cut in any build made in between. M4 spent the second lever below instead.

New clip frames are **288 px (96 pt @3x)**, not 360 px: the Home hero is 92 pt, so iOS only scales down. Levers if a later take comes in heavier, in order: trim K3 to 1.5 s (19 frames); ~~delete the unused legacy PNGs~~ (spent in M4).

**K3 edge fade.** In both K3 takes the blanket slides in from the lower right, past the edge of the rig canvas. The Home hero has no frame, so the canvas edge would slice the blanket with a straight line for about 0.25 s (take 1) or 0.8 s (take 2). The pipeline fades art outside the start/end silhouettes (grown by 2.5%) to clear over the outer 7% of the canvas (`edge_fade`, K3 only), and every clip must pass the edge-cut check (no opaque run longer than 1% of the side on the outermost row or column). A 10% fade was tried first and ghosted the reaching paw.

### 7.2 Memory (gate: animated − Reduce Motion peak ≤ 12 MB, `XCTMemoryMetric`, Codemagic `09-mascot-memory`)

| Source | Estimate |
|---|---|
| Rig layers | unchanged (already inside the gate) |
| Distortion offscreen at 200 pt @3x / 92 pt @3x | 1.44 MB / 0.30 MB |
| Contact shadow (vector gradient) | ~0 |
| Clip player: 3 frames decoded ahead + start/end stills, 288 px | ≈ 1.7 MB peak, released after the clip (`process_motion_clips.py` reports it) |

The clip player decodes frames itself (ImageIO from `NSDataAsset` data sets, a 3-frame window) and drops them after the clip. Loading clip frames as `Image(decorative:)` asset images would let the system cache every decoded frame (≈ 12 MB for K2 + K3) and break the gate.
| N3 sprite | < 0.05 MB |

Re-run the memory journey after PR M2 and PR M6 (Codemagic manual `ios-screenshots` workflow).

## 8. Implementation plan (after the Zajedno lanes merge)

Each PR: one goal, ≤ 450 net Swift LOC, files ≤ 300 lines (≤ 400 hard), required Codemagic `ios-pr-check` (`FD #20`, no bypass), `./scripts/check.sh`, a Motion & Haptics table, `[Unreleased]` CHANGELOG line, fresh-context review.

| PR | Goal | Main files | Proof |
|---|---|---|---|
| **M1** Core | `MascotLife` in `RhythmDomain`: breath track (§3.1), behaviour bag (A3 day / A2 night), tilt spring, dream schedule (B2), reactions D2/H2/T3/night-tap, `MascotRigFrame` (all §3.2 uniforms + eyes, ears, blush, shadow). Pure, seeded, injected clock. | `MascotLife.swift`, `MascotReactions.swift`, `MascotLifeTests.swift` | `@Test`s: breath continuity and shape; jitter and sigh cadence bounds; bag never repeats before empty; night uses A2 and × 0.6 / × 1.3 / × 1.6; spring overshoot < 8%; reaction lengths (1.5 / 2.0 / 0.7 s); Reduce Motion → rest frame; same seed → same frames; uniform clamps (§3.2); no ear twitch at night. **`ADR-024` §7.9 amendment** (night idle set) in `ios/DECISIONS.md`. |
| **M2** Body | `MascotLivingBody.metal` (replaces `MascotBellyBreath.metal`), `MascotRigView` wiring, contact shadow, ear depth; Reduce Motion still. | `MascotLivingBody.metal`, `MascotRigView.swift`, `MascotShadow.swift` | Simulator screenshots Day/Night/Reduce Motion; memory journey ≤ 12 MB; identity check: all-zero uniforms render pixel-identical to the R1 still. |
| **M3** Reactions | D2 on log commit (replaces witness), T3 on tap with the existing purr, H2 on `ZajednoRemoteChange.hugReceived` (needs Zajedno merged) with the N3 sprite (H2 falls back to happy eyes + blush until N3 exists). | `MascotView.swift`, `HomeHeroCard.swift`, new `MascotReactionsView.swift` (keeps both under 300 lines) | UI test: tap → one purr, no second haptic; hug → no haptic; logging is never delayed (2-tap). |
| **M4** Art intake | After the Product Owner delivers the Veo/Flow art: `process_motion_clips.py` → N1, N2, N3, K2, K3, widget stills; remove the 14 unreferenced legacy PNGs (V4 wake frames stay until M6, §7.1); **`ADR-034` amendment (12 MB)** in `ios/DECISIONS.md`; `design/mascot/motion/manifest.json` + `contact_sheet.jpg`. | asset catalogs, `DECISIONS.md` | Script `PASS` (start/end match, edge cut, boil on holds + lighting flicker, fringe, budget); contact sheet; founder visual approval. |
| **M5** Widgets | §5: state → still mapping, `.blurReplace`, time-of-day and partner states, boundary entries, tinted reuse; `WidgetProjection` fields `activeFeedStartedAtUtc` and `lastHugReceivedUtc` with sanitization tests. | `LedgerWidgetSupport.swift`, `LedgerWidgetPresentation.swift`, widget layouts | `verify-caregiver-journeys` (widgets), Simulator widget timeline screenshots per state, Reduce Motion → opacity. |
| **M6** Clips | `MascotClipPlayer`: 288 px frames as ImageIO data sets (§7.2; M4 writes them as `.imageset` like today's clips, so M6 moves `mascot_clip_wakestretch_*` / `mascot_clip_cuddle_*` to data sets), 3-frame prefetch window, K2 on day sleep stop, K3 on day feed start then hold N1 (night and Reduce Motion: crossfades); then `process_motion_clips.py --retire-replaced` deletes the V4 wake frames. | `MascotClipPlayer.swift`, `MascotClip.swift` (Core contract + tests), asset catalog | Memory journey; clip lands on its still (no size pop) at 1× and 0.25× speed in Simulator. |

## 9. Acceptance (founder iPhone pass after M6)

1. At 3 a.m. (Night + lowest brightness) the hedgehog breathes slower and smaller and never draws the eye.
2. Awake by day it never repeats the same little behaviour twice in a row, and never feels busy.
3. Sleeping: you notice a sigh or a re-curl only now and then.
4. Saving a log never waits for the hedgehog.
5. A hug never vibrates; a tap purrs exactly once.
6. Widgets change picture once per news item, softly, then stay still.
7. Reduce Motion: a calm still picture everywhere; nothing moves.

## 10. Out of scope

Tilt parallax or motion sensors (`M10`), Lottie/Rive or any third-party animation (`AGENTS.md` invariant 1), animated Live Activities, unofficial continuous widget animation, painted head/spine plates (optional prompts exist in the pack; using them needs a new budget check).
