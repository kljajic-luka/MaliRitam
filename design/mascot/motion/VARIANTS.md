# Living hedgehog: motion variant catalogue (lab source of truth)

> Session: [`docs/plans/2026-12-05-hedgehog-motion-design-session.md`](../../../docs/plans/2026-12-05-hedgehog-motion-design-session.md) (decisions M1–M10). Founder answers at checkpoint 1 (`2026-12-05`): all five moment groups A–E; **new blanket-cuddle still** for the feeding pose (placeholder until the art exists); mascot bundle cap **raised to 12 MB** (amends `ADR-034`'s 10 MB, recorded as `FD #28`); **shader warp now**, painted head/spine plates optional.
> **Founder picks (checkpoint 2–3, `2026-12-05`):** `A3 B2 C2 D2 H2 T3 E2 s0.15 w0.30 b0.014 sp0.006 l0.08`; A3 by day with the **A2 bag at night**; **spines move only in reactions** (E2 for the always-on breath; the T3 and D2 ripples stay); new art = N1, N2, N3 stills + K2, K3 clips. The final per-moment recipes live in the spec below.
> The lab ([`lab/`](lab/)) implements every formula here exactly, so that what the Product Owner picks on the phone is what the Swift session builds. The final choice per moment lives in [`docs/design/2026-12-05-living-hedgehog-motion-spec.md`](../../../docs/design/2026-12-05-living-hedgehog-motion-spec.md).

All coordinates are **unit coordinates of the 200 pt rig canvas** (`0…1`, y down), from `design/mascot/build1/manifest.json` → `rig`. Times are seconds. Angles are degrees, positive = clockwise on screen.

## 0. Shared model

### 0.1 Anchors

| Name | Value | Source |
|---|---|---|
| `floorY` | `0.9574` | `rig.floor_y` |
| Body pivot `P` (weight shift, tilt) | `(0.60, 0.9574)` | `MascotRigView` head-tilt anchor |
| Head pivot `H` (head tilt, look up) | `(0.62, 0.60)` (neck, above the paws) | new; placed by eye in the lab |
| Ear pivots | left `(0.4706, 0.3443)`, right `(0.7779, 0.3193)` | `rig.ear_pivots_unit` |
| Eye centres | left `(0.5716, 0.4247)`, right `(0.7623, 0.4179)` | `rig.eye_centres_unit` |
| Nose `N` | awake `(0.735, 0.475)`, sleeping `(0.735, 0.57)` | new; placed by eye in the lab |
| Cheeks (blush) | `(0.54, 0.47)`, `(0.78, 0.455)`; ellipse `0.08 × 0.045`, blur `0.012`, `#E8957E` | `MascotRigView` |
| Belly (awake) | centre `(0.63, 0.70)`, radius `(0.20, 0.19)` | `MascotRigView` |
| Body (sleep ball) | centre `(0.52, 0.55)`, radius `(0.40, 0.40)` | `MascotRigView` |
| Spine ring centre `C` | awake `(0.58, 0.55)`; sleep `(0.52, 0.55)` | new |

### 0.2 Breath curve `b(t)` (replaces the symmetric cosine)

A real breath is not a sine. One cycle of period `T` has phase `p = (t − t₀)/T`:

- **inhale** `p < 0.38`: `b = 0.5 − 0.5·cos(π·p/0.38)`
- **exhale** `0.38 ≤ p < 0.85`: `b = 0.5 + 0.5·cos(π·(p − 0.38)/0.47)`
- **rest** `p ≥ 0.85`: `b = 0`

Per breath, a seeded RNG (`SplitMix64`, as `MascotDirector`) draws `T·(1 ± 0.08)` and amplitude `·(1 ± 0.12)`, so no two breaths are identical. Every 6–9 breaths one **sigh**: amplitude `× 1.6`, period `× 1.3`. `b` is continuous across breath boundaries (each breath starts and ends at 0).

**Lagged breath** `bL(t) = b(t − lag)`: the spines and ears ride the body a beat late (`lag` default `0.08 s` = 2 frames at 24 fps).

### 0.3 The living-body warp (one stitchable `distortionEffect`)

A SwiftUI `distortionEffect` returns, for each destination pixel, the **source** position to sample. Applied once to the composed rig (`base + ears + eye patch + blush`), so every layer warps together. In unit space (`uv = position/size`), in this order:

1. **Height weight** `hW = clamp((floorY − uv.y)/0.62, 0, 1)` (0 at the feet, 1 at the top of the head) and **head weight** `hdW = smoothstep(0.66, 0.30, uv.y)` (0 below the paws, 1 at the head).
2. **Chest rise** (vertical stretch from the floor, slight narrowing): `src.y = uv.y + (floorY − uv.y)·chest·b`; `src.x = C.x + (uv.x − C.x)·(1 + 0.35·chest·b·hW)`.
3. **Belly swell** (today's shader, kept): `d = (uv − B)/Br`, `w = exp(−2·d·d)·(1 − smoothstep(floorY − 0.14, floorY − 0.02, uv.y))`, `src −= (uv − B)·swell·b·w`.
4. **Head tilt / look** (rotate the upper body about `H`, fading to 0 at the paws): `src = H + Rot(−θ·hdW)·(src − H)`.
5. **Weight shift** (whole body about `P`, feet locked): `src = P + Rot(−φ·hW)·(src − P)`.
6. **Spine settle** (outer ring, lagged): `r = |uv − C|`, `sW = smoothstep(0.20, 0.44, r)`, `src −= (uv − C)·spine·bL·sW` plus the tilt follow-through `src = C + Rot(−(θL − θ)·sW·0.6)·(src − C)` where `θL` is `θ` through a soft spring (`ω = 9 rad/s`, `ζ = 0.75`: one small overshoot, < 8%).
7. **Nose twitch** (local): `nW = exp(−(|uv − N|/0.035)²)`, `src.y += 0.010·n(t)·nW` with `n(t)` a short pulse train (below).
8. **Squash** (reactions only): `src.x = P.x + (src.x − P.x)/sx`, `src.y = floorY − (floorY − src.y)/sy`.

`maxSampleOffset = 0.03 × size` per axis. Uniforms: `size, floorY, C, B, Br, H, P, N, chest·b, swell·b, spine·bL, θ, θL − θ, φ, n, sx, sy` (all `Float`/`float2`). Cost: one pass over a ≤ 92 pt layer at ≤ 30 Hz; no texture swaps.

### 0.4 Contact shadow (in code, under the rig, not warped)

`Ellipse` at `(0.56, floorY − 0.004)`, radii `(0.30, 0.034)`, `RadialGradient` from `#3A2A22` at `α₀` to clear. Day `α₀ = 0.16`, night `α₀ = 0.30` (on `#101413` it needs more to read). It breathes **against** the body: `scaleX = 1 − 0.5·chest·b`, `opacity = α₀·(1 − 0.12·b)`; on weight shift it slides `x += 0.04·sin φ`. Sleep ball: centre `(0.52, floorY − 0.004)`, radii `(0.40, 0.040)`.

### 0.5 Ears (separate layers, depth)

Each ear rotates about its own pivot by `twitch(t) + depth(t)`, **before** the warp:

- twitch (today's engine): `4°·sin(2πu)·(1 − u)` over `0.28 s`, lag `0.08 s` between ears, stillness 6–14 s. Left ear negated.
- **depth / follow-through** (new): `−(θL − θ)·1.4` (ears trail the head turn a beat and settle after it) and a lift `y −= 0.006·bL` (they ride the top of the breath, 1.3× the head).

### 0.6 Blinks and eyes (today's engine, kept)

Blink `open → half → closed → half → open`, step day `0.06 s` / night `0.08 s`; gaps day 4–9 s, night 6–11 s; 1 in 8 a 12–16 s pause; 1 in 8 a double blink (`0.12 s` gap). Happy eyes = `eyes_happy` patch. Slow blink = step × 2.

### 0.7 Night, Reduce Motion, battery

- **Night:** every amplitude × `0.6`, every period × `1.3`, behaviour gaps × `1.6`, no happy-eye flashes from behaviours, no nose sniff while awake. Night art = the graded `_night` layers.
- **Reduce Motion:** no warp, no shadow motion, no blinks, no behaviours: the R1 still (awake) or S1 still (sleeping), with the static shadow. Reactions become a `0.16 s` crossfade to the reaction still (or nothing).
- **Battery:** `TimelineView(.animation(minimumInterval: 1/30))`; paused off-screen, in background, in Low Power Mode and under Reduce Motion (today's rules). Never a haptic on breathing or behaviours.

### 0.8 Haptics

One haptic per action (`ADR-037`): the touch reaction may fire the existing `hedgehogPurr` (day 0.25/0.18, night 0.15/0.15) once at touch-down. Hug received: **no** haptic in-app (Zajedno D19: hugs never buzz). Save reaction: none of its own (the log commit already fired `logCommit`).

## A. Always-on life, awake (`In-app`)

| Variant | Breath | Life on top | Character |
|---|---|---|---|
| **A1 Soft breath** | `T = 3.6 s` day / `4.7 s` night; `chest 0.010`, `swell 0.014`, `spine 0.006`, lag 0.08 s | Blinks (0.6) + ear twitches (0.5) + shadow. No head or body motion. | The quietest. Today's engine with a real breath curve, depth and spines. |
| **A2 Living weight** | as A1 | + weight shift `φ(t) = 0.9°·(0.6 sin(2πt/11 + a) + 0.4 sin(2πt/17 + b))`; + one **idle behaviour** every 8–20 s from a shuffle bag (no repeat until the bag is empty): ear flick (one ear), slow blink, head tilt toward the viewer (`θ → 2.5°` over 0.6 s, hold 1.2 s, back over 0.8 s), sigh breath. | Feels like a small animal sitting beside you. |
| **A3 Curious companion** | as A1 | A2 + a richer bag every 6–14 s: nose sniff (3 pulses, 0.12 s each, 0.15 s apart), look up (`θ → −2°`, eyes open from half, 1.4 s), both-ear perk (`+5°` both, 0.5 s), shoulder lift (chest pulse `+0.012` over 0.9 s). | Most alive; risks feeling busy. |

## B. Always-on life, sleeping, signature pose (`In-app`)

Art: S1 (`rig_sleep`). Ball centre `(0.52, 0.55)`, radius `(0.40, 0.40)`.

| Variant | Breath | Life on top |
|---|---|---|
| **B1 Deep slow** | `T = 5.6 s` day / `7.3 s` night, inhale 0.45 of the cycle; `chest 0.016`, `swell 0.022`, `spine 0.008`, lag 0.12 s | Shadow only. |
| **B2 Dreaming** | as B1, sigh every 5–8 breaths | Nose twitch every 18–35 s (2 pulses); a **re-curl** every 60–120 s (squash `sx 1.015, sy 0.985` + `φ 0.8°` over 1.8 s, spring back with follow-through). |
| **B3 Rocked by breath** | as B1, `T = 6.2 s` | Body rocks with the breath (`φ = 0.5°·(b − 0.5)`), plus the three drift dots (today's look, night only). |

## C. Widget state moments (`Widget-feasible`)

WidgetKit cannot run a timeline, a frame sequence or a shader. When a new timeline entry arrives, the system animates **once** between the old and the new view (`.transition` on an `.id(state)` image, `.contentTransition` on text); animations are capped at about 2 s. So every widget moment is **still A → still B** with one system transition, then the widget is still again. The lab simulates exactly that: press "Next entry", one transition, then nothing.

**State stills** (both parents' widgets, including the partner widget, Zajedno D4/D15):

| State | Still | Status |
|---|---|---|
| Awake / day | R1 `rig_idle` | exists |
| Sleep started / sleeping | S1 `rig_sleep` | exists |
| Sleep ended (woke) | R1 with `eyes_half` (pre-composited `widget_awake_soft`) | composite of existing layers |
| Feed in progress | **blanket cuddle** `pose_cuddle` (NEW still; lab placeholder = shelter pose + soft blanket shape) | new art (`VEO_PROMPT_PACK.md` N1) |
| Feed ended | R1 with `eyes_half` → next entry R1 | composite |
| Hug received | **heart hold** `pose_heart` (NEW still; lab placeholder = happy eyes + painted-style heart) | new art (N2) |
| Morning 07–10 | R8 wave pose `pose_wave` | exists |
| Evening 18–21 | P1 reader pose `pose_reader` | exists |
| Night 21–07 (no sleep running) | S1 | exists |
| Stale > 30 min (partner) | R1, no transition | exists |

| Variant | Transition (on the image's `.id(state)`) | Animation |
|---|---|---|
| **C1 Soft settle** | `.opacity.combined(with: .scale(scale: 0.96, anchor: .bottom))` | `.smooth(duration: 0.6)` |
| **C2 Dream blur** | `.blurReplace` | `.smooth(duration: 0.7)` |
| **C3 Sink and rise** | `.asymmetric(insertion: .offset(y: 0.05·h).combined(with: .opacity), removal: .offset(y: 0.03·h).combined(with: .opacity))` | `.spring(duration: 0.8, bounce: 0)` |

Real widget sizes in the lab: small widget mascot 32 pt (24 pt with a sleep running), medium 34 pt, Lock Screen Live Activity 40 pt (`LedgerWidgetLayouts.swift`, `LiveActivityPhase.swift`), plus a 64 pt "proposed larger" preview. Tinted / StandBy rules are unchanged (StandBy hides the mascot).

## D. In-app reactions (`In-app`)

### D-save: after a log is saved (celebrates the baby; ≤ 1.6 s; never blocks logging; one per 60 s burst gate)

| Variant | Keyframes |
|---|---|
| **D1 Warm nod** | `θ`: 0 → 2.5° (0–0.35 s, ease out) → hold → 0 (1.2–1.6 s, ease in-out); slow blink at 0.40 s; blush `0.5·sin(π·t/1.6)`; ears trail by `θL`. Night: 1.2°, no blush. |
| **D2 Deep breath** (lab name was "Proud breath") | one extra breath on top: chest `+0.022` (0–0.6 s inhale, 0.6–1.1 s hold, 1.1–1.5 s exhale), happy eyes 0.55–1.1 s, spine settle ripple on the exhale. Night: chest `+0.012`, half eyes instead of happy. |
| **D3 Ear perk** | both ears `+6°` (0–0.25 s, right ear 0.08 s later), happy eyes 0.2–0.7 s, body lift `sy 1.012` (0.1–0.45 s) then back with no overshoot by 1.2 s. Night: ears `+3°`, no happy eyes. |

### D-hug: hug received while the app is open (Zajedno D4/D19; quiet, never buzzes)

| Variant | Keyframes |
|---|---|
| **H1 Heart hold** | crossfade R1 → `pose_heart` (0.25 s), heart-pose breath for 1.6 s, crossfade back (0.25 s). With the Veo clip **K4** later: R1 → heart → R1 as a 12 fps clip. |
| **H2 Self-hug** | squash `sx 0.975, sy 1.015` about `P` (0–0.4 s) with happy eyes and blush 0.7, a small painted heart rises `0.10` from the belly and fades (0.3–1.5 s), release with follow-through (to 2.0 s). |
| **H3 Quiet glow** | slow blink + blush 0.6 + `θ 1.5°` toward the viewer, 1.8 s. No heart. |

### D-touch: tap on the hedgehog (purr haptic once at touch-down, day and night)

| Variant | Keyframes |
|---|---|
| **T1 Look up + wiggle** | `θ` → −2° (look up, 0–0.25 s), happy eyes 0.1–0.7 s, wiggle `φ`: +1.5°, −1.0°, +0.5°, 0 at 0.35/0.55/0.75/0.95 s (ease in-out, 2.5 Hz, no overshoot), ears trail. 1.1 s. |
| **T2 Lean in** | body leans toward the tap side `φ = ±1.5°` (0–0.3 s), both ears perk `+4°`, happy eyes 0.1–0.6 s, settle by 0.9 s. |
| **T3 Purr shiver** | happy eyes + a tiny spine ripple synced to the purr: `spine += 0.004·sin(2π·6t)·e^(−6t)` for 0.6 s. |

Night touch (all variants): slow blink and the breath slows (`T × 1.4` for 6 s, today's rule); no wiggle, no happy eyes.

## E. Depth (`In-app`; the shadow alone is also `Widget-feasible` as part of the still)

| Variant | Shadow | Ear depth (0.5) | Spine warp |
|---|---|---|---|
| **E1 Grounded** | yes | no | no |
| **E2 Layered** | yes | yes | no |
| **E3 Full body** | yes | yes | yes (`spine 0.006`, lag 0.08 s) |

The lab adds sliders (shadow opacity, shadow width, belly swell, spine amount, spine lag) under E; the pick code carries the slider values (e.g. `E3 s0.16 w0.30 b0.014 sp0.006 l0.08`).

## Pick codes

Each variant has a code (`A1`…`E3`). The lab's "Pick this one" button shows it and adds it to "My picks", a one-line summary to paste back in chat, e.g. `A2 B2 C1 D1 H1 T1 E3 s0.16 w0.30 b0.014 sp0.006 l0.08`.
