# Build1 raw hedgehog art (incoming)

Raw hedgehog art for Mali Ritam Build #1, in `design/mascot/incoming/build1/` on branch `art/build1-raw`. These have **not** been cut out, night-graded, frame-converted, or accepted as production assets. Filenames follow the brief's Delivery section (Part 5).

This folder has four drops:

1. **First drop** (commits `bc5baa76` stills/icons, `caa69507` videos) — 16 Gemini outputs from 29 Nov 2026. Five stills were never generated. QC against those files is kept below where they are still on the branch (R2, R8, I1, I3, and videos V1, V2, V5, V6).
2. **Redo drop** (commit `e724f8c9`) — stills regenerated in Gemini on a **second account**, then converted JPEG → PNG. Files: `R1`, `R3`, `R5`, `S1`, `S2`, `P1`, `P2`, `I2_dark`. Gemini's own `R6`/`R7` were bad full-body copies of R1 and were **discarded**. `R6.png` and `R7.png` were **cut from the new R1 in post**, with a ~30 px painted base extended into the head, on flat `#FF00FF`. Videos were not redone in that commit.
3. **Grok video retry** (commit `d4044fd3`) — Luka approved new Grok generations of `V3_curl` and `V4_wake`, which were then post-processed on the box: audio and cover-art stripped, trimmed to the brief durations (V3 3.0 s / 72 frames, V4 2.4 s / 58 frames, which also cuts a 2.67 s background-colour pop on V4), upscaled 960×960 → 1080×1080 (Lanczos), and the hot-pink field remapped to `#FF00FF` with a soft distance key that protects the belly, cheeks and outline. Encoded silent H.264, 24 fps, full-range yuv420p, CRF 17, `+faststart`. V1, V2, V5 and V6 are still the failing first-drop clips.
4. **Stills cleanup** (this commit) — two clean post-edits, visually verified, and nothing else. `P1.png`: the four ruled lines on the sage-green left page were inpainted and lightly re-grained to match the surrounding gouache; the book outline, gutter, paws and the rest of the still are unchanged. `R4.png`: the first-drop R4 was rejected for the living rig (head turned toward profile, eyes and nose would not register to R1). It is replaced by an edit of `R1.png` that changes only the eye sockets: the open pupils were filled, and happy-crescent strokes taken from the accepted R3 sleep eyes (vertically flipped, the right one slightly scaled and rotated) were placed at R1's eye centres. Everything outside the eye sockets is pixel-identical to R1, including the existing cheeks. `P2.png` and `R8.png` were inspected and left unchanged (no scale, fringe, or missing-art defect; they were only deferred, not rejected).

**Do not treat this drop as production-ready.** The new sitting stills are a much stronger, scale-locked family, but most of them are still not a pixel-locked rig (R4 now is an eye-only edit of R1). S2 is not a 2% inhale, and the icons are 2048×2048 rather than 1024×1024. V3 and V4 now meet the technical brief (square 1080, silent, magenta, exact durations) but are a Grok "cousin" of R1/S1 rather than a pixel-locked animation of those stills — Session R6 should crossfade the first and last frames slightly into R1/S1. V1, V2, V5 and V6 still fail.

## Filenames

Brief Delivery names, used exactly. Stills are PNG 2048×2048. No file is over GitHub's 25 MB limit.

| Brief name | Source | Notes |
|---|---|---|
| `R1.png` | Redo JPEG, second Gemini account | Converted JPEG → PNG; near-magenta snapped to exact `#FF00FF`. 2048×2048. Replaces the rejected first-drop R1. |
| `R2.png` | First drop | Unchanged. 2048×2048 PNG. Eyes half-closed. Same 72/88 scale family as the new R1, not a pixel edit of it. |
| `R3.png` | Redo JPEG, second Gemini account | New. Eyes closed. Converted + magenta snap. |
| `R4.png` | **Post-edit of the new R1** (this commit) | Replaces the rejected first-drop R4 (head turned, would not register as a rig eye patch). Happy crescents only; the rest of the frame is pixel-identical to R1. Corners remain exact `#FF00FF`. 2048×2048. |
| `R5.png` | Redo JPEG, second Gemini account | New. Clean plate, no ears. Converted + magenta snap. |
| `R6.png` | **Post-cut from the new R1** | Viewer's-left ear alone, in R1 position, ~30 px stem into the head, flat `#FF00FF`. Not a Gemini generation. |
| `R7.png` | **Post-cut from the new R1** | Viewer's-right ear alone, same treatment. Replaces the rejected first-drop R7 (wrong ear, wrong placement, too large). |
| `R8.png` | First drop | Unchanged. Paw-wave rest pose. Same scale family as the new R1, not a pixel edit of it. |
| `S1.png` | Redo JPEG, second Gemini account | Converted + magenta snap. Replaces first-drop S1. |
| `S2.png` | Redo JPEG, second Gemini account | New. Intended as a 2% deeper breath of S1; see QC — it is nearly a duplicate, not 2% taller. |
| `P1.png` | Redo JPEG, second Gemini account, **lines cleaned** (this commit) | Reader pose. The four ruled lines on the sage left page were inpainted out; everything else is unchanged. Corners remain exact `#FF00FF`. |
| `P2.png` | Redo JPEG, second Gemini account | Converted + magenta snap. Replaces first-drop P2 (which was undersized). |
| `I1_light.png` | First drop | Unchanged. Brief asks 1024×1024; file is 2048×2048. |
| `I2_dark.png` | Redo JPEG, second Gemini account | Converted JPEG → PNG, colours left as generated. 2048×2048, not 1024×1024. Composition now matches I1 much more closely than the first I2. |
| `I3_tinted.png` | First drop | Unchanged. 2048×2048, not 1024×1024. |
| `V1_wave.mp4`, `V2_witness.mp4`, `V5_reader.mp4`, `V6_shelter.mp4` | First drop | **Unchanged, still failing QC.** 1280×720, 24 fps, 10.0 s, H.264 + AAC, dusty-rose background. Pending a redo. |
| `V3_curl.mp4` | Approved Grok retry, post-processed | **Replaces first-drop V3.** 1080×1080, 24 fps, 3.00 s (72 frames), silent H.264 (full-range yuv420p, CRF 17). Background snapped to `#FF00FF` (decodes as `#FF00FE`, ±1 from 4:2:0). Starts sitting, curls, and stays curled. First/last are the same Grok cousin as the stills, not pixel-identical to R1/S1 — crossfade in R6. |
| `V4_wake.mp4` | Approved Grok retry, post-processed | **Replaces first-drop V4.** 1080×1080, 24 fps, 2.42 s (58 frames @ 24 fps; the brief's 2.4 s is not an integer frame count). Silent H.264, same key and encode as V3. The 2.67 s background-colour pop was cut by the trim. Starts curled, uncurls, ends sitting. A brief backward tip remains at ~1.75 s (improved vs the first Grok pass, which rolled onto its back). First/last ≠ S1/R1 — crossfade in R6. |

## The 10-point checklist (brief Part 5)

1. Same character in every asset: proportions, face, spine shapes, colours and outline.
2. Background is pure flat `#FF00FF` everywhere, with no gradient, shadow or noise. *(Icons have their own specified backgrounds; scored against those, not magenta.)*
3. The camera never moves; scale and floor line are identical in every asset. (Sitting hedgehog ~72% of frame height, floor at 88%.)
4. Clip start and end frames match their still (flip between them: nothing should jump).
5. No texture shimmer or boiling, no morphing, no extra or missing body parts.
6. Calm motion only: no bouncing, shaking, fast moves or overshoot wobble.
7. No text, letters, numbers or logos; book pages are blank.
8. Not a baby, gender-neutral, no medical or gendered props.
9. Expressions are kind and calm, never sad, scared, angry or guilt-inducing.
10. The silhouette is readable at 48 × 48 px.

Legend: **P** pass · **F** fail · **~** partial / close · **—** not applicable

### Redo stills and post-cut ears (commit `e724f8c9`)

| File | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | Verdict |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|
| R1.png | P | P | P | — | P | — | P | P | P | P | **Accept as rig master** of this family. Clean `#FF00FF` (JPEG noise snapped in post), no blotch, height 72.0%, floor 88.0%, centred. Kind half-lidded eyes, closed outline, readable at 48 px. Sibling stills are the same character but not pixel-locked edits of this file. |
| R3.png | ~ | P | P | — | P | — | P | P | P | P | **Strong blink still.** Gentle downward closed-eye curves. Same 72.0% / 88.0% lock as R1. Not a pixel edit of R1 (spine/texture drift); change is not limited to the eye area. |
| R5.png | ~ | P | P | — | P | — | P | P | P | P | **Strong clean-plate still.** Both ears removed; head fur and spines painted through naturally. Same 72.0% / 88.0% lock. Not a pixel edit of R1. |
| R6.png | P | P | P | — | ~ | — | P | P | — | ~ | **Usable left-ear layer.** Cut from the new R1 in post, in R1's position, with a ~30 px cream stem into the head so it can rotate without a gap. Stem edges are hard post-cuts (not a generated island). A little spine colour remains at the join. Tiny at 48 px, as expected for an ear sprite. |
| R7.png | P | P | P | — | ~ | — | P | P | — | ~ | **Usable right-ear layer.** Same post-cut method as R6. Outer outline is clean; the attachment edge is slightly stepped; the stem includes a short piece of the cheek outline. |
| S1.png | ~ | P | ~ | — | P | — | P | P | P | P | **Strong sleeping ball.** No Z's or dots. Magenta snapped clean. Height 74.6%, floor 89.1% — close, a little large vs the 72/88 sitting rule (a curled ball can reasonably sit taller). Same storybook family as R1, face/spines drift a little. |
| S2.png | ~ | P | ~ | — | ~ | — | P | P | P | P | **Near-duplicate of S1, not the stated 2% deeper-breath edit.** Height 74.5% / floor 89.1% — the top is 1 px *lower* than S1, not 2% taller. Slight texture drift only. The brief marks S2 as optional (S1 can be warped in code). Keep as a spare; do not treat as an inhale frame. |
| P1.png | ~ | P | P | — | P | — | P | P | P | P | **Strong reader pose, lines cleaned.** Sitting like R1, 72.0% / 88.1%, eyes down at a small sage-green book. The four ruled lines on the left page were inpainted and re-grained to the surrounding gouache; pages are now blank (no letters, logos, or rules). Book outline, gutter and paws untouched. |
| P2.png | ~ | P | P | — | P | — | P | P | P | P | **Strong shelter pose.** One sage-green leaf held to the belly, calm half-lidded face. 72.0% / 88.0% — a clear fix over the first-drop P2 (64.6% / 82.3%). Same family as R1, not a pixel edit. |
| I2_dark.png | ~ | ~ | ~ | — | P | — | P | P | P | P | **Clear composition improvement** over the first I2: it now matches I1's sleeping-ball + crescent-moon layout (subject ~64.6% of width, same as I1). Dimmer, warmer moonlight, no white halo. Background is ~`#131716` and slightly noisy, not the specified flat `#101413`. Canvas is 2048×2048, not 1024×1024. Readable at 48 px; mushier at 29 px. |

| R4.png | P | P | P | — | P | — | P | P | P | P | **Happy-eyes plate, now a pixel edit of R1.** Replaces the first-drop R4 (head was turned toward profile; the intake script rejected it as a rig eye patch). Open pupils were filled; happy crescents (flipped from accepted R3 sleep strokes) sit at R1's eye centres. The rest of R1 is pixel-identical, including the original cheeks. Same 72/88 lock as R1. |

### First-drop stills and icons still on the branch (unchanged files)

| File | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | Verdict |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|
| R2.png | ~ | P | P | — | P | — | P | P | P | P | Strong half-closed-eyes still. Pure-ish `#FF00FF`, height 71.9%, floor 88%. Same character family and scale as the new R1, not a pixel edit of it. |
| R8.png | ~ | P | P | — | P | — | P | P | P | P | Raised viewer's-right paw, 72.0% / 88.0%. Good wave-rest still, same family, not a pixel edit of R1. |
| I1_light.png | ~ | ~ | ~ | — | P | — | P | P | P | P | Cream icon of the sleeping ball + tiny crescent moon, no text. Bg ~`#FCF5EA` vs specified `#FFF7EE`. Subject ~65% of width (spec 62%). 2048² not 1024². Readable at 48 px and still reads at 29 px. |
| I3_tinted.png | ~ | P | ~ | — | P | — | P | P | P | P | Greyscale on near-black `#000000`, composition closer to I1. Residual chroma is tiny. Readable at 48 px. 2048² not 1024². |

### Videos — approved Grok retries, post-processed (commit `d4044fd3`)

| File | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | Verdict |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|
| V3_curl.mp4 | ~ | P | ~ | ~ | ~ | P | P | P | P | P | **Accepted (Luka-approved Grok retry, post-processed).** 1080×1080, 24 fps, 3.00 s, silent. Flat magenta field (decodes as `#FF00FE`, ±1 from 4:2:0 chroma; corners are uniform). Sits, curls, and stays curled. Camera locked; sit height ~70.8%, floor ~83.5% vs the 72/88 stills. First/last are a kind Grok cousin of R1/S1, not pixel-identical — crossfade slightly into the stills in Session R6. Mild spine-texture crawl. Belly, cheeks and outline were not eaten by the key. |
| V4_wake.mp4 | ~ | P | ~ | ~ | ~ | ~ | P | P | P | P | **Accepted (Luka-approved Grok retry, post-processed).** 1080×1080, 24 fps, 2.42 s (58 frames; the 2.67 s bg pop is gone). Silent, same magenta snap as V3. Starts curled, uncurls, ends sitting. Improved vs the first Grok pass (no full belly-up roll) but a brief backward tip remains at ~1.75 s. First/last ≠ S1/R1 — crossfade in R6. Same 70.8%/83.5% scale and locked camera. |

### Videos still on the branch from the first drop (unchanged, still failing)

| File | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | Verdict |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|
| V1_wave.mp4 | F | F | F | F | ~ | P | P | P | P | P | Dusty rose bg (~`#E5649C`), not `#FF00FF`. 1280×720 16:9, not 1080×1080 (and not the 1920×1080 + magenta-sides fallback). 10.0 s, not 2.2 s: the wave happens in the first ~2 s, then ~8 s of idle. Start/end are similar to each other (gray SSIM 0.96) but do not match R1, and the outline shimmers in a first-vs-last flip. Motion itself is calm, with a visible raised-paw wave. Has audio. |
| V2_witness.mp4 | F | F | F | F | ~ | P | P | P | P | P | Same wrong bg (~`#E072A8`) and 1280×720 / 10 s vs 1.6 s. Action is very subtle; a small nod/blink is hard to confirm. Start/end similar (SSIM 0.90) but not identical, and they do not match R1. Has audio. |
| V5_reader.mp4 | F | F | F | F | ~ | P | P | P | P | P | Holds a book; pages are blank (no text). Dusty rose bg (~`#D963A3`), 1280×720, 10 s vs 3.0 s. Character is too large (height ~84%, floor ~92%). First and last are close (SSIM 0.95) but the last frame is sleepier, so it is not a clean loop, and they do not match the new P1. Faint sparkles in some frames. Has audio. |
| V6_shelter.mp4 | F | F | F | F | ~ | P | P | P | P | P | Holds the sage leaf throughout. Dusty rose bg (~`#DD6799`), 1280×720, 10 s vs 2.4 s. First vs last SSIM 0.81 — not a tight loop, and they do not match the new P2. Has audio. |

## Cross-cutting technical notes

- **Same character (point 1):** The redo sitting stills (R1, R3, R5, P1, P2) plus first-drop R2 and R8 are one loose storybook family at the same 72/88 lock. Apart from R4 (now an eye-only edit of R1) and the post-cut R6/R7, they were not made as pixel edits of R1, so faces, spines and outlines drift and cannot be layered as a living rig without an alignment / patch pass (Session R4's `process_build1_art.py`). S1/S2 and the icons are the sleeping-ball variant of the same family. The approved Grok V3/V4 clips are a close cousin of that family (sleepier eyes, a rounder muzzle) and should be aligned or crossfaded to R1/S1 rather than used as a pixel-locked rig. V1, V2, V5 and V6 remain a looser first-drop family.
- **Magenta (point 2):** Redo stills R1, R3, R5, S1, S2, P1, P2 and the post-cut R6/R7 have had near-magenta JPEG noise flood-filled / fleck-cleaned to exact `#FF00FF` in post, without eating the dark outline. A thin purple anti-aliased fringe remains on the outline (expected; mid-mix fringe is well beyond the snap tolerance and is the outline's own edge). First-drop R2 and R8 were already essentially pure `#FF00FF`. The new R4 inherits R1's exact `#FF00FF` field. V3 and V4 now have a flat magenta field, snapped in post with a soft distance key (belly, cheeks and outline protected); after H.264 4:2:0 the decoded corners read `#FF00FE` (1 unit off `#FF00FF` — use a 2-unit key tolerance). V1, V2, V5 and V6 are still a flat dusty rose/pink.
- **Scale lock (point 3):** Redo sitting stills all hit 72.0–72.1% height and 88.0–88.1% floor, centred, matching first-drop R2/R8 and the new R4 (which is R1's own silhouette). S1/S2 are 74.5–74.6% / 89.1%. V3 and V4 are now square 1080 with a locked camera; the sitting pose is ~70.8% height / ~83.5% floor (a little high vs 72/88). V1, V2, V5 and V6 are still 16:9 and not scale-locked to the stills.
- **R6 / R7:** Cut from the cleaned new R1, using the new R5 (no ears) as a difference guide, then a hand-checked stem. They sit in R1's ear positions. This is more reliable than asking Gemini to isolate an ear (the second account's R6/R7 were just copies of R1). Expect to tidy the stem edges in the Session R4 processing script.
- **Duration / audio:** V3 is 72 frames / 3.00 s and V4 is 58 frames / 2.42 s, both silent. V1, V2, V5 and V6 are still 240 frames at 24 fps (10.0 s) with a non-silent stereo AAC track.
- **Icons** are exempt from the magenta rule. All three are 2048×2048 rather than the brief's 1024×1024. I2 now shares I1's composition (the first I2 did not). I2's background was not recoloured in post.
- **Watermarks:** no Gemini/Veo logo or readable text was found in corners. P1's book pages are now blank (the ruled lines were inpainted out; they were never letters). First-drop V5 still has faint white sparkles in the pink field on some frames. Invisible SynthID may still be present.

## Notes for Session R4 (art intake) and R4b

The session plan on `main` (`docs/plans/2026-11-29-build1-premium-redesign-sessions.md`, section **R4: Art intake & processing**) expects brief Delivery names (`R1.png`, `V3_curl.mp4`, …), then a processing script that keys magenta, normalizes scale/floor, checks R-still alignment, extracts eye/ear patches, night-grades, and writes budgeted catalog assets.

What is in this folder vs that plan:

- **All brief still names are now present** (R1–R8, S1, S2, P1, P2) plus I1–I3 and V1–V6. Nothing required by the Delivery list is missing.
- **Stills are 2048×2048 PNG** as the brief asks. **Icons are 2048×2048, not 1024×1024.** Downscale in the processing script.
- **R-stills are not pixel-locked.** The script's alignment check should expect diffs outside the edited region, or align/patch before the living rig.
- **R6/R7 are already isolated ear sprites** (from R1, with a ~30 px stem). They still need fringe cleanup.
- **S2 is not a usable inhale frame**; warp S1 in code instead.
- **P1's ruled lines have been inpainted out.** The sage left page is now blank; re-run intake on this P1.
- **R4 is now an eye-only edit of R1** (happy crescents at R1's eye centres; the rest of the frame is pixel-identical to R1). The first-drop profile-turned R4 is gone. Re-run the rig eye-patch check; it should register the way R2/R3 did.
- **V3_curl and V4_wake are the approved, post-processed Grok retries:** 1080×1080, 24 fps, silent, `#FF00FF` field, 3.0 s / 2.4 s (58 frames). They can go through intake (magenta key with a 2-unit tolerance, scale/floor normalize). They are not pixel-identical to R1/S1 — **Session R6 should crossfade the first and last frames slightly into those stills.** V4 still has a brief backward tip at ~1.75 s; do not treat it as a geometry failure of the stills.
- **V1, V2, V5 and V6 still fail** (1280×720, 10 s, wrong background, audio) and should not be processed as final clips. R4b for those four should wait on a video redo.

## Suggested next step

- Session R4 can start on the stills and icons in this folder (batch 1), with the caveats above, and can take V3 and V4 through intake with a start/end crossfade noted for R6.
- V1, V2, V5 and V6 still need a new pass: square 1080×1080, true magenta, exact durations, start/end frames taken from the accepted stills, no audio.
