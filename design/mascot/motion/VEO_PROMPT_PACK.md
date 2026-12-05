# Living hedgehog: Google Veo / Flow prompt pack (FD #28)

**For:** the Product Owner, working on an iPhone or iPad in Google Flow (Veo 3.1 for video, Flow's image tool for stills).
**Why so little:** the always-on life (breathing, blinks, ears, weight shifts, reactions) is done in code ([spec](../../../docs/design/2026-12-05-living-hedgehog-motion-spec.md)). AI only makes what code cannot fake well: **3 new stills** and **2 short clips**. Founder choice at checkpoint 3: *3 stills + 2 clips*.
**Rules:** every image and clip obeys Part 1 of the [Build #1 art brief](../2026-11-29-build1-art-and-animation-brief.md) (style lock, flat `#FF00FF` magenta, locked camera, warm light from the upper left, no text, not a baby, gender-neutral). This pack repeats what you need, so you can work from this page alone.

## 0. Your checklist (in this order)

| # | Make | Tool | Attach | Takes | Name the one you keep |
|---|---|---|---|---|---|
| 1 | **N1** blanket cuddle still | Flow image (edit) | `R1_plate_16x9.jpg` | 4 | `N1.png` |
| 2 | **N2** heart hold still | Flow image (edit) | `R1_plate_16x9.jpg` | 4 | `N2.png` |
| 3 | **N3** tiny heart | Flow image | none | 4 | `N3.png` |
| 4 | **K2** wake and stretch clip | Flow · Frames to Video | first `S1_plate_16x9.jpg`, last `R1_plate_16x9.jpg` | 4 (one ×4 batch) | `K2_wake_stretch_take1.mp4`, `…take2.mp4` |
| 5 | **K3** snuggle into the blanket clip | Flow · Frames to Video | first `R1_plate_16x9.jpg`, last your `N1.png` | 4 (one ×4 batch) | `K3_cuddle_take1.mp4`, `…take2.mp4` |
| — | *Optional:* head plate **PH**, spine plate **PS** | Flow image (edit) | `R1_plate_16x9.jpg` | 2 each | `PH.png`, `PS.png` |

**Getting the frame plates onto your phone:** open [`R1_plate_16x9.jpg`](frames/R1_plate_16x9.jpg) and [`S1_plate_16x9.jpg`](frames/S1_plate_16x9.jpg) on github.com (folder `design/mascot/motion/frames/`), tap **Download** (or press and hold the picture → **Save to Photos**). They are the approved hedgehog, unchanged, centred on a 16:9 magenta field at exactly the size the app expects.

**Flow settings for every video:** Veo 3.1 (Quality if you have the credits, Fast for a first try) · **Frames to Video** · landscape **16:9** · **4 outputs** · 8 seconds (Flow's length; we retime it, see below). Veo may add sound; it does not matter, we drop it.

**Why the prompts describe 8 slow seconds:** Flow clips are about 8 s long. We ask for the action spread evenly over the whole 8 s, then speed it up to the target length (K2 → 3.0 s, K3 → 2.0 s). Slow, even action survives the speed-up; a fast action with a long pause does not.

## 1. Style lock (paste at the start of every prompt)

> Warm storybook gouache illustration on matte watercolour paper, soft hand-painted brush edges with a loose dark brown-grey outline. A small round hedgehog, three-quarter view facing right: warm cream face and body, darker cream muzzle, round terracotta belly patch, soft leaf-shaped spines in muted sage green and slate blue, small rounded ears with peach inner ear, small dark half-lidded sleepy eyes, faint rosy cheeks, small dark nose. Calm, cozy, gentle bedside companion, gender-neutral, not a baby. Flat solid magenta #FF00FF background edge to edge, no floor, no shadow, no gradient. Locked camera. No text, no logos.

**Motion lock (add to every video prompt):**

> Locked camera: no zoom, pan, tilt or shake. Even warm light from the upper left that never changes. The feet and seat stay planted on the same spot. The gouache texture and brush strokes stay locked to the body and do not shimmer or repaint; the number and shape of the spines stay the same. Every movement starts and ends softly; slow and calm, never bouncy. The ears follow the head a moment later. No sound needed.

**Negative list (add as the last sentence: "Avoid: …"):**

> Avoid: camera movement, zoom, lighting change, flicker, glow, extra or missing paws, ears or eyes, morphing or melting spines, changing proportions, texture boiling, sliding feet, fast or bouncy motion, open mouth with teeth, text, letters, logos, watermark, floor, cast shadow, background gradient, pink or blue gender colours, bottles, pacifiers, diapers, medicine, clothing.

## 2. Stills

All three are **edits** of the attached R1 plate (except N3), so the hedgehog keeps its exact size and place. In Flow's image tool: attach `R1_plate_16x9.jpg`, paste the prompt, generate 4, keep the best. The output stays 16:9; that is fine (the pipeline maps it back onto the rig).

### N1 · Blanket cuddle (feeding pose: feeding widget, end of K3)

Where it shows: the widget while a feed is in progress (both parents' widgets), and the last frame of K3 in the app. Decision `M8`: a cozy cuddle, content half-closed eyes, **no food, bottles or baby items**.

> *[style lock]* Edit this image. Keep the hedgehog's position, size, body, head, ears, face, spines and the flat magenta background exactly as they are. Change only this: the hedgehog now hugs a small, soft, folded lap blanket against its terracotta belly with both front paws, and its eyes are softly half-closed and content, with a tiny calm smile. The blanket is a small square of soft knitted cloth in warm butter-cream (#F2DFC0) with a gentle peach edge (#E9C3A6), folded once, about as wide as the belly, with a loose dark brown-grey outline like the rest of the painting. Feet stay exactly where they are. *[negative list]*

Pick the take where: the head, ears and spines did not move; the blanket sits on the belly and does not cover the feet; the eyes read as content, not sad or asleep; the blanket is clearly cloth (not a pillow, not a bag).

### N2 · Heart hold (hug received: widget)

Where it shows: the widget when your partner sends a hug (Zajedno D4: the warmth comes from the person, the hedgehog shows it).

> *[style lock]* Edit this image. Keep the hedgehog's position, size, body, head, ears, spines and the flat magenta background exactly as they are. Change only this: the hedgehog holds one small soft painted heart against its chest with both front paws, its eyes are soft upturned crescents like a quiet smile, and its cheeks are a little rosier. The heart is terracotta (#C9785A) with a slightly darker edge and the same loose dark brown-grey outline, about the size of the hedgehog's face, matte gouache, not shiny, no sparkle. *[negative list]*

Pick the take where: the heart is held, not floating; it is calm and small (no glow, no sparkle); the face is the same hedgehog.

### N3 · Tiny heart (the heart that rises in the self-hug reaction, H2)

> *[style lock — use only the first sentence]* One single small soft painted heart, centred, about 40% of the frame height: terracotta (#C9785A) with a slightly darker edge, a loose dark brown-grey outline closed all the way round, matte gouache paper texture. Nothing else in the picture. Flat solid magenta #FF00FF background, no shadow, no glow, no sparkle, no text.

Square output is ideal; any shape works (the pipeline trims it). Pick the softest, most hand-painted one.

### Optional · PH head plate and PS spine plate (only if the code warp feels flat later)

Not needed for the first wave (founder choice: *warp now, layers optional*). They would let the head and the spine coat move as real separate layers.

- **PH:** *[style lock]* Edit this image. Show only the hedgehog's head (face, ears and the spines on top of the head, down to the neck) exactly as it is now, in exactly the same place; replace everything else with flat magenta. Extend the bottom of the neck about 4% further down so it can tilt without a gap. *[negative list]*
- **PS:** *[style lock]* Edit this image. Show only the hedgehog's spiky coat of sage and slate spines exactly as it is now, in exactly the same place; replace the face, ears, belly, paws and feet with flat magenta. Where the face and body were, continue the inner edge of the coat in a soft painted way. *[negative list]*

## 3. Clips

### K2 · Wake and stretch (replaces today's wake clip)

- **Purpose:** the hedgehog wakes when a sleep timer is stopped **in the day**. It replaces today's wake clip (it tips backward in the middle). Day only: at night the app keeps today's quiet crossfade from sleeping to sitting (a stretch at 3 a.m. is too much).
- **First frame:** `S1_plate_16x9.jpg` (curled ball) · **Last frame:** `R1_plate_16x9.jpg` (sitting).
- **Final length in the app:** 3.0 s (37 frames at 12 fps). Flow length: 8 s.

| App time | Flow time | Action |
|---|---|---|
| 0.0–0.5 s | 0.0–1.3 s | A small stir inside the ball: the spines rise and settle once, like a deep breath. |
| 0.5–1.7 s | 1.3–4.5 s | Slowly uncurls and sits up, eyes still closed; the head comes up last. |
| 1.7–2.4 s | 4.5–6.4 s | One small, soft stretch: both front paws rise a little in front of the chest and the back arches gently, eyes still closed, mouth closed. |
| 2.4–3.0 s | 6.4–8.0 s | Paws settle back on the belly, the eyes open slowly to half-lidded, and it lands exactly on the sitting pose. |

> *[style lock]* The curled-up sleeping hedgehog wakes up slowly over the whole clip: first a small stir inside the ball, then it gently uncurls and sits up with its eyes still closed, then one small soft stretch with both front paws rising a little in front of its chest and its back arching gently, mouth closed, then its paws settle back on its belly and its sleepy eyes open slowly to half-lidded. It ends exactly in the sitting pose of the last frame. Spread the action evenly over the full eight seconds, unhurried and calm. *[motion lock]* *[negative list]*

### K3 · Snuggle into the blanket (feed started, in the app)

- **Purpose:** plays once on the Home hedgehog when a feed is started in the app, then the hedgehog stays in the N1 cuddle pose while the feed runs (no other loop on that screen). **Day only:** at night the app crossfades softly to N1 instead, so no night version is needed.
- **First frame:** `R1_plate_16x9.jpg` (sitting) · **Last frame:** your **`N1.png`** (blanket cuddle).
- **Final length in the app:** 2.0 s (25 frames at 12 fps). Flow length: 8 s.

| App time | Flow time | Action |
|---|---|---|
| 0.0–0.4 s | 0.0–1.6 s | The eyes soften toward half-closed; a small settle of the shoulders. |
| 0.4–1.4 s | 1.6–5.6 s | A small folded blanket slides gently into view from the lower edge of the frame, and the paws gather it softly against the belly. |
| 1.4–2.0 s | 5.6–8.0 s | It hugs the blanket a little closer, one slow content breath, and lands exactly on the cuddle pose. |

> *[style lock]* The sitting hedgehog gets cozy over the whole clip: its eyes soften to half-closed, a small soft folded butter-cream blanket slides gently into view from the lower edge of the frame and it gathers the blanket against its terracotta belly with both paws, hugs it a little closer and takes one slow content breath. It ends exactly in the cuddle pose of the last frame. Spread the action evenly over the full eight seconds, unhurried and calm. *[motion lock]* *[negative list]*

### Choosing the best take (on your phone)

Play each take two or three times and reject any that fail one of these:

1. The first and last moments look **exactly** like the attached pictures (no jump in size or position).
2. The hedgehog stays the same character the whole time (face, ears, spine shapes, colours).
3. Nothing shimmers, melts, boils or slides; the feet stay put.
4. Calm and slow, never bouncy; no open mouth with teeth.
5. The background stays flat magenta to the edges, with no shadow or glow.
6. It feels warm and alive, not mechanical.

Send your **best two** of each clip (name your favourite `_take1`). The pipeline also scores every take (start/end match, flicker, fringes) and tells us if your favourite has a hidden problem.

## 4. Sending the results back (iPhone / iPad only)

- **Easiest:** attach the pictures and clips in the Claude chat for the art session.
- **If the chat will not take a video:** on github.com open `kljajic-luka/MaliRitam` → folder `design/mascot/incoming` → **Add file → Upload files** → choose the files → under *Commit changes* pick **Create a new branch** and name it **`art/motion-raw`** → **Propose changes**. You do not need to open a pull request; the art session picks the files up from that branch.
- Keep the names from the checklist (`N1.png`, `N2.png`, `N3.png`, `K2_wake_stretch_take1.mp4`, …). Uploads up to 25 MB per file work on the website.

## 5. What happens next (no action from you)

The art session runs [`scripts/mascot/process_motion_clips.py`](../../../scripts/mascot/process_motion_clips.py): magenta key and despill, fit to the rig, retime to 12 fps, start/end match and flicker checks, fringe check on the night background, night grade, HEIC export, widget stills, manifest and budget report (12 MB cap, `FD #28`). A take that fails a check comes back to you with the reason, for that item only.
