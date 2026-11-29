# Mali Ritam hedgehog: art and animation brief for Build #1

**For:** the AI image and video generator making the hedgehog art.
**From:** the Mali Ritam design team, 29 Nov 2026.
**Attach with this brief:** `design/mascot/incoming/mascot_idle_day.jpeg` (the master reference) and `mascot_contact_sheet.png` (all current poses).

Please read all of Part 1 before generating anything. Every clip must obey Part 1. Parts 2–5 list exactly what to make.

---

## Part 1: Rules for every image and clip

### 1.1 Who the hedgehog is
- A small, round, **sitting hedgehog**, turned about three-quarters toward the viewer's right, painted in **soft storybook gouache** on matte paper.
- **Face and body:** warm cream (about `#F3E6D3`), with a slightly darker cream muzzle.
- **Belly:** a round **terracotta patch** (about `#C9785A`) on the lower front, like a smooth egg shape.
- **Spines:** soft **leaf-shaped** strokes in **sage green** (about `#7E9B78`) mixed with **slate blue** (about `#6F8396`). They are rounded and painterly, never sharp needles.
- **Ears:** two small rounded ears with a peach inner ear (about `#E2B49A`).
- **Eyes:** small, dark and **half-lidded**: sleepy, calm, kind. Never wide open, never startled.
- **Cheeks:** faint rosy blush (about `#E9B6A6`), soft edges.
- **Nose:** a small dark brown-grey oval.
- **Outline:** a loose, hand-drawn dark brown-grey line (about `#4A403C`), about 1–1.5% of the character's height, slightly uneven like a brush.
- **Mood:** a quiet, cozy, observant bedside companion. Gentle, slow and unhurried.
- **Identity rules (never break):** not a baby, gender-neutral. No bows, pacifiers, diapers, bottles, clothing, pink/blue gender colours, stethoscopes, thermometers or medicine. No text, letters, numbers, logos or watermarks anywhere, including on book pages.

### 1.2 Canvas, background and framing
- **Background:** one flat, solid **magenta `#FF00FF`**, edge to edge, with no gradient, texture, vignette, floor, cast shadow or reflection. (We cut the hedgehog out in post, and magenta never appears in the character. Do not use green or blue backgrounds: the spines are green and blue.)
- **Size:** square **2048 × 2048 px** for stills; **1080 × 1080 px** square for video (if only 16:9 is possible: 1920 × 1080 with the hedgehog inside the centre 1080 × 1080, and the left and right sides plain magenta).
- **Locked camera:** no zoom, pan, tilt, dolly, shake, focus change or depth-of-field. Same framing in every frame of every clip.
- **Same scale and position in every asset:** the sitting hedgehog is about **72% of the frame height**, horizontally centred, and its **bottom (feet and seat) rests on the same invisible floor line at 88% of the frame height**. The curled sleeping ball rests on the same floor line.
- **Lighting:** soft, even and warm from the upper left. It never changes during a clip: no flicker, no light sweeps, no glow.
- **No ground shadow:** we draw the shadow in code.
- **Edges:** keep the dark outline closed all the way around the silhouette, so the cut-out is clean. No soft fuzzy edge fading into the background, no stray paint flecks, no glow or halo.

### 1.3 Motion rules (video)
- **Calm and slow:** nothing fast, bouncy or hyper. Think of a sleepy animal at night.
- **Body stays planted:** feet and seat never slide; only the upper body, head, ears, paws and belly move.
- **Stable texture:** the gouache texture and brush strokes stay **locked to the body** and do not shimmer, crawl, re-paint or "boil" between frames. Spine count and shapes stay the same in every frame.
- **Anatomy stays consistent:** no extra or missing paws, toes, ears or eyes, and no morphing proportions.
- **Start and end frames:** every clip **starts and ends on the exact pose of its still** (listed per clip). If your tool supports first- and last-frame images, give it the still for both. The first and last 2 frames must be nearly identical to that still so the clip blends invisibly into the app.
- **Frame rate:** 24 fps. Export the highest quality available (ProRes or high-bitrate H.264/H.265 `.mov` or `.mp4`). We convert clips to 12 fps "on twos", the hand-made storybook look.
- **Overlapping action:** when the head moves, the ears follow about **2 frames (≈ 80 ms) later** and settle a moment after the head stops.
- **Easing:** every move starts and ends softly (slow in, slow out). No hard stops and no overshoot wobble.

### 1.4 Style lock prompt (paste at the start of every generation)
> Warm storybook gouache illustration on matte watercolour paper, soft hand-painted brush edges with a loose dark brown-grey outline. A small round sitting hedgehog, three-quarter view facing right: warm cream face and body, darker cream muzzle, round terracotta belly patch, soft leaf-shaped spines in muted sage green and slate blue, small rounded ears with peach inner ear, small dark half-lidded sleepy eyes, faint rosy cheeks, small dark nose. Calm, cozy, gentle bedside companion, gender-neutral, not a baby. Flat solid magenta #FF00FF background, no floor, no shadow, no gradient. Locked camera, centred, character 72% of frame height, feet on a line at 88% of frame height. No text, no logos, no props unless stated.

---

## Part 2: Stills for the living rig (the always-on hedgehog)

The app animates these stills itself (breathing, blinking, ear twitches, tap reaction), so they must line up **pixel-perfectly**. Make **R1 first**, then make every other R-still as an **edit of R1** ("change only the stated area; keep every other pixel identical"). We only use the edited area, so small changes elsewhere are fine, but the pose, size and position must not move.

| ID | What to make | Exact instructions |
|---|---|---|
| **R1** | **Master sitting pose, eyes open** | Matches `mascot_idle_day.jpeg`: sitting, paws resting on the terracotta belly, feet forward, half-lidded calm eyes. This is the source of truth for everything else. |
| **R2** | Eyes **half closed** | Edit R1: upper eyelids lowered to cover half of each eye. Change only the eye area. |
| **R3** | Eyes **closed** (blink) | Edit R1: eyes are gentle closed curved lines, curving downward like the sleeping pose. Change only the eye area. |
| **R4** | **Happy eyes** | Edit R1: eyes are soft upturned crescent arcs (like a quiet smile), with cheeks slightly rosier. Change only the eyes and cheeks. |
| **R5** | **Clean plate, no ears** | Edit R1: remove both ears and paint the head fur and spines naturally where the ears were. Everything else is identical. |
| **R6** | **Left ear alone** (the viewer's left) | The left ear exactly as in R1, alone on magenta, in the same position as in R1. Extend its painted base **about 30 px further down into where the head would be**, so it can rotate without showing a gap. |
| **R7** | **Right ear alone** | Same as R6 for the right ear. |
| **R8** | **Paw-wave rest pose** | Edit R1: only the viewer's right paw is raised to shoulder height, palm out, as in `mascot_wave_day.jpeg`. This is the first and last frame of clip V1. (Skip it if your video tool makes V1 directly from R1.) |
| **S1** | **Curled sleeping ball** (signature pose) | Matches `mascot_sleeping_day.jpeg`: curled into a round ball, face tucked in, eyes closed, tiny paws holding the belly. **No floating dots or "z" letters** (we draw those in code). Same floor line and scale rules. |
| **S2** | Sleeping, **slightly deeper breath** | Edit S1: the ball is about 2% taller at the top only (an inhaled breath). Everything else is identical. This is optional, because we can warp S1 in code. |
| **P1** | **Reader pose** | Sitting like R1, holding a small open book with blank pages (no text, no pictures) against the belly, eyes looking down at the book. |
| **P2** | **Shelter pose** | Sitting like R1, paws tucked close, hugging **one small sage-green leaf** against the belly; eyes softly half-lidded; a calm, reassuring look. |

**Night versions:** do **not** make them. We apply one consistent night colour grade in post (a dimmer, warmer moonlit look) so day and night always match. The only exception is optional: a painted **S1 night** version (sleeping ball in dim warm moonlight, lower highlights, no white halo). Make it only if it looks clearly better than our grade.

---

## Part 3: Video clips (one-shot moments)

Durations are exact targets (± 0.1 s). Frame numbers are at 24 fps. Every clip starts and ends on its listed still.

### V1: Welcome wave
**Duration:** 2.2 s (53 frames) · **Start/end:** R1 · **Where it plays:** onboarding, and once each morning between 07:00 and 10:00.

| Time | Frames | Action |
|---|---|---|
| 0.00–0.20 s | 0–5 | Anticipation: the body dips about 2% lower and the eyes soften. |
| 0.20–0.60 s | 5–14 | The viewer's right paw rises to shoulder height; the eyes become happy crescents (R4 look). |
| 0.60–1.60 s | 14–38 | **Two slow, gentle waves**, wrist swinging about ±14°. Ears follow 2 frames late. |
| 1.60–2.00 s | 38–48 | The paw lowers back onto the belly; the eyes return to half-lidded. |
| 2.00–2.20 s | 48–53 | Settle into the exact R1 pose. |

> Prompt: *[style lock]* The hedgehog gives a slow, friendly hello: a small dip, then raises its right paw and waves twice gently, with happy crescent eyes, then lowers the paw and settles back exactly into the starting pose. Calm, unhurried, no bouncing. 2.2 seconds.

### V2: Gentle witness (after a feed or diaper is logged)
**Duration:** 1.6 s (38 frames) · **Start/end:** R1 · **Where it plays:** Home, right after a log is saved. It celebrates the baby; it is not a reward for the parent.

| Time | Frames | Action |
|---|---|---|
| 0.00–0.35 s | 0–8 | The head tilts **about 2.5°** toward the viewer (a tiny affectionate nod). |
| 0.35–0.60 s | 8–14 | A **slow blink** (closing takes about 100 ms, opening about 160 ms). |
| 0.40–1.20 s | 10–29 | The cheek blush warms slightly, then fades back. |
| 1.20–1.60 s | 29–38 | The head returns upright; ears settle 2 frames late; end exactly on R1. |

> Prompt: *[style lock]* The hedgehog notices something lovely: it tilts its head very slightly, does one slow soft blink, its cheeks warm a little, then it returns to the starting pose. Very subtle and tender. 1.6 seconds.

### V3: Curl up to sleep (the signature transition)
**Duration:** 3.0 s (72 frames) · **Start:** R1 · **End:** S1 · **Where it plays:** when a sleep timer starts, and when Night Calm begins while the app is open.

| Time | Frames | Action |
|---|---|---|
| 0.00–0.60 s | 0–14 | The eyes close slowly (half, then closed). A tiny settle of the shoulders. |
| 0.60–2.40 s | 14–58 | The hedgehog leans forward and rolls gently into a ball: the head tucks in, spines wrap around, paws hold the belly. Smooth and soft, like sinking into a pillow. |
| 2.40–3.00 s | 58–72 | One slow settling breath; end exactly on S1. |

> Prompt: *[style lock]* The sitting hedgehog slowly closes its eyes and gently curls up into a round sleeping ball, tucking its face in and wrapping its spines around itself, then takes one slow settling breath. Ends exactly on the curled sleeping pose. Very slow and peaceful. 3.0 seconds.

### V4: Wake up
**Duration:** 2.4 s (58 frames) · **Start:** S1 · **End:** R1 · **Where it plays:** when a sleep timer is stopped during the day.

| Time | Frames | Action |
|---|---|---|
| 0.00–0.40 s | 0–10 | A small stir inside the ball. |
| 0.40–1.90 s | 10–46 | Uncurls and sits up; eyes still closed. |
| 1.90–2.40 s | 46–58 | The eyes open slowly to half-lidded; end exactly on R1. |

> Prompt: *[style lock]* The curled sleeping hedgehog stirs, slowly uncurls and sits up, then softly opens its sleepy eyes. Ends exactly on the sitting pose. Calm, no stretching or yawning. 2.4 seconds.

### V5: Reader glance (loop)
**Duration:** 3.0 s (72 frames) · **Start/end:** P1 · **Where it plays:** empty Nauka states and waits longer than 2 s. It loops, with pauses added in code.

| Time | Frames | Action |
|---|---|---|
| 0.00–0.80 s | 0–19 | Eyes read along the page from left to right. |
| 0.80–1.30 s | 19–31 | A small slow blink. |
| 1.30–2.40 s | 31–58 | Eyes look up briefly toward the viewer, warmly, then back down. |
| 2.40–3.00 s | 58–72 | Settle; end exactly on P1. |

> Prompt: *[style lock]* The hedgehog holding a small open blank book reads quietly: its eyes move across the page, it blinks slowly, glances up warmly at the viewer, then back down to the book. The book does not move, and the pages are blank. 3.0 seconds, loopable.

### V6: Quiet shelter
**Duration:** 2.4 s (58 frames) · **Start/end:** P2 · **Where it plays:** privacy and backup screens, empty states and gentle error messages.

| Time | Frames | Action |
|---|---|---|
| 0.00–1.00 s | 0–24 | Hugs the leaf a little closer; shoulders rise slightly (a slow in-breath). |
| 1.00–1.40 s | 24–34 | One slow, reassuring blink. |
| 1.40–2.40 s | 34–58 | Shoulders relax; end exactly on P2. |

> Prompt: *[style lock]* The hedgehog hugging a small sage-green leaf takes one slow calm breath, holding the leaf a little closer, blinks slowly and reassuringly, then relaxes. Ends exactly on the starting pose. 2.4 seconds.

**Not needed as video** (the app animates these from the Part 2 stills): idle breathing, blinking, ear twitches, the tap ear-wiggle, the sleeping breath and the floating dots.

---

## Part 4: App icon

| ID | What to make |
|---|---|
| **I1 Light** | 1024 × 1024 px, a square that **fills the whole canvas** (no rounded corners, no border, no shadow, no gloss, no text). Background: flat warm cream `#FFF7EE`, which may have a barely visible paper texture. Subject: the **curled sleeping hedgehog (S1 look)**, centred, about **62% of the icon width**, with the face clearly readable. Optional: one tiny soft butter-yellow crescent moon (`#F7EED4` to `#EED9A0`) above and to the right, small. It must read clearly at 60 px and even at 29 px. |
| **I2 Dark** | Same composition on a flat `#101413` background. The hedgehog is dimmed and warmer, as in moonlight; no white halo. |
| **I3 Tinted** | Same composition as a **greyscale** image on a transparent or black background, with strong light/dark separation (iOS recolours it). |

---

## Part 5: Quality checklist (reject and regenerate if any fail)

1. Same character in every asset: proportions, face, spine shapes, colours and outline.
2. Background is pure flat `#FF00FF` everywhere, with no gradient, shadow or noise.
3. The camera never moves; scale and floor line are identical in every asset.
4. Clip start and end frames match their still (flip between them: nothing should jump).
5. No texture shimmer or boiling, no morphing, no extra or missing body parts.
6. Calm motion only: no bouncing, shaking, fast moves or overshoot wobble.
7. No text, letters, numbers or logos; book pages are blank.
8. Not a baby, gender-neutral, no medical or gendered props.
9. Expressions are kind and calm, never sad, scared, angry or guilt-inducing.
10. The silhouette is readable at 48 × 48 px.

### Delivery
- **Stills:** PNG, 2048 × 2048, named by ID: `R1.png` … `R8.png`, `S1.png`, `S2.png`, `P1.png`, `P2.png`, and optionally `S1_night.png`.
- **Clips:** `.mov` or `.mp4` at 24 fps, named `V1_wave`, `V2_witness`, `V3_curl`, `V4_wake`, `V5_reader`, `V6_shelter`.
- **Icon:** `I1_light.png`, `I2_dark.png`, `I3_tinted.png`.
- Send them in the chat with the design team. We handle cut-out, night grade, frame conversion, layering, sizes and memory budgets.

**Priority if time is short:** R1, R3, S1, V3, then R2, R4, R5, R6, R7, then V1, V2, then I1–I3, then P1, P2, V5, V6, V4.
