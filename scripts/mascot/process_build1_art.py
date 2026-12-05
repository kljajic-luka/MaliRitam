#!/usr/bin/env python3
"""Build #1 hedgehog art intake (Session R4 batch 1: stills + icons; R4b: clips V3, V4, poses).

Turns the founder's raw AI stills (2048 x 2048, flat #FF00FF) and icons into
checked, budgeted asset-catalog outputs. Linux-friendly: Pillow + numpy only.

Usage:
    git fetch origin art/build1-raw
    mkdir -p /tmp/build1-raw && for f in R1 R2 R3 R4 R5 R6 R7 S1 P1 P2 R8 I1_light I2_dark I3_tinted; do
        git show origin/art/build1-raw:design/mascot/incoming/build1/$f.png > /tmp/build1-raw/$f.png; done
    for f in V3_curl V4_wake; do
        git show origin/art/build1-raw:design/mascot/incoming/build1/$f.mp4 > /tmp/build1-raw/$f.mp4; done
    pip install pillow-heif   # clip frames only (HEIC with alpha); ffmpeg/ffprobe must be on PATH
    python3 scripts/mascot/process_build1_art.py --src /tmp/build1-raw          # write outputs
    python3 scripts/mascot/process_build1_art.py --src /tmp/build1-raw --check  # self-checks only

Pipeline (each step is one function below):
  1. key_magenta      colour-difference key on #FF00FF, unmix, despill, speck removal
  2. align_global     silhouette registration of each R-still to R1 (scale-matched, not
                      pixel-locked: we align, report drift outside the edit, never hard-fail on it)
  3. eye_patch        local registration on brows/face around each eye, colour-matched,
                      feathered patch; hard-fails only when the face itself does not match
  4. clean_ear        R6/R7 post-cut ears: despill + feather only the cut edges (light
                      boundary pixels; the real silhouette is closed by the dark outline)
  5. night_grade      the one documented night transform (see NIGHT_GRADE)
  6. export           common rig crop, premultiplied downscale, @2x/@3x imagesets,
                      widget (<= 240 px), Live Activity (<= 120 px), Tinted template, AppIcon
  7. self-checks      alignment, magenta fringe on #FFF7EE and #101413, budgets
  8. process_clips    V3/V4: 2-unit #FF00FF background + key, one fit of the clip camera to R1
                      (height, floor, centre), rig canvas, 12 fps on twos, HEIC with alpha,
                      fringe re-checked on the decoded HEIC
  9. process_poses    P1/P2/R8 full stills on the rig canvas, day + night, one @3x HEIC each
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import PIL

TOOL_VERSION = "1.2.0"
REPO = Path(__file__).resolve().parents[2]
APP_CATALOG = REPO / "ios/LittleRhythmApp/Resources/Assets.xcassets"
RIG_DIR = APP_CATALOG / "Mascot/Build1"
ICON_DIR = APP_CATALOG / "AppIcon.appiconset"
CLIP_DIR = RIG_DIR / "Clips"
POSE_DIR = RIG_DIR / "Poses"
WIDGET_DIR = REPO / "ios/LittleRhythmWidgets/Assets.xcassets/Mascot"
DESIGN_DIR = REPO / "design/mascot/build1"
RAW_BRANCH_PATH = "art/build1-raw:design/mascot/incoming/build1/"

MAGENTA = np.array([1.0, 0.0, 1.0])
DAY_BG = (0xFF, 0xF7, 0xEE)
NIGHT_BG = (0x10, 0x14, 0x13)

# Rig master canvas: every rig layer and S1 share one square crop of the 2048 frame so
# floor line, scale and pivots stay identical across layers (brief 1.2).
RIG_POINT_SIZE = 200  # @2x = 400 px, @3x = 600 px
WIDGET_PX = (160, 240)  # @2x, @3x (spec: <= 240 px)
LIVE_ACTIVITY_PX = (80, 120)  # @2x, @3x (spec: <= 120 px)
ICON_PX = 1024

# Eye regions in R1 2048-px coordinates (measured from R1/R5; centre x, y, radius x, y).
# The full-opacity core (r < 0.8) covers the open eye of the base completely; the outer
# 20% feathers into the face. Brows and nose stay outside so the base keeps them.
EYES = {"left": (1128, 938, 75, 55), "right": (1437, 927, 55, 50)}
EYE_SEARCH_PX = 12
EYE_RING_MAX_DIFF = 0.06  # mean |grey diff| around the eyes after local registration
GLOBAL_MAX_SHIFT_PX = 8
GLOBAL_MIN_IOU = 0.97
EAR_FEATHER_PX = 18  # cut-edge feather (2048-px space)

# One night transform for every asset (brief Part 2 "Night versions"): work in linear
# light; exposure x0.70; soft highlight knee y = x / (1 + 0.5x); warm moonlit tint
# (R 1.00, G 0.94, B 0.85); 10% desaturation toward luminance.
NIGHT_GRADE = {"exposure": 0.70, "knee": 0.5, "tint": (1.00, 0.94, 0.85), "desaturate": 0.10}

MAGENTA_EXCESS_LIMIT = 0.06  # min(R,B) - G on edge pixels
MAGENTA_EDGE_MAX_FRACTION = 0.005
MASCOT_BUDGET_BYTES = 12 * 1024 * 1024  # FD #28 / ADR-034 amendment (was 10 MB); one cap for both scripts

# Clips (R4b): 12 fps "on twos", HEIC with alpha (spec section 7 asset rule; PNG frames would be
# ~10x the budget). One @3x image per frame on the rig canvas at CLIP_POINT_SIZE (the Home hero
# slot is 92 pt, spec 88-104 pt; a 120 pt canvas holds a ~110 pt hedgehog); iOS downsamples on
# @2x devices. 4:4:4 chroma: HEIC's default 4:2:0 bleeds magenta back into the edge pixels.
CLIP_FPS = 12
CLIP_POINT_SIZE = 120
CLIP_PX = CLIP_POINT_SIZE * 3
CLIP_HEIC_QUALITY = 75
CLIP_BG_TOLERANCE = 2  # units of 255: the field decodes as #FF00FE after 4:2:0
# name: (short name, start still, end still, appearances). V3 plays at Night Calm too;
# V4 plays when a sleep timer is stopped during the day (brief), so it ships day only.
CLIPS = {
    "V3_curl": ("curl", "R1", "S1", ("day", "night")),
    "V4_wake": ("wake", "S1", "R1", ("day",)),
}

# Pose stills (R4b): full stills on the rig canvas, not rig layers. One @3x HEIC with alpha each
# (4:4:4), day + night: full-size PNGs (~3 MB) would not fit the 10 MB mascot budget.
POSE_HEIC_QUALITY = 80
POSE_MAX_FLOOR_DRIFT_PX = 8  # vs R1 in 2048 px (brief: floor line identical in every asset)
# raw name: (asset part, where it plays per the brief)
POSES = {
    "P1": ("reader", "empty Nauka states; rest pose of the reader moment (V5 skipped)"),
    "P2": ("shelter", "privacy/backup screens, empty states, gentle errors; rest pose (V6 skipped)"),
    "R8": ("wave", "onboarding + morning wave rest pose (V1 skipped)"),
}

BATCH1 = ["R1", "R2", "R3", "R4", "R5", "R6", "R7", "S1", "I1_light", "I2_dark", "I3_tinted"]
NOT_IN_BATCH1 = {
    "S2": "not processed: near-duplicate of S1, not a 2% inhale; R6 warps S1 in code",
    "V1_wave": "skipped in R4b: old failing clip; R6 animates the wave in SwiftUI from the rig stills",
    "V2_witness": "skipped in R4b: old failing clip; R6 animates it in SwiftUI from the rig stills",
    "V5_reader": "skipped in R4b: old failing clip; R6 animates it in SwiftUI from the rig stills",
    "V6_shelter": "skipped in R4b: old failing clip; R6 animates it in SwiftUI from the rig stills",
}


# ---------------------------------------------------------------- helpers

def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def load_rgb(path: Path) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.float64) / 255.0


def to_image(rgba: np.ndarray) -> Image.Image:
    arr = np.clip(np.rint(rgba * 255.0), 0, 255).astype(np.uint8)
    return Image.fromarray(arr, "RGBA" if arr.shape[-1] == 4 else "RGB")


def mask_image(mask: np.ndarray) -> Image.Image:
    return Image.fromarray(np.clip(np.rint(mask * 255), 0, 255).astype(np.uint8), "L")


def from_mask_image(img: Image.Image) -> np.ndarray:
    return np.asarray(img, dtype=np.float64) / 255.0


def grow(mask: np.ndarray, px: int) -> np.ndarray:
    """Binary dilation by roughly px pixels (square structuring element)."""
    return from_mask_image(mask_image(mask).filter(ImageFilter.MaxFilter(2 * px + 1))) > 0.5


def shrink(mask: np.ndarray, px: int) -> np.ndarray:
    return from_mask_image(mask_image(mask).filter(ImageFilter.MinFilter(2 * px + 1))) > 0.5


def blur(mask: np.ndarray, radius: float) -> np.ndarray:
    return from_mask_image(mask_image(mask).filter(ImageFilter.GaussianBlur(radius)))


def smoothstep(x: np.ndarray) -> np.ndarray:
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)


def grey(rgb: np.ndarray) -> np.ndarray:
    return rgb[..., 0] * 0.2126 + rgb[..., 1] * 0.7152 + rgb[..., 2] * 0.0722


def shift(arr: np.ndarray, dx: int, dy: int) -> np.ndarray:
    """Translate by (dx, dy) with zero fill."""
    out = np.zeros_like(arr)
    h, w = arr.shape[:2]
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    out[yd, xd] = arr[ys, xs]
    return out


def bbox(alpha: np.ndarray, thr: float = 0.5) -> tuple[int, int, int, int]:
    ys, xs = np.nonzero(alpha > thr)
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())


# ---------------------------------------------------------------- 1. key

def key_magenta(rgb: np.ndarray, keep_islands: bool = False) -> np.ndarray:
    """Colour-difference key. Every character colour has min(R,B) < G; #FF00FF has +1."""
    m = np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]
    alpha = np.clip(1.0 - (m - 0.06) / 0.88, 0.0, 1.0)
    alpha[alpha < 0.03] = 0.0
    alpha[alpha > 0.97] = 1.0
    safe = np.maximum(alpha, 1e-3)[..., None]
    color = np.clip((rgb - (1.0 - alpha)[..., None] * MAGENTA) / safe, 0.0, 1.0)
    # Despill: any leftover magenta cast is removed equally from R and B.
    excess = np.clip(np.minimum(color[..., 0], color[..., 2]) - color[..., 1], 0.0, None)
    color[..., 0] -= excess
    color[..., 2] -= excess
    if not keep_islands:
        alpha = alpha * main_component(alpha)
    color[alpha == 0] = 0.0
    return np.dstack([color, alpha])


def main_component(alpha: np.ndarray) -> np.ndarray:
    """Keep the connected body (flood fill from its deepest point); drop stray flecks."""
    solid = alpha > 0.02
    core = shrink(solid, 12)
    if not core.any():
        core = solid
    ys, xs = np.nonzero(core)
    seed = (int(xs[len(xs) // 2]), int(ys[len(ys) // 2]))
    img = mask_image(solid.astype(np.float64)).copy()  # fromarray images are read-only views
    ImageDraw.floodfill(img, seed, 128)
    return (np.asarray(img) == 128).astype(np.float64)


# ---------------------------------------------------------------- 2. global alignment

def align_global(ref_alpha: np.ndarray, alpha: np.ndarray) -> dict:
    """Integer translation maximising silhouette IoU: coarse (/4) then fine (+-3)."""
    def iou(a: np.ndarray, b: np.ndarray) -> float:
        return float((a & b).sum() / max((a | b).sum(), 1))

    ra, ta = ref_alpha > 0.5, alpha > 0.5
    small_r, small_t = ra[::4, ::4], ta[::4, ::4]
    best = max(((iou(small_r, shift(small_t, dx, dy)), dx, dy)
                for dx in range(-6, 7) for dy in range(-6, 7)))
    cx, cy = best[1] * 4, best[2] * 4
    best = max(((iou(ra, shift(ta, cx + dx, cy + dy)), cx + dx, cy + dy)
                for dx in range(-3, 4) for dy in range(-3, 4)))
    return {"dx": best[1], "dy": best[2], "iou": round(best[0], 4)}


def drift_outside(ref: np.ndarray, other: np.ndarray, exclude: np.ndarray) -> float:
    body = (ref[..., 3] > 0.99) & (other[..., 3] > 0.99) & ~exclude
    return round(float(np.abs(ref[..., :3] - other[..., :3]).mean(-1)[body].mean()), 4)


# ---------------------------------------------------------------- 3. eye patches

def ellipse_r(shape: tuple[int, int], cx: float, cy: float, rx: float, ry: float) -> np.ndarray:
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    return np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)


def eye_patch(base: np.ndarray, target: np.ndarray) -> tuple[np.ndarray | None, dict]:
    """Feathered eye layer from `target`, registered and colour-matched onto `base`."""
    h, w = base.shape[:2]
    layer = np.zeros_like(base)
    report: dict = {}
    ok = True
    bg, tg = grey(base[..., :3]), grey(target[..., :3])
    bg = from_mask_image(mask_image(bg).filter(ImageFilter.GaussianBlur(1.5)))
    tg = from_mask_image(mask_image(tg).filter(ImageFilter.GaussianBlur(1.5)))
    for name, (cx, cy, rx, ry) in EYES.items():
        r = ellipse_r((h, w), cx, cy, rx, ry)
        # Registration window: everything within 2.2 radii except the eye itself.
        ring = (r > 1.0) & (r < 2.2) & (base[..., 3] > 0.99)
        y0, y1 = int(cy - 2.4 * ry), int(cy + 2.4 * ry)
        x0, x1 = int(cx - 2.4 * rx), int(cx + 2.4 * rx)
        win = ring[y0:y1, x0:x1]
        bwin = bg[y0:y1, x0:x1]
        best = (9.0, 0, 0)
        for dy in range(-EYE_SEARCH_PX, EYE_SEARCH_PX + 1):
            for dx in range(-EYE_SEARCH_PX, EYE_SEARCH_PX + 1):
                twin = tg[y0 - dy:y1 - dy, x0 - dx:x1 - dx]
                d = float(np.abs(bwin - twin)[win].mean())
                if d < best[0]:
                    best = (d, dx, dy)
        diff, dx, dy = best
        moved = shift(target, dx, dy)
        feather = 1.0 - smoothstep((r - 0.8) / 0.2)
        near = (r > 0.8) & (r < 1.3) & (base[..., 3] > 0.99) & (moved[..., 3] > 0.99)
        offset = base[..., :3][near].mean(0) - moved[..., :3][near].mean(0)
        patch_rgb = np.clip(moved[..., :3] + offset, 0.0, 1.0)
        a = feather * moved[..., 3] * base[..., 3]
        layer[..., :3] = np.where((a > 0)[..., None], patch_rgb, layer[..., :3])
        layer[..., 3] = np.maximum(layer[..., 3], a)
        passed = diff <= EYE_RING_MAX_DIFF and max(abs(dx), abs(dy)) < EYE_SEARCH_PX
        ok &= passed
        report[name] = {"dx": dx, "dy": dy, "ring_diff": round(diff, 4),
                        "colour_offset": [round(float(v), 4) for v in offset], "pass": passed}
    return (layer if ok else None), report


# ---------------------------------------------------------------- 4. ears

def clean_ear(ear: np.ndarray) -> tuple[np.ndarray, dict]:
    """Feather only the post-cut edges and soften stepped edges.

    The natural ear silhouette is closed by the dark outline, so a boundary pixel that is
    light (cream stem, peach inner ear, spine flecks) can only be a hand cut from R1. Those
    cut edges fade over EAR_FEATHER_PX so the stem blends into the head; outline stays crisp.
    """
    solid = ear[..., 3] > 0.5
    boundary = solid & grow(~solid, 2)
    light = solid & (grey(ear[..., :3]) > 0.40)
    light = grow(shrink(light, 3), 3)  # opening: drop the thin light antialias rim of the outline
    cut_front = boundary & light
    # Distance (in px) from the cut, by repeated 3x3 dilation inside a tight crop.
    x0, y0, x1, y1 = bbox(ear[..., 3], 0.02)
    pad = EAR_FEATHER_PX + 4
    sl = (slice(max(y0 - pad, 0), y1 + pad), slice(max(x0 - pad, 0), x1 + pad))
    front = cut_front[sl]
    dist = np.full(front.shape, float(EAR_FEATHER_PX))
    dist[front] = 0.0
    reach = front.copy()
    for step in range(1, EAR_FEATHER_PX + 1):
        reach = grow(reach, 1)
        dist[reach & (dist > step)] = step
    fade = np.ones(ear.shape[:2])
    fade[sl] = smoothstep(dist / EAR_FEATHER_PX)
    out = ear.copy()
    out[..., 3] = ear[..., 3] * fade
    # Soften hard binary (non-antialiased) natural edges by ~1 px before downscale.
    out[..., 3] = np.minimum(out[..., 3], blur(out[..., 3], 1.0) * 1.15)
    out[..., :3][out[..., 3] == 0] = 0.0
    ys, xs = np.nonzero(cut_front)
    pivot = (float(xs.mean()), float(ys.mean())) if len(xs) else (float(x0), float(y1))
    return out, {"cut_edge_px": int(cut_front.sum()), "pivot_2048": [round(pivot[0], 1), round(pivot[1], 1)]}


# ---------------------------------------------------------------- 5. night grade

def srgb_to_linear(c: np.ndarray) -> np.ndarray:
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def linear_to_srgb(c: np.ndarray) -> np.ndarray:
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def night_grade(rgba: np.ndarray) -> np.ndarray:
    g = NIGHT_GRADE
    lin = srgb_to_linear(rgba[..., :3]) * g["exposure"]
    lin = lin / (1.0 + g["knee"] * lin)
    lin = lin * np.array(g["tint"])
    lum = (lin * np.array([0.2126, 0.7152, 0.0722])).sum(-1, keepdims=True)
    lin = lin * (1 - g["desaturate"]) + lum * g["desaturate"]
    out = rgba.copy()
    out[..., :3] = linear_to_srgb(lin)
    return out


# ---------------------------------------------------------------- 6. export

def rig_crop(alphas: list[np.ndarray]) -> tuple[int, int, int, int]:
    boxes = [bbox(a) for a in alphas]
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    side = max(x1 - x0, y1 - y0) + 2 * 48
    side += side % 2
    cx = (x0 + x1) // 2
    top = y1 + 48 - side  # floor sits 48 px above the bottom edge of the crop
    return cx - side // 2, top, cx + side // 2, top + side


def resize_premultiplied(rgba: np.ndarray, size: int) -> Image.Image:
    img = to_image(rgba).convert("RGBa").resize((size, size), Image.LANCZOS)
    return img.convert("RGBA")


def write_png(img: Image.Image, path: Path) -> int:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, "PNG", optimize=True)
    return path.stat().st_size


def contents(images: list[dict], template: bool = False) -> dict:
    body: dict = {"images": images, "info": {"author": "xcode", "version": 1}}
    if template:
        body["properties"] = {"template-rendering-intent": "template"}
    return body


def write_json(path: Path, body: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(body, indent=2) + "\n")


def write_imageset(folder: Path, name: str, variants: dict[str, np.ndarray], sizes: tuple[int, int],
                   template: bool = False) -> dict:
    """variants: {"any": rgba} or {"any": day, "dark": night}; sizes = (@2x px, @3x px)."""
    iset = folder / f"{name}.imageset"
    images, total = [], 0
    for appearance, rgba in variants.items():
        for scale, px in zip(("2x", "3x"), sizes):
            suffix = "" if appearance == "any" else f"_{appearance}"
            fname = f"{name}{suffix}@{scale}.png"
            total += write_png(resize_premultiplied(rgba, px), iset / fname)
            entry: dict = {"filename": fname, "idiom": "universal", "scale": scale}
            if appearance == "dark":
                entry["appearances"] = [{"appearance": "luminosity", "value": "dark"}]
            images.append(entry)
    write_json(iset / "Contents.json", contents(images, template))
    return {"imageset": str(iset.relative_to(REPO)), "bytes": total, "px": list(sizes)}


def silhouette(rgba: np.ndarray) -> np.ndarray:
    """Tinted/accented template: white, alpha keeps a little inner light/dark detail."""
    light = grey(rgba[..., :3])
    a = rgba[..., 3] * (0.35 + 0.65 * smoothstep((light - 0.15) / 0.75))
    return np.dstack([np.ones(rgba.shape[:2] + (3,)), a])


def crop(rgba: np.ndarray, box: tuple[int, int, int, int]) -> np.ndarray:
    x0, y0, x1, y1 = box
    h, w = rgba.shape[:2]
    out = np.zeros((y1 - y0, x1 - x0, rgba.shape[2]))
    sx0, sy0, sx1, sy1 = max(x0, 0), max(y0, 0), min(x1, w), min(y1, h)
    out[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = rgba[sy0:sy1, sx0:sx1]
    return out


def composite(layers: list[np.ndarray]) -> np.ndarray:
    out = np.zeros_like(layers[0])
    for layer in layers:
        a = layer[..., 3:4]
        out_a = a + out[..., 3:4] * (1 - a)
        rgb = layer[..., :3] * a + out[..., :3] * out[..., 3:4] * (1 - a)
        out[..., :3] = np.where(out_a > 0, rgb / np.maximum(out_a, 1e-6), 0)
        out[..., 3:4] = out_a
    return out


def normalise_icon_bg(rgb: np.ndarray, target: tuple[int, int, int], flatten: float) -> tuple[np.ndarray, dict]:
    """Shift the generated background to the spec colour, flattening its noise."""
    border = np.concatenate([rgb[:48].reshape(-1, 3), rgb[-48:].reshape(-1, 3),
                             rgb[:, :48].reshape(-1, 3), rgb[:, -48:].reshape(-1, 3)])
    bg = np.median(border, 0)
    noise = float(border.std(0).mean())
    t = np.array(target) / 255.0
    d = np.abs(rgb - bg).max(-1)
    w = 1.0 - smoothstep((d - 0.04) / 0.08)
    shifted = rgb + (t - bg) * w[..., None]
    out = shifted * (1 - flatten * w[..., None]) + t * (flatten * w[..., None])
    return np.clip(out, 0, 1), {"bg_before": "#%02X%02X%02X" % tuple(np.rint(bg * 255).astype(int)),
                                "bg_after": "#%02X%02X%02X" % target, "bg_noise_before": round(noise, 4)}


def subject_width(rgb: np.ndarray, bg: tuple[int, int, int]) -> float:
    d = np.abs(rgb - np.array(bg) / 255.0).max(-1) > 0.12
    cols = np.nonzero(d[int(rgb.shape[0] * 0.25):].any(0))[0]
    return round(float((cols.max() - cols.min()) / rgb.shape[1]), 3) if len(cols) else 0.0


# ---------------------------------------------------------------- 7. checks

def fringe_report(rgba_img: Image.Image) -> dict:
    a = np.asarray(rgba_img, dtype=np.float64) / 255.0
    alpha = a[..., 3]
    edge = (alpha > 0.1) & (alpha < 0.9)
    excess = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    frac_layer = float((excess[edge] > MAGENTA_EXCESS_LIMIT).mean()) if edge.any() else 0.0
    result = {"edge_px": int(edge.sum()), "layer_magenta_fraction": round(frac_layer, 5)}
    for label, bgc in (("on_FFF7EE", DAY_BG), ("on_101413", NIGHT_BG)):
        comp = a[..., :3] * alpha[..., None] + (np.array(bgc) / 255.0) * (1 - alpha[..., None])
        ex = np.minimum(comp[..., 0], comp[..., 2]) - comp[..., 1]
        result[label] = round(float((ex[edge] > MAGENTA_EXCESS_LIMIT).mean()) if edge.any() else 0.0, 5)
    result["pass"] = max(frac_layer, result["on_FFF7EE"], result["on_101413"]) <= MAGENTA_EDGE_MAX_FRACTION
    return result


def tree_bytes(folder: Path) -> int:
    if not folder.exists():
        return 0
    return sum(p.stat().st_size for p in folder.rglob("*") if p.suffix in (".png", ".heic"))


# ---------------------------------------------------------------- 8. clips (R4b)

def decode_clip(path: Path) -> tuple[np.ndarray, float]:
    """All frames as uint8 RGB (full-range decode) and the source frame rate."""
    probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                            "stream=width,height,r_frame_rate", "-of", "json", str(path)],
                           capture_output=True, check=True, text=True)
    st = json.loads(probe.stdout)["streams"][0]
    num, den = (int(v) for v in st["r_frame_rate"].split("/"))
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-an", "-f", "rawvideo",
                          "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(-1, st["height"], st["width"], 3), num / den


def on_twos(n: int, src_fps: float) -> list[int]:
    """12 fps 'on twos' frame indices; always keeps the last frame so the clip lands on its pose."""
    step = max(int(round(src_fps / CLIP_FPS)), 1)
    return sorted(set(range(0, n, step)) | {n - 1})


def key_clip_frame(rgb8: np.ndarray) -> tuple[np.ndarray, float]:
    """key_magenta plus a hard background: every pixel within CLIP_BG_TOLERANCE units of #FF00FF
    (H.264 4:2:0 decodes the field as #FF00FE) is fully transparent."""
    d = np.abs(rgb8.astype(np.int16) - np.array([255, 0, 255], np.int16)).max(-1)
    bg = d <= CLIP_BG_TOLERANCE
    keyed = key_magenta(rgb8.astype(np.float64) / 255.0)
    keyed[bg] = 0.0
    border = np.concatenate([bg[:16].ravel(), bg[-16:].ravel(), bg[:, :16].ravel(), bg[:, -16:].ravel()])
    return keyed, float(border.mean())


def clip_to_canvas(rgba: np.ndarray, fit: dict, box: tuple[int, int, int, int], px: int) -> np.ndarray:
    """Map a keyed clip frame onto the rig canvas (crop_2048 `box`) at `px` square.

    fit: clip px -> 2048 px, X = s * x + tx. Premultiplied, rendered at 2x then Lanczos-downscaled.
    """
    side = box[2] - box[0]
    big = 2 * px
    k = side / (big * fit["scale"])
    data = (k, 0.0, (box[0] - fit["tx"]) / fit["scale"], 0.0, k, (box[1] - fit["ty"]) / fit["scale"])
    img = to_image(rgba).convert("RGBa").transform((big, big), Image.AFFINE, data, Image.BICUBIC)
    img = img.resize((px, px), Image.LANCZOS).convert("RGBA")
    return np.asarray(img, dtype=np.float64) / 255.0


def match_to_still(frame: np.ndarray, still: np.ndarray) -> dict:
    """Scale (about the floor-centre point) and unit offset that put the frame's silhouette on
    the still's: R6 eases this during the crossfade so the size does not pop."""
    fx0, fy0, fx1, fy1 = bbox(frame[..., 3])
    sx0, sy0, sx1, sy1 = bbox(still[..., 3])
    n = frame.shape[0]
    return {"scale": round((sy1 - sy0) / max(fy1 - fy0, 1), 4),
            "anchor_unit": [round((fx0 + fx1) / 2 / n, 4), round(fy1 / n, 4)],
            "offset_unit": [round(((sx0 + sx1) - (fx0 + fx1)) / 2 / n, 4), round((sy1 - fy1) / n, 4)]}


def silhouette_iou(a: np.ndarray, b: np.ndarray) -> float:
    ma, mb = a[..., 3] > 0.5, b[..., 3] > 0.5
    return round(float((ma & mb).sum() / max((ma | mb).sum(), 1)), 4)


def encode_heic(rgba: np.ndarray, quality: int) -> tuple[bytes, dict, float]:
    """HEIC with alpha, 4:4:4 (4:2:0 bleeds magenta back into edges); fringe and alpha error are
    measured on the decoded image, i.e. what the app will actually draw."""
    import io
    buf = io.BytesIO()
    to_image(rgba).save(buf, "HEIF", quality=quality, chroma=444)
    decoded = Image.open(io.BytesIO(buf.getvalue())).convert("RGBA")
    err = float(np.abs(np.asarray(decoded, dtype=np.float64)[..., 3] / 255.0 - rgba[..., 3]).mean())
    return buf.getvalue(), fringe_report(decoded), err


def write_heic_imageset(folder: Path, name: str, data: bytes) -> None:
    iset = folder / f"{name}.imageset"
    iset.mkdir(parents=True, exist_ok=True)
    (iset / f"{name}.heic").write_bytes(data)
    write_json(iset / "Contents.json", contents([{"filename": f"{name}.heic", "idiom": "universal", "scale": "3x"}]))


def process_poses(src: Path, r1: np.ndarray, box: tuple[int, int, int, int],
                  check_only: bool) -> tuple[dict, list[dict], dict, list[str]]:
    """P1/P2/R8 -> one @3x HEIC-with-alpha still each (day + night) on the rig canvas."""
    import pillow_heif  # dev-machine only; never shipped in the app
    pillow_heif.register_heif_opener()
    items: dict = {}
    outputs: list[dict] = []
    previews: dict = {}
    failures: list[str] = []
    rx0, _, rx1, ry1 = bbox(r1[..., 3])
    px = RIG_POINT_SIZE * 3
    for n, (part, where) in POSES.items():
        rgb = load_rgb(src / f"{n}.png")
        keyed = key_magenta(rgb)
        dropped = int(((key_magenta(rgb, keep_islands=True)[..., 3] - keyed[..., 3]) > 0.5).sum())
        x0, y0, x1, y1 = bbox(keyed[..., 3])
        floor_drift = int(y1 - ry1)
        if abs(floor_drift) > POSE_MAX_FLOOR_DRIFT_PX:
            failures.append(f"{n}: floor {floor_drift:+d} px vs R1 (limit {POSE_MAX_FLOOR_DRIFT_PX})")
        if dropped:
            failures.append(f"{n}: key dropped {dropped} px of detached art (props must touch the body)")
        canvas = crop(keyed, box)
        total, worst, worst_err = 0, 0.0, 0.0
        names = []
        for tod, data in (("day", canvas), ("night", night_grade(canvas))):
            name = f"mascot_pose_{part}_{tod}"
            arr = np.asarray(resize_premultiplied(data, px), dtype=np.float64) / 255.0
            blob, fr, err = encode_heic(arr, POSE_HEIC_QUALITY)
            if not fr["pass"]:
                failures.append(f"{name}: magenta fringe {fr}")
            worst = max(worst, fr["layer_magenta_fraction"], fr["on_FFF7EE"], fr["on_101413"])
            worst_err = max(worst_err, err)
            total += len(blob)
            names.append(name)
            if not check_only:
                write_heic_imageset(POSE_DIR, name, blob)
                outputs.append({"name": name, "imageset": str((POSE_DIR / f"{name}.imageset").relative_to(REPO)),
                                "bytes": len(blob), "px": px, "scale": "3x", "format": "HEIC (alpha)",
                                "from": n, "fringe": fr})
        items[n] = {"source": RAW_BRANCH_PATH + f"{n}.png", "sha256": sha256(src / f"{n}.png"),
                    "height_pct": round((y1 - y0) / 20.48, 1), "floor_pct": round(y1 / 20.48, 1),
                    "centre_x_pct": round((x0 + x1) / 2 / 20.48, 1), "floor_drift_vs_R1_px": floor_drift,
                    "centre_drift_vs_R1_px": int((x0 + x1) / 2 - (rx0 + rx1) / 2),
                    "silhouette_iou_vs_R1": silhouette_iou(keyed, r1), "dropped_island_px": dropped,
                    "assets": names, "where": where, "bytes": total,
                    "fringe_worst_fraction": round(worst, 5), "heic_alpha_mean_abs_err": round(worst_err, 4),
                    "decision": "accepted (pending founder visual approval)"}
        previews[part] = canvas
    if not check_only:
        write_json(POSE_DIR / "Contents.json", {"info": {"author": "xcode", "version": 1}})
    meta = {"point_size": RIG_POINT_SIZE, "px": px, "canvas": "same crop_2048 as the rig (no offset)",
            "heic_quality": POSE_HEIC_QUALITY, "heic_chroma": "444",
            "note": "Full stills, not rig layers: they sit at the same 72/88 lock as R1, so R6 can "
                    "crossfade rig <-> pose in place. Not pixel edits of R1 (face/spines drift).",
            "previews": previews}
    return items, outputs, meta, failures


def process_clips(src: Path, r1: np.ndarray, s1: np.ndarray, box: tuple[int, int, int, int],
                  check_only: bool) -> tuple[dict, list[dict], dict, list[str]]:
    """V3/V4 -> 12 fps HEIC-with-alpha frame imagesets on the rig canvas (spec section 7)."""
    try:
        import pillow_heif  # dev-machine only; never shipped in the app
    except ImportError:
        return {}, [], {}, ["clips: pip install pillow-heif (HEIC with alpha encoder) and rerun"]
    pillow_heif.register_heif_opener()

    side = box[2] - box[0]
    items: dict = {}
    outputs: list[dict] = []
    previews: dict = {}
    failures: list[str] = []
    r1_x0, r1_y0, r1_x1, r1_y1 = bbox(r1[..., 3])
    still_px = CLIP_PX
    r1_c = np.asarray(resize_premultiplied(crop(r1, box), still_px), dtype=np.float64) / 255.0
    s1_c = np.asarray(resize_premultiplied(crop(s1, box), still_px), dtype=np.float64) / 255.0

    decoded = {}
    for name in CLIPS:
        path = src / f"{name}.mp4"
        if not path.exists():
            failures.append(f"clips: missing {path}")
            return {}, [], {}, failures
        decoded[name] = decode_clip(path)

    # One shared camera: both clips sit at the same scale/floor (raw README), so fit the
    # sitting pose (V3 first frame, V4 last frame) to R1 height, floor and centre once.
    sit = [key_clip_frame(decoded["V3_curl"][0][0])[0], key_clip_frame(decoded["V4_wake"][0][-1])[0]]
    boxes = [bbox(k[..., 3]) for k in sit]
    clip_h = np.mean([b[3] - b[1] for b in boxes])
    clip_floor = np.mean([b[3] for b in boxes])
    clip_cx = np.mean([(b[0] + b[2]) / 2 for b in boxes])
    scale = (r1_y1 - r1_y0) / clip_h
    fit = {"scale": round(float(scale), 5), "tx": round(float((r1_x0 + r1_x1) / 2 - scale * clip_cx), 2),
           "ty": round(float(r1_y1 - scale * clip_floor), 2),
           "clip_sit_height_pct": round(float(clip_h / decoded["V3_curl"][0].shape[1] * 100), 1),
           "clip_sit_floor_pct": round(float(clip_floor / decoded["V3_curl"][0].shape[1] * 100), 1)}

    for name, (frames, fps) in decoded.items():
        short, start_still, end_still, tods = CLIPS[name]
        idx = on_twos(len(frames), fps)
        canvas, border_bg = [], []
        for i in idx:
            keyed, bfrac = key_clip_frame(frames[i])
            border_bg.append(bfrac)
            canvas.append(clip_to_canvas(keyed, fit, box, CLIP_PX))
        stills = {"R1": r1_c, "S1": s1_c}
        first_iou = silhouette_iou(canvas[0], stills[start_still])
        last_iou = silhouette_iou(canvas[-1], stills[end_still])
        frame_bytes, worst_fringe, worst_alpha_err = 0, 0.0, 0.0
        sets = []
        for tod in tods:
            for n, rgba in enumerate(canvas):
                data = night_grade(rgba) if tod == "night" else rgba
                blob, fr, err = encode_heic(data, CLIP_HEIC_QUALITY)
                worst_fringe = max(worst_fringe, fr["layer_magenta_fraction"], fr["on_FFF7EE"], fr["on_101413"])
                worst_alpha_err = max(worst_alpha_err, err)
                if not fr["pass"]:
                    failures.append(f"{name} {tod} frame {n}: magenta fringe {fr}")
                frame_bytes += len(blob)
                if not check_only:
                    write_heic_imageset(CLIP_DIR, f"mascot_clip_{short}_{tod}_{n:02d}", blob)
            sets.append(f"mascot_clip_{short}_{tod}_00..{len(canvas) - 1:02d}")
        if min(border_bg) < 0.99:
            failures.append(f"{name}: background not within {CLIP_BG_TOLERANCE} units of #FF00FF at the border")
        items[name] = {
            "source": RAW_BRANCH_PATH + f"{name}.mp4", "sha256": sha256(src / f"{name}.mp4"),
            "source_frames": len(frames), "source_fps": fps, "frames_12fps": len(idx), "frame_indices": idx,
            "duration_12fps_s": round(len(idx) / CLIP_FPS, 2), "start_still": start_still,
            "end_still": end_still, "start_silhouette_iou": first_iou, "end_silhouette_iou": last_iou,
            "start_match_to_still": match_to_still(canvas[0], stills[start_still]),
            "end_match_to_still": match_to_still(canvas[-1], stills[end_still]),
            "border_bg_within_tolerance_min": round(min(border_bg), 4),
            "fringe_worst_fraction": round(worst_fringe, 5), "heic_alpha_mean_abs_err": round(worst_alpha_err, 4),
            "appearances": list(tods), "bytes": frame_bytes,
            "decision": "accepted (pending founder visual approval); R6 crossfades the first and last "
                        f"frames into {start_still}/{end_still}",
        }
        outputs.append({"name": name, "imagesets": sets, "folder": str(CLIP_DIR.relative_to(REPO)),
                        "px": CLIP_PX, "scale": "3x", "format": "HEIC (alpha)", "bytes": frame_bytes})
        previews[name] = canvas
    if not check_only:
        write_json(CLIP_DIR / "Contents.json", {"info": {"author": "xcode", "version": 1}})
    meta = {"fps": CLIP_FPS, "point_size": CLIP_POINT_SIZE, "px": CLIP_PX, "fit_clip_to_2048": fit,
            "canvas": "same crop_2048 as the rig: frames line up with R1/S1 with no offset",
            "bg_tolerance_units": CLIP_BG_TOLERANCE, "heic_quality": CLIP_HEIC_QUALITY, "heic_chroma": "444",
            "crossfade_note": "Grok V3/V4 are a close cousin of R1/S1, not pixel-identical. R6: crossfade "
                              "the first frame in from the start still and the last frame out to the end "
                              "still (about 2 frames / 160 ms each), then hold the still. The sitting ends "
                              "already match R1 (IoU ~0.99). The curled ends are a smaller ball than S1: "
                              "during that crossfade, ease the frame by items.<clip>.*_match_to_still "
                              "(scale about anchor_unit, then offset_unit) so the size does not pop.",
            "previews": previews}
    return items, outputs, meta, failures


# ---------------------------------------------------------------- contact sheet

def tile(img: Image.Image, bgc: tuple[int, int, int], size: int, label: str) -> Image.Image:
    canvas = Image.new("RGB", (size, size + 22), (255, 255, 255))
    inner = Image.new("RGBA", (size, size), bgc + (255,))
    im = img.convert("RGBA").copy()
    im.thumbnail((size, size), Image.LANCZOS)
    inner.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2))
    canvas.paste(inner.convert("RGB"), (0, 0))
    ImageDraw.Draw(canvas).text((4, size + 5), label, fill=(40, 40, 40))
    return canvas


def contact_sheet(rows: list[list[tuple[str, Image.Image, tuple[int, int, int]]]], path: Path) -> None:
    size, gap = 220, 8
    cols = max(len(r) for r in rows)
    sheet = Image.new("RGB", (cols * (size + gap) + gap, len(rows) * (size + 22 + gap) + gap), (236, 233, 228))
    for ri, row in enumerate(rows):
        for ci, (label, img, bgc) in enumerate(row):
            sheet.paste(tile(img, bgc, size, label), (gap + ci * (size + gap), gap + ri * (size + 22 + gap)))
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path, "PNG", optimize=True)


# ---------------------------------------------------------------- main

def run(src: Path, check_only: bool, date: str) -> int:
    missing = [n for n in BATCH1 if not (src / f"{n}.png").exists()]
    missing += [f"{n}.mp4" for n in CLIPS if not (src / f"{n}.mp4").exists()]
    missing += [f"{n}.png" for n in POSES if not (src / f"{n}.png").exists()]
    if missing:
        print(f"FAIL missing sources in {src}: {', '.join(missing)}")
        return 2
    hashes = {n: sha256(src / f"{n}.png") for n in BATCH1}
    raw = {n: load_rgb(src / f"{n}.png") for n in BATCH1}
    keyed = {n: key_magenta(raw[n]) for n in ["R1", "R2", "R3", "R4", "R5", "S1"]}
    keyed["R6"] = key_magenta(raw["R6"], keep_islands=False)
    keyed["R7"] = key_magenta(raw["R7"], keep_islands=False)
    failures: list[str] = []
    items: dict[str, dict] = {}

    r1 = keyed["R1"]
    for n in ["R1", "R2", "R3", "R4", "R5", "S1"]:
        x0, y0, x1, y1 = bbox(keyed[n][..., 3])
        items[n] = {"source": RAW_BRANCH_PATH + f"{n}.png", "sha256": hashes[n],
                    "height_pct": round((y1 - y0) / 20.48, 1), "floor_pct": round(y1 / 20.48, 1),
                    "centre_x_pct": round((x0 + x1) / 2 / 20.48, 1)}

    # 2. global alignment of R-stills to R1
    eye_zone = np.zeros(r1.shape[:2], bool)
    for cx, cy, rx, ry in EYES.values():
        eye_zone |= ellipse_r(r1.shape[:2], cx, cy, rx, ry) < 1.3
    aligned = {"R1": r1}
    for n in ["R2", "R3", "R4", "R5"]:
        g = align_global(r1[..., 3], keyed[n][..., 3])
        aligned[n] = shift(keyed[n], g["dx"], g["dy"])
        g["drift_outside_eyes"] = drift_outside(r1, aligned[n], eye_zone)
        g["pass"] = max(abs(g["dx"]), abs(g["dy"])) <= GLOBAL_MAX_SHIFT_PX and g["iou"] >= GLOBAL_MIN_IOU
        items[n]["align_to_R1"] = g
        if not g["pass"]:
            failures.append(f"{n}: global alignment to R1 failed {g}")

    base = aligned["R5"]

    # 3. eye patches on the clean plate
    layers: dict[str, np.ndarray] = {}
    for n, part in (("R2", "eyes_half"), ("R3", "eyes_closed"), ("R4", "eyes_happy")):
        layer, rep = eye_patch(base, aligned[n])
        items[n]["eye_patch"] = rep
        if layer is None:
            items[n]["decision"] = ("rejected for rig: face does not register to R1/R5 "
                                    "(head turned, eyes moved); regenerate as an edit of R1")
            print(f"REJECT {n}: {rep}")
        else:
            layers[part] = layer
            items[n]["decision"] = "accepted (pending founder visual approval)"

    # 4. ears
    ear_meta = {}
    for n, part in (("R6", "ear_left"), ("R7", "ear_right")):
        ear, meta = clean_ear(keyed[n])
        layers[part] = ear
        ear_meta[part] = meta
        x0, y0, x1, y1 = bbox(keyed[n][..., 3])
        items[n] = {"source": RAW_BRANCH_PATH + f"{n}.png", "sha256": hashes[n],
                    "bbox_2048": [x0, y0, x1, y1], **meta,
                    "decision": "accepted (pending founder visual approval)"}

    layers["base"] = base
    layers["idle"] = r1
    layers["sleep"] = keyed["S1"]
    for n in ("R1", "R5", "S1"):
        items[n]["decision"] = "accepted (pending founder visual approval)"

    box = rig_crop([r1[..., 3], base[..., 3], keyed["S1"][..., 3]])
    side = box[2] - box[0]

    def to_rig(px_xy: tuple[float, float]) -> list[float]:
        return [round((px_xy[0] - box[0]) / side, 4), round((px_xy[1] - box[1]) / side, 4)]

    rig = {k: crop(v, box) for k, v in layers.items()}
    rig_night = {k: night_grade(v) for k, v in rig.items()}

    outputs: list[dict] = []
    fringe: dict[str, dict] = {}
    rig_sizes = (RIG_POINT_SIZE * 2, RIG_POINT_SIZE * 3)
    source_of = {"base": "R5", "idle": "R1", "sleep": "S1", "ear_left": "R6", "ear_right": "R7",
                 "eyes_half": "R2", "eyes_closed": "R3", "eyes_happy": "R4"}
    for part in ["idle", "base", "ear_left", "ear_right", "eyes_half", "eyes_closed", "eyes_happy", "sleep"]:
        if part not in rig:
            continue
        for tod, data in (("day", rig[part]), ("night", rig_night[part])):
            name = f"mascot_rig_{part}_{tod}"
            img3 = resize_premultiplied(data, rig_sizes[1])
            fringe[name] = fringe_report(img3)
            if not fringe[name]["pass"]:
                failures.append(f"{name}: magenta fringe {fringe[name]}")
            if not check_only:
                info = write_imageset(RIG_DIR, name, {"any": data}, rig_sizes)
                outputs.append({**info, "name": name, "from": source_of[part], "fringe": fringe[name]})

    # Extension assets (widgets <= 240 px, Live Activity <= 120 px, Tinted template).
    ext = {
        "mascot_widget_idle": ({"any": rig["idle"], "dark": rig_night["idle"]}, WIDGET_PX, False, "R1"),
        "mascot_widget_sleep": ({"any": rig["sleep"], "dark": rig_night["sleep"]}, WIDGET_PX, False, "S1"),
        "mascot_widget_idle_tinted": ({"any": silhouette(rig["idle"])}, WIDGET_PX, True, "R1"),
        "mascot_widget_sleep_tinted": ({"any": silhouette(rig["sleep"])}, WIDGET_PX, True, "S1"),
        "mascot_liveactivity_sleep": ({"any": rig["sleep"], "dark": rig_night["sleep"]}, LIVE_ACTIVITY_PX, False, "S1"),
    }
    if not check_only:
        for name, (variants, sizes, template, src_name) in ext.items():
            info = write_imageset(WIDGET_DIR, name, variants, sizes, template)
            outputs.append({**info, "name": name, "from": src_name})

    # AppIcon (2048 -> 1024, spec backgrounds, no alpha).
    icon_specs = {
        "I1_light": ("AppIcon-1024.png", DAY_BG, 0.0, None),
        "I2_dark": ("AppIcon-Dark-1024.png", NIGHT_BG, 0.85, "dark"),
        "I3_tinted": ("AppIcon-Tinted-1024.png", (0, 0, 0), 0.85, "tinted"),
    }
    icon_imgs: dict[str, Image.Image] = {}
    icon_entries = []
    for n, (fname, target, flatten, appearance) in icon_specs.items():
        rgb = raw[n]
        if n == "I3_tinted":
            rgb = np.repeat(grey(rgb)[..., None], 3, -1)
        fixed, meta = normalise_icon_bg(rgb, target, flatten)
        img = to_image(fixed).resize((ICON_PX, ICON_PX), Image.LANCZOS)
        if n == "I3_tinted":
            img = img.convert("L").convert("RGB")
        icon_imgs[n] = img
        items[n] = {"source": RAW_BRANCH_PATH + f"{n}.png", "sha256": hashes[n], **meta,
                    "subject_width_pct": subject_width(fixed, target), "size": [ICON_PX, ICON_PX],
                    "decision": "accepted (pending founder visual approval)"}
        entry: dict = {"filename": fname, "idiom": "universal", "platform": "ios", "size": "1024x1024"}
        if appearance:
            entry["appearances"] = [{"appearance": "luminosity", "value": appearance}]
        icon_entries.append(entry)
        if not check_only:
            size = write_png(img, ICON_DIR / fname)
            outputs.append({"name": fname, "imageset": str((ICON_DIR / fname).relative_to(REPO)),
                            "bytes": size, "from": n})
    if not check_only:
        write_json(ICON_DIR / "Contents.json", contents(icon_entries))
        write_json(RIG_DIR / "Contents.json", {"info": {"author": "xcode", "version": 1}})
        write_json(WIDGET_DIR.parent / "Contents.json", {"info": {"author": "xcode", "version": 1}})
        write_json(WIDGET_DIR / "Contents.json", {"info": {"author": "xcode", "version": 1}})

    # 8. clips (R4b): V3/V4 on the rig canvas, 12 fps HEIC with alpha.
    clip_items, clip_outputs, clip_meta, clip_failures = process_clips(src, r1, keyed["S1"], box, check_only)
    items.update(clip_items)
    outputs.extend(clip_outputs)
    failures.extend(clip_failures)
    clip_previews = clip_meta.pop("previews", {})

    # 9. pose stills (R4b): P1 reader, P2 shelter, R8 wave.
    pose_items, pose_outputs, pose_meta, pose_failures = process_poses(src, r1, box, check_only)
    items.update(pose_items)
    outputs.extend(pose_outputs)
    failures.extend(pose_failures)
    pose_previews = pose_meta.pop("previews", {})

    # Budgets: every mascot PNG/HEIC the app and its extension ship.
    mascot_total = tree_bytes(APP_CATALOG / "Mascot") + tree_bytes(WIDGET_DIR)
    budget = {"mascot_bytes": mascot_total, "limit_bytes": MASCOT_BUDGET_BYTES,
              "pass": mascot_total <= MASCOT_BUDGET_BYTES,
              "widget_max_px": max(WIDGET_PX), "live_activity_max_px": max(LIVE_ACTIVITY_PX)}
    if not budget["pass"]:
        failures.append(f"budget: {budget}")

    pivots = {part: to_rig(tuple(meta["pivot_2048"])) for part, meta in ear_meta.items()}
    rig_meta = {
        "crop_2048": list(box), "point_size": RIG_POINT_SIZE,
        "floor_y": to_rig((0, bbox(r1[..., 3])[3]))[1],
        "ear_pivots_unit": pivots,
        "eye_centres_unit": {k: to_rig((v[0], v[1])) for k, v in EYES.items()},
        "layer_order": ["base", "ear_left", "ear_right", "eyes_half | eyes_closed | eyes_happy"],
        "note": "All rig layers share one canvas; draw them at the same frame. idle = R1 still "
                "(Reduce Motion / static frame); base = R5 clean plate aligned to R1.",
    }

    for n, why in NOT_IN_BATCH1.items():
        items[n] = {"decision": why}

    manifest = {
        "tool": f"scripts/mascot/process_build1_art.py {TOOL_VERSION}",
        "libs": {"Pillow": PIL.__version__, "numpy": np.__version__},
        "date": date, "batch": "1 (stills + icons) + 2 / R4b (clips V3, V4; R4 happy eyes; poses P1, P2, R8)",
        "night_grade": NIGHT_GRADE, "rig": rig_meta, "clips": clip_meta, "poses": pose_meta, "budget": budget,
        "items": items, "outputs": outputs, "failures": failures,
        "format_note": "Rig layers PNG; clip frames and pose stills HEIC with alpha, 4:4:4 (spec section 7).",
    }

    if not check_only:
        write_json(DESIGN_DIR / "manifest.json", manifest)
        rows = []
        rows.append([(f"{p} day", to_image(rig[p]), DAY_BG) for p in ["idle", "base", "ear_left", "ear_right", "sleep"]])
        rows.append([(f"{p} night", to_image(rig_night[p]), NIGHT_BG) for p in ["idle", "base", "ear_left", "ear_right", "sleep"]])
        composed = {s: composite([rig["base"], rig["ear_left"], rig["ear_right"]] + ([rig[s]] if s else []))
                    for s in [None, "eyes_half", "eyes_closed"] + (["eyes_happy"] if "eyes_happy" in rig else [])}
        rows.append([(f"rig {s or 'open'}", to_image(c), DAY_BG) for s, c in composed.items()]
                    + [("R1 reference", to_image(rig["idle"]), DAY_BG)])
        face = (int(side * 0.45), int(side * 0.28), int(side * 0.85), int(side * 0.55))
        rows.append([(f"face {s or 'open'}", to_image(c).crop(face), DAY_BG) for s, c in composed.items()]
                    + [("face night closed", to_image(composite([rig_night["base"], rig_night["eyes_closed"]])).crop(face), NIGHT_BG)])
        rows.append([("icon light", icon_imgs["I1_light"], DAY_BG), ("icon dark", icon_imgs["I2_dark"], NIGHT_BG),
                     ("icon tinted", icon_imgs["I3_tinted"], (0, 0, 0)),
                     ("widget tinted", to_image(silhouette(rig["sleep"])), (60, 90, 140)),
                     ("icon @60px", icon_imgs["I1_light"].resize((60, 60), Image.LANCZOS), DAY_BG)])
        for name, frames in clip_previews.items():
            short, start_still, end_still, _ = CLIPS[name]
            picks = np.linspace(0, len(frames) - 1, 5).round().astype(int)
            still = {"R1": rig["idle"], "S1": rig["sleep"]}
            rows.append([(f"{start_still} still", to_image(still[start_still]), DAY_BG)]
                        + [(f"{short} f{i:02d}", to_image(frames[i]), DAY_BG) for i in picks]
                        + [(f"{end_still} still", to_image(still[end_still]), DAY_BG)])
        if "V3_curl" in clip_previews:
            frames = clip_previews["V3_curl"]
            picks = np.linspace(0, len(frames) - 1, 5).round().astype(int)
            rows.append([(f"curl night f{i:02d}", to_image(night_grade(frames[i])), NIGHT_BG) for i in picks]
                        + [("S1 night", to_image(rig_night["sleep"]), NIGHT_BG)])
        if pose_previews:
            rows.append([(f"{part} day", to_image(c), DAY_BG) for part, c in pose_previews.items()]
                        + [(f"{part} night", to_image(night_grade(c)), NIGHT_BG) for part, c in pose_previews.items()])
        contact_sheet(rows, DESIGN_DIR / "contact_sheet.png")

    print(json.dumps({"budget": budget, "rig": rig_meta,
                      "alignment": {n: items[n].get("align_to_R1") for n in ["R2", "R3", "R4", "R5"]},
                      "eyes": {n: items[n].get("eye_patch") for n in ["R2", "R3", "R4"]},
                      "fringe_worst": max((v["layer_magenta_fraction"], k) for k, v in fringe.items())},
                     indent=1))
    if failures:
        print("SELF-CHECK FAIL:\n  " + "\n  ".join(failures))
        return 1
    print("SELF-CHECK PASS")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--src", type=Path, required=True, help="folder with the raw PNGs and V3/V4 .mp4 clips")
    ap.add_argument("--check", action="store_true", help="run self-checks without writing outputs")
    ap.add_argument("--date", default=dt.date.today().isoformat())
    args = ap.parse_args()
    return run(args.src, args.check, args.date)


if __name__ == "__main__":
    sys.exit(main())
