# Build #1 hedgehog art: processed outputs (Session R4, batch 1)

> Raw art: branch `art/build1-raw`, `design/mascot/incoming/build1/` (QC table in its README). Script: [`scripts/mascot/process_build1_art.py`](../../../scripts/mascot/process_build1_art.py). Brief: [`../2026-11-29-build1-art-and-animation-brief.md`](../2026-11-29-build1-art-and-animation-brief.md). Spec: `docs/design/2026-11-29-build1-premium-redesign-spec.md` §6.6–§7. Decision: `ADR-034`.

Batch 1 is the stills and the icons. The six clips (V1–V6) fail QC and were **not** processed. They wait for a video redo, and so does batch 2 / R4b (V1–V6 plus P1, P2 and R8).

[`manifest.json`](manifest.json) lists every output with its source file, the sha256 of the original, tool version, date, decision, alignment and fringe metrics, and size. [`contact_sheet.png`](contact_sheet.png) shows every output on Day `#FFF7EE` and Night `#101413`.

## Decisions per source file

| Source | Output | Decision |
|---|---|---|
| R1 | `mascot_rig_idle_{day,night}` | Accepted. Rig master and the static frame for Reduce Motion. |
| R5 | `mascot_rig_base_{day,night}` | Accepted. Clean plate (no ears), aligned to R1. It is the base of the living rig. |
| R6 / R7 | `mascot_rig_ear_{left,right}_{day,night}` | Accepted. Fringe-cleaned (see below). |
| R2 | `mascot_rig_eyes_half_{day,night}` | Accepted as an eye patch. The face registers to R1/R5 within 1 px. |
| R3 | `mascot_rig_eyes_closed_{day,night}` | Accepted as an eye patch. The face registers to R1/R5 within 1 px. |
| R4 | none | **Rejected for the rig.** The head is turned toward profile, so the eyes and nose sit somewhere else. The alignment check fails at the edge of its search window. To fix: regenerate R4 as an edit of R1 that changes only the eyes and cheeks, then rerun the script. |
| S1 | `mascot_rig_sleep_{day,night}` + widget / Live Activity variants | Accepted. Same canvas as the rig, so V3 and V4 can hand over to it later. |
| S2 | none | Not processed. It is a near-duplicate of S1, not a 2% inhale; R6 warps S1 in code. |
| I1 / I2 / I3 | `AppIcon.appiconset` Any / Dark / Tinted | Accepted. 2048 → 1024. Background moved to the spec colour: I1 `#FCF5EA` → `#FFF7EE`; I2 `#141817` (noisy) → flat `#101413`; I3 → greyscale on flat black. |
| P1, P2, R8, V1–V6 | none | Deferred to R4b. |

All decisions are **pending the founder's visual approval on iPhone**. A rejected item goes back to the art step for that item only.

## Rig contract (for Session R6)

- Every rig layer shares **one square canvas**: crop `crop_2048` of the 2048 frame, exported at **200 pt** (`@2x` 400 px, `@3x` 600 px). Draw all layers at the same frame and size, with no per-layer offsets.
- Layer order: `base` → `ear_left` → `ear_right` → at most one of `eyes_half` / `eyes_closed`. Open eyes are the base itself.
- Blink (spec §7): open → `eyes_half` → `eyes_closed` → `eyes_half` → open.
- Ear twitch pivots (ear roots) and the eye centres are in `manifest.json` → `rig`, in unit coordinates of the canvas. The floor line is `rig.floor_y`.
- `idle` (R1) is a full still. Use it where the rig is not running (Reduce Motion, static previews).
- **Happy eyes** (tap reaction) are missing until R4 is regenerated. Until then, R6 uses `eyes_half` plus a blush, or skips the happy-eyes part of the tap.

## Processing steps (one function each in the script)

1. **Magenta key.** A colour-difference key on `min(R,B) − G`. Every character colour is below 0, and `#FF00FF` is +1. Then the colour is unmixed from magenta and any leftover cast is despilled. Stray flecks outside the main body are dropped.
2. **Alignment check.** The stills are scale-matched, not pixel-identical, so the script **aligns rather than hard-failing**. First a silhouette registration of each R-still to R1 (shift and IoU). Then it reports drift outside the eye area, which is expected and not a failure. It fails only if the shift is over 8 px or the IoU is under 0.97.
3. **Eye patches.** The script registers the face around each eye (brows, nose, face edge; the eye itself is masked out), matches the colour to the base, and feathers an ellipse. A patch is rejected if the face around the eye does not match.
4. **Ear fringe cleanup.** The real ear silhouette is closed by the dark outline. So a **light** boundary pixel (cream stem, peach inner-ear cut, spine flecks) must come from the post-cut. Those edges fade over 18 px (2048 scale) so the stem blends into the head, while the outline stays crisp. Stepped edges are softened by about 1 px.
5. **Night grade.** One transform for every night asset, applied in linear light: exposure × 0.70, a soft highlight knee `x / (1 + 0.5x)`, a warm moonlit tint (R 1.00, G 0.94, B 0.85), and 10% desaturation. There are no separately painted night versions.
6. **Export.** The script downscales with premultiplied alpha and writes PNGs. HEIC with alpha is only needed for clip frames (R4b).
7. **Self-checks.** Alignment; magenta fringe on the edge pixels of every `@3x` layer, both as a layer and composited on `#FFF7EE` and `#101413`; and the budget (all mascot PNGs in the app and the widget extension ≤ 10 MB).

## Extension assets (for Sessions R3 and R8)

`ios/LittleRhythmWidgets/Assets.xcassets/Mascot/` is a new asset catalog inside the widget extension. XcodeGen picks it up from the target's source folder, so `project.yml` is unchanged. Nothing uses it yet.

- `mascot_widget_idle`, `mascot_widget_sleep`: 240 px max, with Any (day) and Dark (night grade) appearances.
- `mascot_widget_idle_tinted`, `mascot_widget_sleep_tinted`: template images for Tinted / Clear modes. White, with the alpha keeping a little of the face detail, so the art never shows as a white blob.
- `mascot_liveactivity_sleep`: 120 px max, Any and Dark appearances (it replaces the old `mascot_sleeping_night` plan in R3).

## Re-run

```bash
git fetch origin art/build1-raw
mkdir -p /tmp/build1-raw && for f in R1 R2 R3 R4 R5 R6 R7 S1 I1_light I2_dark I3_tinted; do
  git show origin/art/build1-raw:design/mascot/incoming/build1/$f.png > /tmp/build1-raw/$f.png; done
python3 scripts/mascot/process_build1_art.py --src /tmp/build1-raw --check   # self-checks only
python3 scripts/mascot/process_build1_art.py --src /tmp/build1-raw           # rewrite outputs
```

It needs Python 3 with Pillow and numpy, and it runs on Linux. Originals are never committed to `main`.
