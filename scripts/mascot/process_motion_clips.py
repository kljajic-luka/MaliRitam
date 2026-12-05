#!/usr/bin/env python3
"""Living-hedgehog clips (motion session, FD #28): Veo / Flow takes -> checked 12 fps rig frames.

Sibling of process_build1_art.py; it reuses that script's key, night grade, HEIC and fringe
functions. It takes the raw takes the Product Owner generates from
design/mascot/motion/VEO_PROMPT_PACK.md (K-clips, N-stills), scores every take, and writes the
chosen ones as HEIC-with-alpha imagesets on the SAME 200 pt rig canvas as today's clips.

    pip install pillow-heif   # dev machine only; ffmpeg/ffprobe must be on PATH
    git fetch origin art/build1-raw   # the FD #28 drop (commit 7cf3be9); see incoming/MOTION_RAW.md
    mkdir -p /tmp/motion-raw && git archive origin/art/build1-raw design/mascot/incoming \\
        | tar -x --strip-components=3 -C /tmp/motion-raw
    python3 scripts/mascot/process_motion_clips.py --src /tmp/motion-raw --check   # score takes only
    python3 scripts/mascot/process_motion_clips.py --src /tmp/motion-raw           # write the best takes
    # PR M6 only, once the player plays K2: also delete the V4 wake frames it replaces
    python3 scripts/mascot/process_motion_clips.py --src /tmp/motion-raw --retire-replaced

Steps (one function each): key (magenta by default, green on request) with despill ->
fit the clip camera to the rig still at its sitting end -> 24 -> 12 fps on twos (per clip) ->
soft edge fade for props that enter from off-frame (K3 blanket) -> start/end match vs the
still (silhouette IoU + colour drift) -> canvas-edge cut -> flicker (planted-zone boil while
the zone holds still, and lighting) -> fringe on #FFF7EE and #101413 (decoded HEIC) ->
night grade -> HEIC export -> manifest entries, contact sheet + memory and bundle budget report.
"""

from __future__ import annotations

import argparse
import datetime as dt
import io
import json
import sys
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image

sys.dont_write_bytecode = True  # no __pycache__ next to the scripts (not git-ignored)
sys.path.insert(0, str(Path(__file__).resolve().parent))
import process_build1_art as b1  # noqa: E402  (sibling script: shared, tested helpers)

REPO = b1.REPO
MOTION_DIR = REPO / "design/mascot/motion"
MANIFEST = MOTION_DIR / "manifest.json"
CLIP_DIR = b1.CLIP_DIR
POSE_DIR = b1.POSE_DIR
RIG_DIR = b1.RIG_DIR

# Budget (FD #28 raises ADR-034's 10 MB mascot cap to 12 MB; ADR-034 amendment, PR M4). Counted
# exactly like process_build1_art.py, and the same constant: every PNG/HEIC in both catalogs.
MASCOT_BUDGET_BYTES = b1.MASCOT_BUDGET_BYTES
RUNTIME_OVERHEAD_BUDGET_MB = 12.0  # XCTMemoryMetric gate (scripts/ci/check_mascot_memory.py)
PREFETCH_FRAMES = 3  # frames decoded ahead by the ImageIO player window (spec §7.2, PR M6)

NEW_CLIP_PX = 288  # 96 pt @3x: the 92 pt Home hero only ever scales down
NEW_CLIP_HEIC_QUALITY = 75
POSE_PX = 600  # 200 pt @3x, as today's pose stills

# Thresholds (unit RGB, 0..1).
BG_TOLERANCE = 0.07  # a Veo/Flow field is near, not exactly, #FF00FF after H.264/H.265
MIN_BORDER_BG = 0.98  # share of border pixels that must be background
MIN_END_IOU = {"same_pose": 0.96, "other_pose": 0.90}  # sitting/curled end vs its still
MAX_END_DRIFT = 0.07  # mean |rgb| inside the shared silhouette, end frame vs still
MAX_PLANTED_FLICKER = 0.035  # boil: body or feet/seat zone, frame to frame, while the body holds
MIN_HOLD_IOU = 0.99  # body silhouette IoU between frames; below it the body is moving
#   (uncurling, tucking feet, a paw or prop passing): that is animation, judged by eye, not boil
MAX_LIGHT_FLICKER = 0.015  # mean body luminance jump frame to frame (lighting flicker)
MAX_POSE_FLOOR_DRIFT = 0.012  # unit canvas; new stills sit on the R1 floor line
MAX_EDGE_CUT = 0.01  # unit canvas: longest opaque run on the outermost row/column of the rig
#   canvas; the hero has no frame, so anything longer reads as a hard straight slice in the app
EDGE_BAND = 0.01  # edge fade: fully clear this close to the canvas edge
EDGE_FADE = 0.06  # edge fade: then smoothstep to opaque over this distance (0.10 ghosted K3's paw)
EDGE_PROTECT = 0.025  # unit canvas: the start/end silhouettes, grown by this, are never faded


@dataclass(frozen=True)
class ClipSpec:
    key: str  # prompt-pack id
    short: str  # catalog name part
    start: str  # still id at the first frame
    end: str  # still id at the last frame
    appearances: tuple[str, ...]
    fps_out: int  # 12 = on twos (storybook), 24 = on ones
    duration_s: float  # target length: Veo/Flow takes are ~8 s of slow action, retimed evenly
    replaces: str | None = None  # catalog clip it supersedes (deleted with --retire-replaced, PR M6)
    edge_fade: bool = False  # a prop enters from off-frame: fade it in instead of a hard edge cut


CLIPS = {
    "K2_wake_stretch": ClipSpec("K2_wake_stretch", "wakestretch", "S1", "R1", ("day",), 12, 3.0, "wake"),
    # Day only: at night the hero shows the sleeping pose, so the app crossfades to N1 (spec §4).
    # The blanket slides in from the lower right, past the rig canvas edge: fade it in (spec §7.1).
    "K3_cuddle": ClipSpec("K3_cuddle", "cuddle", "R1", "N1", ("day",), 12, 2.0, edge_fade=True),
}
# New pose stills on the rig canvas: id -> catalog pose name.
STILLS = {"N1": "cuddle", "N2": "heart"}
SPRITE = ("N3", "mascot_sprite_heart", 32)  # id, catalog name, point size (H2 rising heart)
REF_STILLS = {"R1": "mascot_rig_idle_day", "S1": "mascot_rig_sleep_day"}
# Widget state stills (spec §5): name -> source (catalog pose, or rig composite with an eye patch).
WIDGET_STILLS = {
    "mascot_widget_cuddle": ("pose", "cuddle"),
    "mascot_widget_heart": ("pose", "heart"),
    "mascot_widget_wave": ("pose", "wave"),
    "mascot_widget_reader": ("pose", "reader"),
    "mascot_widget_awake_soft": ("rig", "eyes_half"),
}
WIDGET_HEIC_QUALITY = 78
SITTING = {"R1", "N1", "N2"}


# ---------------------------------------------------------------- io

def load_ref(still: str, px: int) -> np.ndarray:
    """A rig still (R1/S1 from the catalog, or a processed N-still) on the rig canvas at px."""
    if still in REF_STILLS:
        name = REF_STILLS[still]
        img = Image.open(RIG_DIR / f"{name}.imageset/{name}@3x.png")
    else:
        b1_heif()
        name = f"mascot_pose_{STILLS[still]}_day"
        img = Image.open(POSE_DIR / f"{name}.imageset/{name}.heic")
    img = img.convert("RGBA").convert("RGBa").resize((px, px), Image.LANCZOS).convert("RGBA")
    return np.asarray(img, dtype=np.float64) / 255.0


def b1_heif() -> None:
    import pillow_heif  # dev machine only

    pillow_heif.register_heif_opener()


def takes(src: Path, key: str, ext: str) -> list[Path]:
    """K3_cuddle_take1.mp4, K3_cuddle_take2.mov ... or a single K3_cuddle.mp4 (N1.png / N1.jpg for stills).
    An exact name wins, so N1_frame_16x9.jpg (K3's end plate) is never read as the N1 still."""
    found = sorted(p for p in src.glob(f"{key}*") if p.suffix.lower() in ext.split("|"))
    exact = [p for p in found if p.stem == key]
    return exact or found


# ---------------------------------------------------------------- 1. key

def estimate_bg(rgb: np.ndarray) -> np.ndarray:
    border = np.concatenate([rgb[:12].reshape(-1, 3), rgb[-12:].reshape(-1, 3),
                             rgb[:, :12].reshape(-1, 3), rgb[:, -12:].reshape(-1, 3)])
    return np.median(border, 0)


def key_frame(rgb: np.ndarray, mode: str = "magenta") -> tuple[np.ndarray, float]:
    """Colour-difference key against the measured field colour, unmix, despill.

    magenta: m = min(R,B) - G (every character colour is below 0).
    green:   m = G - max(R,B) (fallback only: the sage spines sit close to green; check fringes).
    Returns RGBA (0..1) and the share of border pixels that are clean: flat field, or opaque art
    (alpha > 0.5, even an island the main-component pass drops, such as K3's blanket while it is
    still off the rig canvas). Dirt is what is left: near-key, half-transparent field.
    """
    bg = estimate_bg(rgb)
    if mode == "magenta":
        m, m_bg = np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1], min(bg[0], bg[2]) - bg[1]
    elif mode == "green":
        m, m_bg = rgb[..., 1] - np.maximum(rgb[..., 0], rgb[..., 2]), bg[1] - max(bg[0], bg[2])
    else:
        raise ValueError(f"unknown key mode {mode!r}")
    if m_bg < 0.5:
        raise ValueError(f"field colour {np.round(bg * 255)} is not a {mode} screen")
    alpha = np.clip(1.0 - (m - 0.06) / max(m_bg - 0.12, 0.2), 0.0, 1.0)
    hard_bg = np.abs(rgb - bg).max(-1) <= BG_TOLERANCE
    alpha[hard_bg] = 0.0
    alpha[alpha < 0.03] = 0.0
    alpha[alpha > 0.97] = 1.0
    safe = np.maximum(alpha, 1e-3)[..., None]
    color = np.clip((rgb - (1.0 - alpha)[..., None] * bg) / safe, 0.0, 1.0)
    if mode == "magenta":
        excess = np.clip(np.minimum(color[..., 0], color[..., 2]) - color[..., 1], 0.0, None)
        color[..., 0] -= excess
        color[..., 2] -= excess
    else:
        excess = np.clip(color[..., 1] - np.maximum(color[..., 0], color[..., 2]), 0.0, None)
        color[..., 1] -= excess
    clean = hard_bg | (alpha > 0.5)
    alpha = alpha * b1.main_component(alpha)
    color[alpha == 0] = 0.0
    border = np.concatenate([clean[:12].ravel(), clean[-12:].ravel(),
                             clean[:, :12].ravel(), clean[:, -12:].ravel()])
    return np.dstack([color, alpha]), float(border.mean())


# ---------------------------------------------------------------- 2. camera fit

def fit_to_still(keyed: np.ndarray, still: np.ndarray) -> dict:
    """Uniform scale + translation putting the frame's silhouette on the still's
    (height, floor, centre): frame px -> canvas px, X = s * x + t."""
    fx0, fy0, fx1, fy1 = b1.bbox(keyed[..., 3])
    sx0, sy0, sx1, sy1 = b1.bbox(still[..., 3])
    s = (sy1 - sy0) / max(fy1 - fy0, 1)
    return {"scale": float(s), "tx": float((sx0 + sx1) / 2 - s * (fx0 + fx1) / 2), "ty": float(sy1 - s * fy1)}


def to_canvas(rgba: np.ndarray, fit: dict, px: int, ref_px: int) -> np.ndarray:
    """Place a keyed frame on the px canvas using a fit measured on a ref_px canvas."""
    k = ref_px / px
    big = 2 * px
    inv = 1.0 / fit["scale"]
    data = (k * inv / 2, 0.0, -fit["tx"] * inv, 0.0, k * inv / 2, -fit["ty"] * inv)
    img = b1.to_image(rgba).convert("RGBa").transform((big, big), Image.AFFINE, data, Image.BICUBIC)
    return np.asarray(img.resize((px, px), Image.LANCZOS).convert("RGBA"), dtype=np.float64) / 255.0


# ---------------------------------------------------------------- 3. frame rate

def frame_indices(n: int, src_fps: float, fps_out: int, duration_s: float | None = None) -> list[int]:
    """Source frames to keep. Without a duration: 12 = on twos, 24 = on ones. With a duration
    (Veo/Flow: ~8 s of slow action): retime evenly to round(duration * fps_out) + 1 frames.
    Always keeps the first and last frame (the clip starts and lands on its stills)."""
    if duration_s is not None:
        count = min(n, int(round(duration_s * fps_out)) + 1)
        return sorted({int(round(i * (n - 1) / max(count - 1, 1))) for i in range(count)})
    step = max(int(round(src_fps / fps_out)), 1)
    return sorted(set(range(0, n, step)) | {n - 1})


# ---------------------------------------------------------------- 4-5. checks

def end_match(frame: np.ndarray, still: np.ndarray, same_pose: bool) -> dict:
    iou = b1.silhouette_iou(frame, still)
    both = (frame[..., 3] > 0.99) & (still[..., 3] > 0.99)
    drift = float(np.abs(frame[..., :3] - still[..., :3]).mean(-1)[both].mean()) if both.any() else 1.0
    need = MIN_END_IOU["same_pose" if same_pose else "other_pose"]
    return {"iou": iou, "drift": round(drift, 4), "min_iou": need, "max_drift": MAX_END_DRIFT,
            "match_to_still": b1.match_to_still(frame, still),
            "pass": iou >= need and drift <= MAX_END_DRIFT}


def flicker(frames: list[np.ndarray], floor_y: float = 0.9574) -> dict:
    """Texture must not boil while the body holds still; mean body luminance must not jump
    (lighting flicker, every pair).

    Boil is measured on hold pairs only (body silhouette IoU >= MIN_HOLD_IOU): the worse of the
    whole body and the planted zone (feet/seat: the bottom 12% above the floor, where boil shows
    first). When the silhouette moves (K2 uncurls from a ball, feet tuck, K3's blanket passes the
    feet), the pixel change is the animation itself; those pairs are counted in `moving_pairs`
    and judged by eye on the contact sheet."""
    n = frames[0].shape[0]
    y0, y1 = int((floor_y - 0.12) * n), int(floor_y * n)
    boil, light, moving = [], [], 0
    for a, b in zip(frames, frames[1:]):
        sa, sb = a[..., 3] > 0.5, b[..., 3] > 0.5
        hold = float((sa & sb).sum() / max((sa | sb).sum(), 1)) >= MIN_HOLD_IOU
        ma, mb = a[..., 3] > 0.99, b[..., 3] > 0.99
        diff = np.abs(b1.grey(a[..., :3]) - b1.grey(b[..., :3]))
        if not hold:
            moving += 1
        elif (ma & mb).any():
            zone = (ma & mb)[y0:y1]
            body = float(diff[ma & mb].mean())
            feet = float(diff[y0:y1][zone].mean()) if zone.any() else 0.0
            boil.append(max(body, feet))
        if ma.any() and mb.any():
            light.append(abs(float(b1.grey(a[..., :3])[ma].mean()) - float(b1.grey(b[..., :3])[mb].mean())))
    worst_p, worst_l = max(boil, default=0.0), max(light, default=0.0)
    return {"planted_worst": round(worst_p, 4), "light_worst": round(worst_l, 4),
            "max_planted": MAX_PLANTED_FLICKER, "max_light": MAX_LIGHT_FLICKER,
            "hold_pairs": len(boil), "moving_pairs": moving,
            "pass": worst_p <= MAX_PLANTED_FLICKER and worst_l <= MAX_LIGHT_FLICKER}


def edge_protect(stills: list[np.ndarray]) -> np.ndarray:
    """Union of the start/end still silhouettes, grown by EDGE_PROTECT: the hedgehog itself."""
    from PIL import ImageFilter

    n = stills[0].shape[0]
    union = np.zeros((n, n), bool)
    for s in stills:
        union |= s[..., 3] > 0.5
    size = 2 * int(round(EDGE_PROTECT * n)) + 1
    grown = Image.fromarray((union * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(size))
    return np.asarray(grown) > 127


def edge_fade(frames: list[np.ndarray], protect: np.ndarray) -> list[np.ndarray]:
    """A prop entering from off-frame (K3 blanket) would be cut by the rig canvas edge as a hard
    straight line; outside the hedgehog's own silhouette, fade alpha to 0 toward the edge
    (smoothstep over EDGE_FADE, fully clear inside EDGE_BAND). The hedgehog is never touched."""
    n = frames[0].shape[0]
    yy, xx = np.mgrid[0:n, 0:n]
    dist = np.minimum(np.minimum(xx, n - 1 - xx), np.minimum(yy, n - 1 - yy)) / n
    u = np.clip((dist - EDGE_BAND) / EDGE_FADE, 0.0, 1.0)
    weight = np.where(protect, 1.0, u * u * (3 - 2 * u))
    out = []
    for f in frames:
        g = f.copy()
        g[..., 3] *= weight
        g[g[..., 3] < 0.004] = 0.0
        out.append(g)
    return out


def edge_cut(frames: list[np.ndarray]) -> dict:
    """Longest opaque run on the outermost row/column of the rig canvas, per frame (unit). The
    hero has no frame, so art reaching the edge is sliced by an invisible straight line."""
    n = frames[0].shape[0]

    def longest(line: np.ndarray) -> int:
        best = run = 0
        for v in line:
            run = run + 1 if v else 0
            best = max(best, run)
        return best

    worst, cut = 0, []
    for i, f in enumerate(frames):
        a = f[..., 3] > 0.5
        length = max(longest(a[0]), longest(a[-1]), longest(a[:, 0]), longest(a[:, -1]))
        worst = max(worst, length)
        if length / n > MAX_EDGE_CUT:
            cut.append(i)
    return {"longest_unit": round(worst / n, 4), "max_unit": MAX_EDGE_CUT, "frames_cut": cut,
            "pass": worst / n <= MAX_EDGE_CUT}


CHECKS = ("start", "end", "edge", "flicker", "fringe")


def score(report: dict) -> float:
    """Rank takes: failing checks dominate, then end matches, then flicker."""
    s = 0.0
    for k in CHECKS:
        s += 0.0 if report.get(k, {"pass": True})["pass"] else 10.0
    s += (1 - report["start"]["iou"]) + (1 - report["end"]["iou"])
    s += report["start"]["drift"] + report["end"]["drift"]
    s += report["flicker"]["planted_worst"] * 4 + report["flicker"]["light_worst"] * 8
    return round(s, 4)


# ---------------------------------------------------------------- budget

def catalog_total() -> int:
    """Every mascot PNG/HEIC in the app and widget catalogs (as process_build1_art.py counts)."""
    return b1.tree_bytes(b1.APP_CATALOG / "Mascot") + b1.tree_bytes(b1.WIDGET_DIR)


def budget_report(current: int, new_bytes: int, replaced_bytes: int, px: int,
                  prefetch: int = PREFETCH_FRAMES) -> dict:
    """current = catalog bytes measured BEFORE this run wrote anything."""
    projected = current - replaced_bytes + new_bytes
    frame_mb = px * px * 4 / 1e6
    return {"current_bytes": current, "new_bytes": new_bytes, "replaced_bytes": replaced_bytes,
            "projected_bytes": projected, "limit_bytes": MASCOT_BUDGET_BYTES,
            "pass": projected <= MASCOT_BUDGET_BYTES,
            "decoded_frame_mb": round(frame_mb, 3),
            "player_peak_mb": round(frame_mb * (prefetch + 2), 2),  # window + start/end stills
            "runtime_overhead_budget_mb": RUNTIME_OVERHEAD_BUDGET_MB}


def catalog_bytes(short: str) -> int:
    return sum(p.stat().st_size for p in CLIP_DIR.glob(f"mascot_clip_{short}_*.imageset/*.heic"))


def retire_clip(short: str) -> int:
    """Delete a replaced clip's imagesets (PR M6, once the player no longer names them)."""
    import shutil

    sets = sorted(CLIP_DIR.glob(f"mascot_clip_{short}_*.imageset"))
    for iset in sets:
        shutil.rmtree(iset)
    return len(sets)


def contact_sheet(rows: list[tuple[str, list[tuple[np.ndarray, bool]]]], path: Path, cell: int = 144) -> None:
    """Founder review sheet: one labelled row per item (wrapped at 12), each frame on its app
    background (#FFF7EE day, #101413 night). JPEG: it is a review picture, not an asset."""
    from PIL import ImageDraw

    cols, label_w = 12, 150
    lines = [(label if k == 0 else "", frames[k:k + cols])
             for label, frames in rows for k in range(0, len(frames), cols)]
    sheet = Image.new("RGB", (label_w + cols * cell, len(lines) * cell), (250, 244, 236))
    draw = ImageDraw.Draw(sheet)
    for r, (label, frames) in enumerate(lines):
        y = r * cell
        draw.text((8, y + 8), label, fill=(70, 50, 40))
        for c, (f, night) in enumerate(frames):
            x = label_w + c * cell
            draw.rectangle([x, y, x + cell - 1, y + cell - 1], fill=(16, 20, 19) if night else (255, 247, 238))
            im = b1.to_image(f).convert("RGBa").resize((cell, cell), Image.LANCZOS).convert("RGBA")
            sheet.paste(im, (x, y), im)
    sheet.save(path, "JPEG", quality=86, optimize=True)


# ---------------------------------------------------------------- per take

def process_take(path: Path, spec: ClipSpec, mode: str, refs: dict[str, np.ndarray]) -> tuple[dict, list]:
    frames, fps = b1.decode_clip(path)
    idx = frame_indices(len(frames), fps, spec.fps_out, spec.duration_s)
    keyed, border = [], []
    for i in idx:
        k, frac = key_frame(frames[i].astype(np.float64) / 255.0, mode)
        keyed.append(k)
        border.append(frac)
    # Fit once on the sitting end (most reliable silhouette); the same camera for every frame.
    fit_end = 0 if spec.start in SITTING else -1
    fit_still = spec.start if fit_end == 0 else spec.end
    ref_px = refs[fit_still].shape[0]
    fit = fit_to_still(keyed[fit_end], refs[fit_still])
    canvas = [to_canvas(k, fit, NEW_CLIP_PX, ref_px) for k in keyed]
    small = {s: np.asarray(b1.to_image(r).convert("RGBa").resize((NEW_CLIP_PX,) * 2, Image.LANCZOS)
                           .convert("RGBA"), dtype=np.float64) / 255.0 for s, r in refs.items()}
    if spec.edge_fade:
        canvas = edge_fade(canvas, edge_protect([small[spec.start], small[spec.end]]))
    report = {
        "file": path.name, "sha256": b1.sha256(path), "source_frames": len(frames), "source_fps": fps,
        "frames_out": len(idx), "fps_out": spec.fps_out, "duration_s": round(len(idx) / spec.fps_out, 2),
        "frame_indices": idx, "fit": {k: round(v, 4) for k, v in fit.items()},
        "border_bg_min": round(min(border), 4),
        "start": end_match(canvas[0], small[spec.start], same_pose=True),
        "end": end_match(canvas[-1], small[spec.end], same_pose=True),
        "edge": {**edge_cut(canvas), "faded": spec.edge_fade},
        "flicker": flicker(canvas),
        "fringe": {"pass": True, "worst": 0.0},  # filled from the decoded HEIC in encode()
    }
    if min(border) < MIN_BORDER_BG:
        report["start"]["pass"] = False
        report["border_note"] = "field is not a flat key colour at the border"
    return report, canvas


def encode(canvas: list[np.ndarray], spec: ClipSpec, report: dict, write: bool) -> int:
    b1_heif()
    total, worst = 0, 0.0
    for tod in spec.appearances:
        for n, rgba in enumerate(canvas):
            data = b1.night_grade(rgba) if tod == "night" else rgba
            blob, fr, _ = b1.encode_heic(data, NEW_CLIP_HEIC_QUALITY)
            worst = max(worst, fr["layer_magenta_fraction"], fr["on_FFF7EE"], fr["on_101413"])
            report["fringe"]["pass"] &= fr["pass"]
            total += len(blob)
            if write:
                b1.write_heic_imageset(CLIP_DIR, f"mascot_clip_{spec.short}_{tod}_{n:02d}", blob)
    report["fringe"]["worst"] = round(worst, 5)
    return total


def plate_to_2048(rgb: np.ndarray) -> np.ndarray:
    """Frame plates (design/mascot/motion/frames/) are the 2048 still scaled to the frame height
    and centred on a 16:9 magenta field; undo that so a 16:9 still edit lands on the 2048 grid."""
    h, w = rgb.shape[:2]
    if h == w:
        if h == 2048:
            return rgb
        img = b1.to_image(rgb).resize((2048, 2048), Image.LANCZOS)  # e.g. a 1024 px square still
        return np.asarray(img, dtype=np.float64) / 255.0
    img = b1.to_image(rgb).resize((round(w * 2048 / h), 2048), Image.LANCZOS)
    x0 = (img.width - 2048) // 2
    return np.asarray(img.crop((x0, 0, x0 + 2048, 2048)), dtype=np.float64) / 255.0


def make_plate(rgb2048: np.ndarray, size: tuple[int, int] = (1920, 1080)) -> Image.Image:
    """A 2048 magenta still -> 16:9 Flow first/last-frame plate (still scaled to the height)."""
    w, h = size
    field = Image.new("RGB", size, (255, 0, 255))
    field.paste(b1.to_image(rgb2048).resize((h, h), Image.LANCZOS), ((w - h) // 2, 0))
    return field


def process_still(path: Path, sid: str, r1: np.ndarray, write: bool) -> tuple[dict, np.ndarray]:
    """N-still (2048 square, or a 16:9 edit of a frame plate) -> rig canvas via crop_2048 ->
    day + night @3x HEIC pose."""
    rgb = plate_to_2048(b1.load_rgb(path))
    keyed, frac = key_frame(rgb, "magenta")
    box = tuple(json.loads((b1.DESIGN_DIR / "manifest.json").read_text())["rig"]["crop_2048"])
    canvas = np.asarray(b1.resize_premultiplied(b1.crop(keyed, box), POSE_PX), dtype=np.float64) / 255.0
    _, _, _, fy1 = b1.bbox(canvas[..., 3])
    _, _, _, ry1 = b1.bbox(r1[..., 3])
    floor_drift = abs(fy1 - ry1) / POSE_PX
    out = {"file": path.name, "sha256": b1.sha256(path), "border_bg": round(frac, 4),
           "floor_drift_unit": round(floor_drift, 4), "iou_vs_R1": b1.silhouette_iou(canvas, r1),
           "pass": floor_drift <= MAX_POSE_FLOOR_DRIFT and frac >= MIN_BORDER_BG, "bytes": 0}
    for tod in ("day", "night"):
        data = b1.night_grade(canvas) if tod == "night" else canvas
        blob, fr, _ = b1.encode_heic(data, b1.POSE_HEIC_QUALITY)
        out["pass"] &= fr["pass"]
        out["bytes"] += len(blob)
        if write:
            b1.write_heic_imageset(POSE_DIR, f"mascot_pose_{STILLS[sid]}_{tod}", blob)
    return out, canvas


def process_sprite(path: Path, write: bool) -> tuple[dict, np.ndarray]:
    """N3 tiny heart (2048 magenta, centred) -> trimmed, padded square, day + night @2x/@3x PNG."""
    keyed, frac = key_frame(b1.load_rgb(path), "magenta")
    x0, y0, x1, y1 = b1.bbox(keyed[..., 3])
    side = int(max(x1 - x0, y1 - y0) * 1.12)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    square = b1.crop(keyed, (cx - side // 2, cy - side // 2, cx - side // 2 + side, cy - side // 2 + side))
    sid, name, pt = SPRITE
    out = {"file": path.name, "sha256": b1.sha256(path), "border_bg": round(frac, 4), "pt": pt,
           "pass": frac >= MIN_BORDER_BG, "bytes": 0}
    for tod in ("day", "night"):
        data = b1.night_grade(square) if tod == "night" else square
        out["pass"] &= b1.fringe_report(b1.resize_premultiplied(data, pt * 3))["pass"]
        for px in (pt * 2, pt * 3):
            buf = io.BytesIO()
            b1.resize_premultiplied(data, px).save(buf, "PNG", optimize=True)
            out["bytes"] += len(buf.getvalue())
        if write:
            b1.write_imageset(RIG_DIR, f"{name}_{tod}", {"any": data}, (pt * 2, pt * 3))
    return out, square


def rig_composite(eyes: str, tod: str) -> np.ndarray:
    """base + ears + one eye patch, as the app composes them (no warp)."""
    layers = []
    for part in ("base", "ear_left", "ear_right", eyes):
        name = f"mascot_rig_{part}_{tod}"
        img = Image.open(RIG_DIR / f"{name}.imageset/{name}@3x.png").convert("RGBA")
        layers.append(np.asarray(img, dtype=np.float64) / 255.0)
    return b1.composite(layers)


def widget_stills(write: bool, fresh: dict[str, np.ndarray] | None = None) -> dict:
    """Widget state stills as HEIC (PNG would cost ~3x and break the 12 MB cap): Any + Dark,
    @2x 160 px / @3x 240 px, into the widget extension's own catalog (it cannot read the app's).
    fresh: pose name -> day canvas processed in this run (so --check measures N1/N2 too)."""
    b1_heif()
    report: dict = {}
    for name, (kind, part) in WIDGET_STILLS.items():
        variants = {}
        for tod in ("day", "night"):
            if kind == "rig":
                variants[tod] = rig_composite(part, tod)
            elif fresh and part in fresh:
                variants[tod] = b1.night_grade(fresh[part]) if tod == "night" else fresh[part]
            else:
                src = POSE_DIR / f"mascot_pose_{part}_{tod}.imageset/mascot_pose_{part}_{tod}.heic"
                if not src.exists():
                    break
                variants[tod] = np.asarray(Image.open(src).convert("RGBA"), dtype=np.float64) / 255.0
        if len(variants) < 2:
            report[name] = {"skipped": "pose still not processed yet"}
            continue
        iset, images, total, ok = b1.WIDGET_DIR / f"{name}.imageset", [], 0, True
        for appearance, tod in (("any", "day"), ("dark", "night")):
            for scale, px in zip(("2x", "3x"), b1.WIDGET_PX):
                img = b1.resize_premultiplied(variants[tod], px)
                blob, fr, _ = b1.encode_heic(np.asarray(img, dtype=np.float64) / 255.0, WIDGET_HEIC_QUALITY)
                ok &= fr["pass"]
                total += len(blob)
                fname = f"{name}{'' if appearance == 'any' else '_dark'}@{scale}.heic"
                entry: dict = {"filename": fname, "idiom": "universal", "scale": scale}
                if appearance == "dark":
                    entry["appearances"] = [{"appearance": "luminosity", "value": "dark"}]
                images.append(entry)
                if write:
                    iset.mkdir(parents=True, exist_ok=True)
                    (iset / fname).write_bytes(blob)
        if write:
            b1.write_json(iset / "Contents.json", b1.contents(images))
        report[name] = {"bytes": total, "pass": ok}
    return report


# ---------------------------------------------------------------- run

STILL_EXT = ".png|.jpg|.jpeg|.heic|.webp"  # whatever an iPhone saves


def owned_bytes() -> int:
    """Bytes of catalog files this script (re)writes, so a second write run is not counted twice."""
    globs = [(CLIP_DIR, f"mascot_clip_{c.short}_*.imageset/*") for c in CLIPS.values()]
    globs += [(POSE_DIR, f"mascot_pose_{p}_*.imageset/*") for p in STILLS.values()]
    globs += [(RIG_DIR, f"{SPRITE[1]}_*.imageset/*"), (b1.WIDGET_DIR, "mascot_widget_*.imageset/*")]
    seen = {f for folder, g in globs for f in folder.glob(g) if f.suffix in (".png", ".heic")}
    seen = {f for f in seen if f.parent.name.removesuffix(".imageset") not in
            ("mascot_widget_idle", "mascot_widget_idle_tinted", "mascot_widget_sleep", "mascot_widget_sleep_tinted")}
    return sum(f.stat().st_size for f in seen)


CONTACT_SHEET = MOTION_DIR / "contact_sheet.jpg"


def run(src: Path, check_only: bool, mode: str, retire: bool = False) -> int:
    """retire: also delete the clips the new ones replace (V4 wake). Only in PR M6, together with
    the player change: until then today's player still plays V4 by name, and without its frames
    the day wake would become a hard cut (MascotClipPlayer.isAvailable -> no clip)."""
    b1_heif()
    baseline = catalog_total() - owned_bytes()
    refs = {s: load_ref(s, POSE_PX) for s in REF_STILLS}
    manifest: dict = {"tool": "process_motion_clips.py", "date": dt.date.today().isoformat(),
                      "decision": "FD #28", "clip_px": NEW_CLIP_PX, "stills": {}, "clips": {}}
    sheet: list[tuple[str, list[np.ndarray]]] = []
    failures: list[str] = []
    for sid in STILLS:
        found = takes(src, sid, STILL_EXT)
        if not found:
            print(f"SKIP [{sid}]: no still in {src}")
            continue
        rep, refs[sid] = process_still(found[0], sid, refs["R1"], write=not check_only)
        manifest["stills"][sid] = rep
        sheet.append((f"{sid} {STILLS[sid]} day / night", [(refs[sid], False), (b1.night_grade(refs[sid]), True)]))
        if not rep["pass"]:
            failures.append(f"{sid}: {rep}")
    sprite = takes(src, SPRITE[0], STILL_EXT)
    if sprite:
        rep, square = process_sprite(sprite[0], write=not check_only)
        manifest["sprite"] = rep
        sheet.append(("N3 heart day / night", [(square, False), (b1.night_grade(square), True)]))
        if not rep["pass"]:
            failures.append(f"{SPRITE[0]}: {rep}")
    new_bytes = replaced = 0
    for key, spec in CLIPS.items():
        found = takes(src, key, ".mp4|.mov")
        missing = [s for s in (spec.start, spec.end) if s not in refs]
        if not found or missing:
            print(f"SKIP [{key}]: {'no takes' if not found else 'missing still ' + ', '.join(missing)}")
            continue
        ranked = []
        for path in found:
            rep, canvas = process_take(path, spec, mode, refs)
            rep["bytes"] = encode(canvas, spec, rep, write=False)
            rep["score"] = score(rep)
            ranked.append((rep["score"], rep, canvas))
            failed = [k for k in CHECKS if not rep[k]["pass"]]
            print(f"  {key} {path.name}: score {rep['score']} start {rep['start']['iou']} "
                  f"end {rep['end']['iou']} edge {rep['edge']['longest_unit']} "
                  f"boil {rep['flicker']['planted_worst']} light {rep['flicker']['light_worst']}"
                  f"{' FAIL ' + ','.join(failed) if failed else ''}")
        ranked.sort(key=lambda r: r[0])
        best_score, best, canvas = ranked[0]
        if not check_only:
            encode(canvas, spec, best, write=True)
        ok = all(best[k]["pass"] for k in CHECKS)
        if not ok:
            failures.append(f"{key}: best take {best['file']} fails a check; regenerate (prompt pack §5)")
        # "id", not "key": gitleaks' generic-api-key rule reads `"key": "<id>"` as a secret.
        spec_out = {("id" if k == "key" else k): v for k, v in spec.__dict__.items()}
        manifest["clips"][key] = {"spec": spec_out, "best": best,
                                  "takes": [{"file": r[1]["file"], "score": r[0]} for r in ranked]}
        sheet.append((f"{key} {best['file'].rsplit('_', 1)[-1].split('.')[0]} (day)", [(f, False) for f in canvas]))
        new_bytes += best["bytes"]
        if spec.replaces and retire:
            replaced += catalog_bytes(spec.replaces)
            manifest["clips"][key]["retired"] = spec.replaces
            if not check_only:
                print(f"retired mascot_clip_{spec.replaces}_*: {retire_clip(spec.replaces)} imagesets")
        elif spec.replaces:
            manifest["clips"][key]["replaces_kept_until"] = "PR M6 (player switch)"
    new_bytes += sum(s["bytes"] for s in manifest["stills"].values()) + manifest.get("sprite", {}).get("bytes", 0)
    fresh = {STILLS[sid]: refs[sid] for sid in STILLS if sid in refs}
    manifest["widget_stills"] = widgets = widget_stills(write=not check_only, fresh=fresh)
    new_bytes += sum(w.get("bytes", 0) for w in widgets.values())
    failures += [f"widget still {n}: fringe" for n, w in widgets.items() if w.get("pass") is False]
    manifest["budget"] = budget = budget_report(baseline, new_bytes, replaced, NEW_CLIP_PX)
    if not budget["pass"]:
        failures.append(f"budget: {budget}")
    if not check_only:
        b1.write_json(MANIFEST, manifest)
        row = []  # the widget stills as written (decoded HEIC, what the widget draws)
        for name in WIDGET_STILLS:
            for suffix, night in (("", False), ("_dark", True)):
                path = b1.WIDGET_DIR / f"{name}.imageset/{name}{suffix}@3x.heic"
                if path.exists():
                    row.append((np.asarray(Image.open(path).convert("RGBA"), dtype=np.float64) / 255.0, night))
        sheet.insert(3, ("widget stills\n(any / dark, in\nWIDGET_STILLS order)", row))
        contact_sheet(sheet, CONTACT_SHEET)
        print(f"wrote {CONTACT_SHEET.relative_to(REPO)}")
    print(json.dumps(manifest["budget"], indent=1))
    for f in failures:
        print(f"FAIL {f}")
    print("PASS [motion-clips]" if not failures else f"FAIL [motion-clips]: {len(failures)} problem(s)")
    return 1 if failures else 0


PLATES_DIR = MOTION_DIR / "frames"


def write_plates(src: Path) -> int:
    """R1/S1 originals (art/build1-raw) -> 16:9 first/last-frame plates for Flow (JPEG q95)."""
    PLATES_DIR.mkdir(parents=True, exist_ok=True)
    for sid in ("R1", "S1"):
        path = src / f"{sid}.png"
        if not path.exists():
            print(f"FAIL [plates]: missing {path}")
            return 1
        out = PLATES_DIR / f"{sid}_plate_16x9.jpg"
        make_plate(b1.load_rgb(path)).save(out, "JPEG", quality=95, subsampling=0)
        print(f"wrote {out.relative_to(REPO)} ({out.stat().st_size // 1024} KB)")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--src", type=Path, required=True, help="folder with K*/N* raw takes (or R1/S1 for --plates)")
    ap.add_argument("--plates", action="store_true", help="write the 16:9 Flow frame plates from R1/S1")
    ap.add_argument("--check", action="store_true", help="score and check only; write nothing")
    ap.add_argument("--key", choices=("magenta", "green"), default="magenta")
    ap.add_argument("--retire-replaced", action="store_true",
                    help="PR M6 only: also delete the clips the new ones replace (V4 wake)")
    args = ap.parse_args()
    if args.plates:
        return write_plates(args.src)
    return run(args.src, args.check, args.key, args.retire_replaced)


if __name__ == "__main__":
    sys.exit(main())
