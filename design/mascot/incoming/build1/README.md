# Build1 raw hedgehog art (incoming)

Raw Gemini generations for Mali Ritam Build #1, uploaded to `design/mascot/incoming/build1/` on branch `art/build1-raw`. These have **not** been cut out, night-graded, frame-converted, or accepted. Filenames follow the brief's Delivery section (Part 5).

Source: 21 prompts submitted 29 Nov 2026 from the share chat "Mali Ritam Hedgehog Animation Brief". 16 outputs came back; 5 never generated (account image limit). QC is against the brief's 10-point list in Part 5, plus the Part 1 technical specs (size, duration, fps, floor line).

**Do not treat this drop as production-ready.** Most clips fail the magenta-background and duration rules, and the stills are not a pixel-locked rig.

## Filenames

Brief Delivery names, used exactly:

| Brief name | Prompt code | Source file | Notes |
|---|---|---|---|
| `R1.png` | R1 idle master | `R1_idle_master.jpeg` | Converted JPEG → PNG. Original is lossy (yuvj420p). 2048×2048. |
| `R2.png` | R2 blink half-closed | `R2_blink_half_closed.png` | 2048×2048 PNG |
| `R4.png` | R4 happy eyes | `R4_happy_eyes.png` | 2048×2048 PNG |
| `R7.png` | R7 right ear alone | `R7_right_ear_alone.png` | 2048×2048 PNG |
| `R8.png` | R8 wave rest pose | `R8_wave_rest_pose.png` | 2048×2048 PNG |
| `S1.png` | S1 sleeping ball | `S1_sleeping_ball.png` | 2048×2048 PNG |
| `P2.png` | P2 shelter pose | `P2_shelter_pose.png` | 2048×2048 PNG |
| `I1_light.png` | I1 icon light | `I1_icon_light.png` | Brief/prompt asks 1024×1024; file is 2048×2048 |
| `I2_dark.png` | I2 icon dark | `I2_icon_dark.png` | Same: 2048×2048, not 1024×1024 |
| `I3_tinted.png` | I3 icon tinted | `I3_icon_tinted.png` | Same: 2048×2048, not 1024×1024 |
| `V1_wave.mp4` | V1 wave welcome | `V1_wave_welcome.mp4` | 1280×720, 24 fps, 10.0 s, H.264 + AAC. Brief: 1080×1080, 2.2 s |
| `V2_witness.mp4` | V2 idle affectionate nod | `V2_idle_affectionate_nod.mp4` | Same tech. Brief: 1080×1080, 1.6 s |
| `V3_curl.mp4` | V3 curl up to sleep | `V3_curl_up_to_sleep.mp4` | Same tech. Brief: 1080×1080, 3.0 s, end on S1 |
| `V4_wake.mp4` | V4 wake up | `V4_wake_up.mp4` | Same tech. Brief: 1080×1080, 2.4 s, start S1 / end R1 |
| `V5_reader.mp4` | V5 reader glance loop | `V5_reader_glance_loop.mp4` | Same tech. Brief: 1080×1080, 3.0 s, loop on P1 |
| `V6_shelter.mp4` | V6 quiet shelter | `V6_quiet_shelter.mp4` | Same tech. Brief: 1080×1080, 2.4 s, loop on P2 |

No file was over GitHub's 25 MB limit (largest still ~5.3 MB, largest clip ~2.9 MB), so nothing was re-encoded or cropped.

## Missing (never generated — do not invent)

- `R3.png` — blink closed
- `R5.png` — clean plate, no ears
- `R6.png` — left ear alone
- `S2.png` — sleeping, deeper breath
- `P1.png` — reader pose (needed as the start/end still for V5)

These five were submitted on the rentoza9@gmail.com Gemini account and no chat was saved, most likely because that account hit its image limit (resets 30 Nov 2026).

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

| File | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | Verdict |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|
| R1.png | F | F | F | — | F | — | P | P | P | ~ | **Reject.** Dirty magenta (~#FD21FD, JPEG), large soft paint blotch in the lower left, character ~85% tall / floor ~94%, not aligned with the later stills. |
| R2.png | ~ | P | P | — | P | — | P | P | P | P | Strong still. Pure-ish #FF00FF (border mean #FF00FF ±2), height 71.9%, floor exactly 88%, centred. Not a pixel edit of this R1 (different drawing). |
| R4.png | ~ | P | P | — | P | — | P | P | P | P | Happy crescent eyes and slightly rosier cheeks, same scale as R2 (72.1% / 88.1%). Same family as R2, not a pixel edit of R1. |
| R7.png | F | P | F | — | F | — | P | P | — | ~ | Isolated ear is too large and anatomical, placed on the left (~30% cx, where the viewer's *left* ear would be), not a cut-out of the character's small right ear in R1 position with a 30 px stem. |
| R8.png | ~ | P | P | — | P | — | P | P | P | P | Raised viewer's-right paw, same scale as R2 (72.0% / 88.0%). Good wave-rest still, but not a pixel edit of R1. |
| S1.png | ~ | ~ | ~ | — | P | — | P | P | P | P | Lovely sleeping ball, no Z's or dots. Magenta slightly noisier (dist 5). Height 74.5%, floor 89% — close but not locked to the 72/88 sitting rule. Face/spines drift from R1 and slightly from R2. |
| P2.png | ~ | ~ | F | — | P | — | P | P | P | P | Correct sage-green leaf, calm face. Smaller in frame (64.6% / floor 82.3%). Magenta slightly noisier. Distinct drawing from R2. |
| I1_light.png | ~ | ~ | ~ | — | P | — | P | P | P | P | Cream icon of the sleeping ball + tiny crescent moon, no text. Bg ~#FCF5EA vs specified #FFF7EE. Subject ~65% of width (spec 62%). 2048² not 1024². Readable at 48 px and still reads at 29 px. |
| I2_dark.png | ~ | ~ | ~ | — | ~ | — | P | P | P | ~ | Night version, but **not the same composition as I1** (paws/face differ). Bg ~#141B17 vs specified #101413, and the field is not perfectly flat. Moon has a slight glow. Face still readable at 48 px, mushier at 29 px. |
| I3_tinted.png | ~ | P | ~ | — | P | — | P | P | P | P | Greyscale on near-black #000000, composition closer to I1. Residual chroma is tiny (max channel delta 13). Readable at 48 px. 2048² not 1024². |
| V1_wave.mp4 | F | F | F | F | ~ | P | P | P | P | P | Dusty rose bg (~#E5649C), not #FF00FF. 1280×720 16:9, not 1080×1080 (and not the 1920×1080 + magenta-sides fallback). 10.0 s, not 2.2 s: the wave happens in the first ~2 s, then ~8 s of idle. Start/end are similar to each other (gray SSIM 0.96) but do not match R1, and the outline shimmers in a first-vs-last flip. Motion itself is calm, with a visible raised-paw wave. |
| V2_witness.mp4 | F | F | F | F | ~ | P | P | P | P | P | Same wrong bg (~#E072A8) and 1280×720 / 10 s vs 1.6 s. Action is very subtle; a small nod/blink is hard to confirm. Start/end similar (SSIM 0.90) but not identical, and they do not match R1. Floor ~88.6%, height ~78%. |
| V3_curl.mp4 | F | F | F | F | F | P | P | P | P | P | **Wrong ending.** It curls into a ball around mid-clip, then uncurls and **ends sitting**, not on S1. Brief is a one-way 3.0 s transition. Dusty rose bg (~#DD589E), 10 s, 1280×720. White sparkles appear in the background in some mid/late frames. Start does not match R1; end does not match S1. |
| V4_wake.mp4 | F | F | F | F | ~ | P | P | P | P | P | Correct *direction* (sleeping ball → sit), but 10 s vs 2.4 s, with ~8 s of idle after the uncurl. Dusty rose bg (~#E152A6), 1280×720. Start/end correctly differ (SSIM 0.45) but do not match S1 / R1. |
| V5_reader.mp4 | F | F | F | F | ~ | P | P | P | P | P | Holds a book; pages are blank (no text). Dusty rose bg (~#D963A3), 1280×720, 10 s vs 3.0 s. Character is too large (height ~84%, floor ~92%). First and last are close (SSIM 0.95) but the last frame is sleepier, so it is not a clean loop, and P1 was never generated to match against. Faint sparkles in some frames. |
| V6_shelter.mp4 | F | F | F | F | ~ | P | P | P | P | P | Holds the sage leaf throughout. Dusty rose bg (~#DD6799), 1280×720, 10 s vs 2.4 s. First vs last SSIM 0.81 — not a tight loop, and they do not match P2. Floor ~89–90%. |

## Cross-cutting technical notes

- **Same character (point 1):** R2, R4, R8, S1, P2 and the icons are in one loose storybook family, but they were generated in parallel from the contact sheet, not as edits of R1, so faces, spines and outlines drift. This R1 is a different, slightly larger drawing. The six videos are another loose family (and do not match the stills). They cannot be layered as a living rig without a new, pixel-locked pass.
- **Magenta (point 2):** Only R2, R4, R8 are essentially pure `#FF00FF`. R7/S1/P2 are close with mild edge noise. R1 is a dirty ~#FD21FD plus a blotch. Every video is a flat dusty rose/pink (roughly #D9–#E5 / #52–#72 / #99–#A8) — unusable as a chroma key without a new grade, and magenta was specified specifically because the spines are green and blue.
- **Scale lock (point 3):** R2/R4/R8 hit the 72% / 88% rule almost exactly. The others do not. Videos keep a locked camera *within* each clip, but the frame is 16:9 and the character size is not shared across clips or stills.
- **Duration:** all six clips are 240 frames at 24 fps (10.0 s). The brief durations are 1.6–3.0 s. In V1/V3/V4 the stated action plays in roughly the first 2–4 seconds and is then padded with idle (or, for V3, reversed).
- **Audio:** every clip has a non-silent stereo AAC track (mean about −31 to −44 dB, peaks about −11 to −22 dB). The brief did not ask for sound.
- **Watermarks:** no Gemini/Veo logo or readable text was found in corners or on book pages. V3 and V5 have faint white sparkles in the pink field on some frames. Invisible SynthID may still be present.
- **Aspect:** Part 1 allows 1920×1080 only if the hedgehog sits in the centre 1080×1080 with magenta on the sides. These files are 1280×720 with the character filling a 16:9 frame, so they were not cropped.
- **Icons** are exempt from the magenta rule; they should be 1024×1024 (they are 2048×2048) and I2 should match I1's composition (it does not).

## Suggested next step

After the Gemini image limit resets (30 Nov 2026), regenerate R3, R5, R6, S2 and P1 **as edits of a cleaned-up R1 / S1** (not from the contact sheet alone). R1 itself needs a clean remake (no blotch, true `#FF00FF`, 72/88 framing) before it can be the rig master. Videos need a new pass: square 1080×1080, true magenta, exact durations, V3 ending on S1, and start/end frames taken from the accepted stills.
