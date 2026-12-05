# Build #1 hedgehog art: processed outputs (Session R4 batch 1 + R4b)

> Raw art: branch `art/build1-raw`, `design/mascot/incoming/build1/` (QC table in its README). Script: [`scripts/mascot/process_build1_art.py`](../../../scripts/mascot/process_build1_art.py). Brief: [`../2026-11-29-build1-art-and-animation-brief.md`](../2026-11-29-build1-art-and-animation-brief.md). Spec: `docs/design/2026-11-29-build1-premium-redesign-spec.md` §6.6–§7. Decision: `ADR-034`.

Batch 1 is the stills and the icons. **R4b** adds the two approved Grok clips, **V3 curl** and **V4 wake**, as 12 fps frame sequences, the **happy-eyes** rig patch from the regenerated R4, and three **pose stills** (P1 reader, P2 shelter, R8 wave). V1, V2, V5 and V6 are skipped: they are still the old failing clips, and R6 animates those moments in SwiftUI from the rig and pose stills. Nothing from the brief is open any more.

[`manifest.json`](manifest.json) lists every output with its source file, the sha256 of the original, tool version, date, decision, alignment and fringe metrics, and size. [`contact_sheet.png`](contact_sheet.png) shows every output on Day `#FFF7EE` and Night `#101413`.

## Decisions per source file

| Source | Output | Decision |
|---|---|---|
| R1 | `mascot_rig_idle_{day,night}` | Accepted. Rig master and the static frame for Reduce Motion. |
| R5 | `mascot_rig_base_{day,night}` | Accepted. Clean plate (no ears), aligned to R1. It is the base of the living rig. |
| R6 / R7 | `mascot_rig_ear_{left,right}_{day,night}` | Accepted. Fringe-cleaned (see below). |
| R2 | `mascot_rig_eyes_half_{day,night}` | Accepted as an eye patch. The face registers to R1/R5 within 1 px. |
| R3 | `mascot_rig_eyes_closed_{day,night}` | Accepted as an eye patch. The face registers to R1/R5 within 1 px. |
| R4 (R4b) | `mascot_rig_eyes_happy_{day,night}` | Accepted as an eye patch. The regenerated R4 (`art/build1-raw` `13a1054`) is an eye-only edit of R1: shift 0 px, IoU 1.0, no drift outside the eyes, and both eyes register to R5 (the first-drop R4 was rejected because the head was turned). |
| S1 | `mascot_rig_sleep_{day,night}` + widget / Live Activity variants | Accepted. Same canvas as the rig, so V3 and V4 can hand over to it later. |
| S2 | none | Not processed. It is a near-duplicate of S1, not a 2% inhale; R6 warps S1 in code. |
| I1 / I2 / I3 | `AppIcon.appiconset` Any / Dark / Tinted | Accepted. 2048 → 1024. Background moved to the spec colour: I1 `#FCF5EA` → `#FFF7EE`; I2 `#141817` (noisy) → flat `#101413`; I3 → greyscale on flat black. |
| V3_curl (R4b) | `Clips/mascot_clip_curl_{day,night}_00…36` | Accepted. 37 frames at 12 fps (3.1 s), day + night. Sits like R1, ends curled. |
| V4_wake (R4b) | `Clips/mascot_clip_wake_day_00…29` | Accepted. 30 frames at 12 fps (2.5 s), day only (the brief plays it when a sleep timer is stopped in the day). Starts curled, ends sitting like R1. A short backward tip near the middle is in the source. |
| V1, V2, V5, V6 | none | Skipped. Old failing clips; R6 animates wave, witness, reader and shelter in SwiftUI from the rig stills. |
| P1 (R4b) | `Poses/mascot_pose_reader_{day,night}` | Accepted. Ruled lines removed in `13a1054`; the book stays attached to the body after the key. |
| P2 (R4b) | `Poses/mascot_pose_shelter_{day,night}` | Accepted. The leaf stays attached after the key. |
| R8 (R4b) | `Poses/mascot_pose_wave_{day,night}` | Accepted. Raised paw, wave rest pose. |

All decisions are **pending the founder's visual approval on iPhone**. A rejected item goes back to the art step for that item only.

## Rig contract (for Session R6)

- Every rig layer shares **one square canvas**: crop `crop_2048` of the 2048 frame, exported at **200 pt** (`@2x` 400 px, `@3x` 600 px). Draw all layers at the same frame and size, with no per-layer offsets.
- Layer order: `base` → `ear_left` → `ear_right` → at most one of `eyes_half` / `eyes_closed` / `eyes_happy`. Open eyes are the base itself.
- Blink (spec §7): open → `eyes_half` → `eyes_closed` → `eyes_half` → open.
- Ear twitch pivots (ear roots) and the eye centres are in `manifest.json` → `rig`, in unit coordinates of the canvas. The floor line is `rig.floor_y`.
- `idle` (R1) is a full still. Use it where the rig is not running (Reduce Motion, static previews).
- **Happy eyes** (tap reaction): `eyes_happy`, from the regenerated R4. Same canvas and order as the other eye patches.

## Pose stills (for Session R6)

- `Mascot/Build1/Poses/mascot_pose_{reader,shelter,wave}_{day,night}`: P1, P2 and R8 as **full stills** (not rig layers), each one `@3x` **HEIC with alpha** (4:4:4) of 600 px = the **same 200 pt rig canvas**. Full-size PNGs would have cost about 3 MB and broken the 10 MB budget.
- They sit at the same 72/88 lock as R1 (floor drift 0 px, centre drift ≤ 1 px), so R6 can crossfade rig ↔ pose in place with no offset. They are not pixel edits of R1, so the face and spines change slightly at the swap.
- Where they play (brief): reader → empty Nauka states; shelter → privacy/backup screens, empty states, gentle errors; wave → onboarding and the morning wave. R6 builds the skipped V1/V5/V6 moments from these stills.

## Clip contract (for Session R6)

- Frames live in `Mascot/Build1/Clips/`, named `mascot_clip_<name>_<day|night>_<nn>`. Each frame is **HEIC with alpha** (4:4:4 chroma), one `@3x` image of **360 px = a 120 pt canvas**. The Home hero slot is 92 pt, so iOS only ever scales down. Play at **12 fps**; load a clip's frames on demand and release them after.
- The frames sit on the **same `crop_2048` canvas as the rig**. Draw a clip at the same frame as the rig, with no offset. The clip camera was fitted once to R1 (height, floor and centre; `manifest.json` → `clips.fit_clip_to_2048`).
- **Crossfade the ends.** The Grok clips are a close cousin of R1/S1, not pixel copies:
  - The sitting ends (V3 first frame, V4 last frame) already sit on R1 (silhouette IoU ≈ 0.99). A plain ~2-frame (160 ms) crossfade is enough.
  - The curled ends are a **smaller ball than S1** (S1 is about 1.2× taller). During that crossfade, ease the frame by `items.<clip>.end_match_to_still` / `start_match_to_still`: scale about `anchor_unit`, then move by `offset_unit` (unit canvas coordinates). Otherwise the size pops.
  - Always end on the still (spec §7): V3 → S1, V4 → R1.
- At night, V3 uses the `night` frames. V4 has no night frames: at night, fade from S1 to R1 instead.
- The source frame list, sha256 values, fringe and budget numbers are in `manifest.json` → `items.V3_curl` / `items.V4_wake`.

## Processing steps (one function each in the script)

1. **Magenta key.** A colour-difference key on `min(R,B) − G`. Every character colour is below 0, and `#FF00FF` is +1. Then the colour is unmixed from magenta and any leftover cast is despilled. Stray flecks outside the main body are dropped.
2. **Alignment check.** The stills are scale-matched, not pixel-identical, so the script **aligns rather than hard-failing**. First a silhouette registration of each R-still to R1 (shift and IoU). Then it reports drift outside the eye area, which is expected and not a failure. It fails only if the shift is over 8 px or the IoU is under 0.97.
3. **Eye patches.** The script registers the face around each eye (brows, nose, face edge; the eye itself is masked out), matches the colour to the base, and feathers an ellipse. A patch is rejected if the face around the eye does not match.
4. **Ear fringe cleanup.** The real ear silhouette is closed by the dark outline. So a **light** boundary pixel (cream stem, peach inner-ear cut, spine flecks) must come from the post-cut. Those edges fade over 18 px (2048 scale) so the stem blends into the head, while the outline stays crisp. Stepped edges are softened by about 1 px.
5. **Night grade.** One transform for every night asset, applied in linear light: exposure × 0.70, a soft highlight knee `x / (1 + 0.5x)`, a warm moonlit tint (R 1.00, G 0.94, B 0.85), and 10% desaturation. There are no separately painted night versions.
6. **Export.** The script downscales with premultiplied alpha and writes PNGs for the rig layers. Clip frames and pose stills are HEIC with alpha (R4b).
7. **Clips (R4b).** Every pixel within **2 units** of `#FF00FF` is background (H.264 decodes the field as `#FF00FE`); the rest goes through the same key. The script fits the clip camera to R1, takes every second frame plus the last one (12 fps "on twos"), writes HEIC with alpha, and re-checks the magenta fringe on the **decoded** HEIC (the default 4:2:0 chroma brought the fringe back, so frames use 4:4:4).
8. **Pose stills (R4b).** P1, P2 and R8 go through the same key, are checked against R1 (floor and centre drift, and no detached props dropped by the key), night-graded, and written as one `@3x` HEIC each. The fringe check runs on the decoded HEIC.
9. **Self-checks.** Alignment; magenta fringe on the edge pixels of every `@3x` layer, both as a layer and composited on `#FFF7EE` and `#101413`; and the budget (all mascot PNG and HEIC files in the app and the widget extension ≤ 10 MB at the time; about 9.8 MB after R4b. The cap is 12 MB since `FD #28` / the `ADR-034` amendment in PR M4, see [`../motion/manifest.json`](../motion/manifest.json)).

## Extension assets (for Sessions R3 and R8)

`ios/LittleRhythmWidgets/Assets.xcassets/Mascot/` is a new asset catalog inside the widget extension. XcodeGen picks it up from the target's source folder, so `project.yml` is unchanged. Nothing uses it yet.

- `mascot_widget_idle`, `mascot_widget_sleep`: 240 px max, with Any (day) and Dark (night grade) appearances.
- `mascot_widget_idle_tinted`, `mascot_widget_sleep_tinted`: template images for Tinted / Clear modes. White, with the alpha keeping a little of the face detail, so the art never shows as a white blob.
- `mascot_liveactivity_sleep`: 120 px max, Any and Dark appearances (it replaces the old `mascot_sleeping_night` plan in R3).

## Re-run

```bash
git fetch origin art/build1-raw
mkdir -p /tmp/build1-raw && for f in R1 R2 R3 R4 R5 R6 R7 S1 P1 P2 R8 I1_light I2_dark I3_tinted; do
  git show origin/art/build1-raw:design/mascot/incoming/build1/$f.png > /tmp/build1-raw/$f.png; done
for f in V3_curl V4_wake; do
  git show origin/art/build1-raw:design/mascot/incoming/build1/$f.mp4 > /tmp/build1-raw/$f.mp4; done
pip install pillow-heif   # HEIC-with-alpha encoder for the clip frames (dev machine only)
python3 scripts/mascot/process_build1_art.py --src /tmp/build1-raw --check   # self-checks only
python3 scripts/mascot/process_build1_art.py --src /tmp/build1-raw           # rewrite outputs
```

It needs Python 3 with Pillow, numpy and pillow-heif, plus `ffmpeg`/`ffprobe`, and it runs on Linux (about 4 minutes). Batch-1 outputs come out byte-identical on a re-run. Originals are never committed to `main`.
