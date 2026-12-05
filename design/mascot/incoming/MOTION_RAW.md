# Living-hedgehog motion art (FD #28) — raw incoming

Raw stills and Flow clips for the living-hedgehog motion work (`FD #28`). They have **not** been keyed for the rig, retimed, night-graded, or accepted as production assets.

These files sit in `design/mascot/incoming/` (not `incoming/build1/`) on branch `art/build1-raw`, using the names in [`design/mascot/motion/VEO_PROMPT_PACK.md`](../motion/VEO_PROMPT_PACK.md) §0 / §4 (on `main`). Luka approved pushing this drop to `art/build1-raw` rather than opening the pack's suggested `art/motion-raw` branch. Nothing here has been merged to `main`, and no pull request was opened.

The Build #1 rig stills and V-clips remain in [`build1/`](build1/). The older Session 11 JPEG masters remain in this folder and are documented in [`README.md`](README.md).

## Provenance

Generated 5 Dec 2026 (Europe/Belgrade) from the plates in `design/mascot/motion/frames/` (R1 sitting, S1 curled) and the prompts in `VEO_PROMPT_PACK.md`.

- **N1, N2, N3 stills:** Gemini app on the `l.kljaja007` account, Nano Banana / “Hydrogen” model, Thinking High. Each still is the pick of 3 versions (N1 was 3 rather than ~4 because Gemini switched to an A/B comparison on the 4th try). Chats: [N1](https://gemini.google.com/app/d11d9e9b452a7bc3), [N2](https://gemini.google.com/app/45cc1940a5094734), [N3](https://gemini.google.com/app/a1b545a67ae78721).
- **K2, K3 clips:** Google Flow, Veo 3.1 **Quality**, Frames to Video, 16:9, 4 outputs each (8 takes, 100 credits per output, 800 credits total; about 250 Flow credits left afterwards). K2 first/last frames: S1 curled → R1 sitting. K3 first/last frames: R1 sitting → a 1920×1080 resize of the chosen N1 (`N1_frame_16x9.jpg` in this folder). The Flow project URL was not captured.
- **Post on the box (this commit), before intake:** audio stripped from all four videos with a lossless video-stream copy (`ffmpeg -c:v copy -an -movflags +faststart`); 24 fps and the 188-frame bitstream are unchanged. N3’s textured, slightly pink magenta field (sampled median about `#FD3EE9` / 253,62,233) was soft-keyed to flat `#FF00FF`, unmixing the fringe so the heart’s painted edge and loose outline stay intact; solid heart pixels are unchanged. N1 and N2 fields were already near-flat (sampled median `#FD01FD` / 253,1,253, with a dirtier bottom-right corner) and were normalised to exact `#FF00FF` the same way; the hedgehog is pixel-identical outside the anti-aliased outline fringe. Before/after edge crops were visually checked.

Rejected still versions and the two lower-ranked takes of each clip were **not** committed. They remain on the box at `/workspace/share/mascot-nk-gen/out/rejects/` (`N1_v2/v3.png`, `N2_v2/v3.png`, `N3_v1/v2.png`, `K2_rej1/rej2.mp4`, `K3_rej1/rej2.mp4`).

## Inventory

No file is over GitHub’s 25 MB limit. The repo has **no** `.gitattributes` and Git LFS is not configured (same as the rest of `incoming/`); these are regular Git blobs. The 12 MB mascot *bundle* cap (`FD #28`, amending `ADR-034`) applies after `process_motion_clips.py` writes catalog assets, not to these raw files.

| File | What | Format | Size | Bytes | sha256 (first 16) | Notes |
|---|---|---|---|---:|---|---|
| `N1.png` | Blanket cuddle still (feeding pose) | PNG RGB 2752×1536 (16:9) | 1.2 MB | 1,226,743 | `6b105b72f1a7834c` | Pick of 3. Head/ears/spines match R1; content eyes; blanket on the belly, both feet visible. Field snapped to `#FF00FF`. |
| `N2.png` | Heart-hold still (hug received) | PNG RGB 2752×1536 (16:9) | 1.2 MB | 1,230,036 | `fa5e8058c314c460` | Pick of 3. Heart held against the chest with both paws; no glow; crescent eyes. Field snapped to `#FF00FF`. |
| `N3.png` | Tiny heart sprite (H2 self-hug) | PNG RGB 2752×1536 (16:9) | 741 KB | 757,764 | `9bde744fea28e65f` | Pick of 3; most brush texture. Field keyed from textured pink magenta to flat `#FF00FF`. Square is ideal; 16:9 is fine — the pipeline trims it. |
| `N1_frame_16x9.jpg` | 1920×1080 resize of N1 | JPEG RGB 1920×1080 | 248 KB | 253,532 | `bd0d9f5da13afa9f` | The exact last-frame plate fed to Flow for K3. |
| `K2_wake_stretch_take1.mp4` | Wake and stretch (favourite) | H.264, 1920×1080, 24 fps, 7.833 s (188 frames), **silent** | 3.3 MB | 3,423,109 | `2d4e64f25b5cd4f5` | Least drift of the K2 takes. Start S1, end R1. Replaces today’s V4 wake clip (day only). |
| `K2_wake_stretch_take2.mp4` | Wake and stretch (second) | same technicals | 3.1 MB | 3,159,650 | `6508812a2e64d3c4` | Also smooth. The two rejected K2 takes drift and speed up suddenly. |
| `K3_cuddle_take1.mp4` | Snuggle into the blanket (favourite) | same technicals | 2.5 MB | 2,615,933 | `27e96db34b83e1d1` | Smoothest; clean background; best match to the N1 end frame. |
| `K3_cuddle_take2.mp4` | Snuggle into the blanket (second) | same technicals | 2.9 MB | 3,017,179 | `6cae2885a759bd63` | Clean too, but the blanket looks bigger mid-clip. The two rejected K3 takes have a halo or tint and large size/position drift. |

## QC notes (pre-intake)

Takes were ranked from measured start/end frame match, drift and smoothness, plus a check of frames at 2, 4 and 6 seconds. **Nobody watched the clips through in a player**, so the art session should still check the face, ears, spines and feet in motion.

- Start/end frame mean abs diff vs the plates is about **2/255**.
- In **K3 the blanket slides in from the lower right** instead of from below (the prompt asked for the lower edge of the frame). It still reads as a snuggle.
- K3 take 2: the blanket looks bigger mid-clip.
- Videos arrived from Flow with an AAC stereo track; it has been stripped. Container duration was 7.85 s with audio and is 7.833 s (the true 188-frame video duration) after the strip. 24 fps, 1920×1080, bitstream copied, no re-encode.
- Stills are 2752×1536 (Gemini’s 16:9 size), not 2048×2048 square. `VEO_PROMPT_PACK.md` says 16:9 is fine; `process_motion_clips.py` maps them onto the 200 pt rig canvas.
- N3’s background is now flat `#FF00FF` (20 px border is a single colour). Do not treat the original Gemini PNG as already keyed.
- Invisible SynthID / provenance watermarks may still be present.

## What the art-intake session should do next

Defined on `main` (commit `bb44f5e`, PR #155) and **not** present on this branch:

- Brief / names: [`design/mascot/motion/VEO_PROMPT_PACK.md`](https://github.com/kljajic-luka/MaliRitam/blob/main/design/mascot/motion/VEO_PROMPT_PACK.md) (N1 blanket cuddle, N2 heart hold, N3 tiny heart, K2 wake-and-stretch, K3 snuggle).
- Where they are used: [`docs/design/2026-12-05-living-hedgehog-motion-spec.md`](https://github.com/kljajic-luka/MaliRitam/blob/main/docs/design/2026-12-05-living-hedgehog-motion-spec.md) §4 and §5 (K3 on Home when a day feed starts, then hold N1; N1 also on the feeding widget; N2 on the hug-received widget / Reduce Motion; N3 is the H2 rising-heart sprite; K2 replaces V4 wake, day only).
- Pipeline: [`scripts/mascot/process_motion_clips.py`](https://github.com/kljajic-luka/MaliRitam/blob/main/scripts/mascot/process_motion_clips.py) — magenta key and despill, fit to the rig, retime 8 s → 12 fps (K2 → 3.0 s, K3 → 2.0 s), start/end and flicker checks, night grade, HEIC export, widget stills, manifest, 12 MB budget report. This is **PR M4** in the spec’s implementation plan. Founder visual approval is still required before those catalog assets are treated as final.
- The script’s docstring fetches `origin/art/motion-raw`. This drop is on `art/build1-raw` instead. From a `main` checkout:

```bash
git fetch origin art/build1-raw
mkdir -p /tmp/motion-raw && git archive origin/art/build1-raw design/mascot/incoming \
    | tar -x --strip-components=3 -C /tmp/motion-raw
# N1.png, N2.png, N3.png, K2_wake_stretch_take*.mp4, K3_cuddle_take*.mp4 land at the
# extract root (alongside the older JPEGs and a build1/ subfolder, which the globs ignore).
python3 scripts/mascot/process_motion_clips.py --src /tmp/motion-raw --check
```

A take that fails a check comes back for that item only. After M4, the Swift motion PRs are M1 (director), M2 (body warp), M3 (reactions, N3 sprite), M5 (behaviours / N1 hold), M6 (clip player for K2/K3).
