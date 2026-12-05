#!/usr/bin/env python3
"""Living-hedgehog clips (motion session, FD #28): Veo / Flow takes -> checked 12 fps rig frames.

Sibling of process_build1_art.py; it reuses that script's key, night grade, HEIC and fringe
functions. It takes the raw takes the Product Owner generates from
design/mascot/motion/VEO_PROMPT_PACK.md (K-clips, N-stills), scores every take, and writes the
chosen ones as HEIC-with-alpha imagesets on the SAME 200 pt rig canvas as today's clips.

    pip install pillow-heif   # dev machine only; ffmpeg/ffprobe must be on PATH
    git fetch origin art/motion-raw
    mkdir -p /tmp/motion-raw && git archive origin/art/motion-raw design/mascot/incoming/motion \\
        | tar -x --strip-components=4 -C /tmp/motion-raw
    python3 scripts/mascot/process_motion_clips.py --src /tmp/motion-raw --check   # score takes only
    python3 scripts/mascot/process_motion_clips.py --src /tmp/motion-raw           # write the best takes

Steps (one function each): key (magenta by default, green on request) with despill ->
fit the clip camera to the rig still at its sitting end -> 24 -> 12 fps on twos (per clip) ->
start/end match vs the still (silhouette IoU + colour drift) -> flicker (planted-zone and
lighting) -> fringe on #FFF7EE and #101413 (decoded HEIC) -> night grade -> HEIC export ->
manifest entries + memory and bundle budget report.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import sys
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import process_build1_art as b1  # noqa: E402  (sibling script: shared, tested helpers)

REPO = b1.REPO
MOTION_DIR = REPO / "design/mascot/motion"
MANIFEST = MOTION_DIR / "manifest.json"
CLIP_DIR = b1.CLIP_DIR
POSE_DIR = b1.POSE_DIR
RIG_DIR = b1.RIG_DIR

# Budget (FD #28 raises ADR-034's 10 MB mascot cap to 12 MB; the ADR amendment lands with the
# Swift session). Counted exactly like process_build1_art.py: every PNG/HEIC in both catalogs.
MASCOT_BUDGET_BYTES = 12 * 1024 * 1024
RUNTIME_OVERHEAD_BUDGET_MB = 12.0  # XCTMemoryMetric gate (scripts/ci/check_mascot_memory.py)
PREFETCH_FRAMES = 3  # frames decoded ahead by the player (spec §6.2)

NEW_CLIP_PX = 288  # 96 pt @3x: the 92 pt Home hero only ever scales down
NEW_CLIP_HEIC_QUALITY = 75
POSE_PX = 600  # 200 pt @3x, as today's pose stills

# Thresholds (unit RGB, 0..1).
BG_TOLERANCE = 0.07  # a Veo/Flow field is near, not exactly, #FF00FF after H.264/H.265
MIN_BORDER_BG = 0.98  # share of border pixels that must be background
MIN_END_IOU = {"same_pose": 0.96, "other_pose": 0.90}  # sitting/curled end vs its still
MAX_END_DRIFT = 0.07  # mean |rgb| inside the shared silhouette, end frame vs still
MAX_PLANTED_FLICKER = 0.035  # feet/seat zone, frame to frame (texture boil / sliding)
MAX_LIGHT_FLICKER = 0.015  # mean body luminance jump frame to frame (lighting flicker)
MAX_POSE_FLOOR_DRIFT = 0.012  # unit canvas; new stills sit on the R1 floor line


@dataclass(frozen=True)
class ClipSpec:
    key: str  # prompt-pack id
    short: str  # catalog name part
    start: str  # still id at the first frame
    end: str  # still id at the last frame
    appearances: tuple[str, ...]
    fps_out: int  # 12 = on twos (storybook), 24 = on ones
    replaces: str | None = None  # catalog clip it supersedes (its bytes leave the budget)


CLIPS = {
    "K2_wake_stretch": ClipSpec("K2_wake_stretch", "wakestretch", "S1", "R1", ("day",), 12, "wake"),
    "K4_heart": ClipSpec("K4_heart", "heart", "R1", "N2", ("day", "night"), 12),
    "K3_cuddle": ClipSpec("K3_cuddle", "cuddle", "R1", "N1", ("day", "night"), 12),  # optional
}
# New still id -> catalog pose name.
STILLS = {"N1": "cuddle", "N2": "heart"}
REF_STILLS = {"R1": "mascot_rig_idle_day", "S1": "mascot_rig_sleep_day"}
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
    """K4_heart_take1.mp4, K4_heart_take2.mov ... or a single K4_heart.mp4."""
    found = sorted(p for p in src.glob(f"{key}*") if p.suffix.lower() in ext.split("|"))
    return found


# ---------------------------------------------------------------- 1. key

def estimate_bg(rgb: np.ndarray) -> np.ndarray:
    border = np.concatenate([rgb[:12].reshape(-1, 3), rgb[-12:].reshape(-1, 3),
                             rgb[:, :12].reshape(-1, 3), rgb[:, -12:].reshape(-1, 3)])
    return np.median(border, 0)


def key_frame(rgb: np.ndarray, mode: str = "magenta") -> tuple[np.ndarray, float]:
    """Colour-difference key against the measured field colour, unmix, despill.

    magenta: m = min(R,B) - G (every character colour is below 0).
    green:   m = G - max(R,B) (fallback only: the sage spines sit close to green; check fringes).
    Returns RGBA (0..1) and the share of border pixels that are background.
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
    alpha = alpha * b1.main_component(alpha)
    color[alpha == 0] = 0.0
    border = np.concatenate([hard_bg[:12].ravel(), hard_bg[-12:].ravel(),
                             hard_bg[:, :12].ravel(), hard_bg[:, -12:].ravel()])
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

def frame_indices(n: int, src_fps: float, fps_out: int) -> list[int]:
    """fps_out 12 = on twos; 24 = on ones. Always keeps the last frame (lands on the still)."""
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
    """Planted zone (feet/seat: the bottom 12% of the body above the floor) must not boil or
    slide; mean body luminance must not jump (lighting flicker)."""
    n = frames[0].shape[0]
    y0, y1 = int((floor_y - 0.12) * n), int(floor_y * n)
    planted, light = [], []
    for a, b in zip(frames, frames[1:]):
        zone = (a[y0:y1, :, 3] > 0.99) & (b[y0:y1, :, 3] > 0.99)
        if zone.any():
            planted.append(float(np.abs(b1.grey(a[y0:y1, :, :3]) - b1.grey(b[y0:y1, :, :3]))[zone].mean()))
        ma, mb = a[..., 3] > 0.99, b[..., 3] > 0.99
        if ma.any() and mb.any():
            light.append(abs(float(b1.grey(a[..., :3])[ma].mean()) - float(b1.grey(b[..., :3])[mb].mean())))
    worst_p, worst_l = max(planted, default=0.0), max(light, default=0.0)
    return {"planted_worst": round(worst_p, 4), "light_worst": round(worst_l, 4),
            "max_planted": MAX_PLANTED_FLICKER, "max_light": MAX_LIGHT_FLICKER,
            "pass": worst_p <= MAX_PLANTED_FLICKER and worst_l <= MAX_LIGHT_FLICKER}


def score(report: dict) -> float:
    """Rank takes: failing checks dominate, then end matches, then flicker."""
    s = 0.0
    for k in ("start", "end", "flicker", "fringe"):
        s += 0.0 if report[k]["pass"] else 10.0
    s += (1 - report["start"]["iou"]) + (1 - report["end"]["iou"])
    s += report["start"]["drift"] + report["end"]["drift"]
    s += report["flicker"]["planted_worst"] * 4 + report["flicker"]["light_worst"] * 8
    return round(s, 4)


# ---------------------------------------------------------------- budget

def budget_report(new_bytes: int, replaced_bytes: int, px: int, prefetch: int = PREFETCH_FRAMES) -> dict:
    current = b1.tree_bytes(b1.APP_CATALOG / "Mascot") + b1.tree_bytes(b1.WIDGET_DIR)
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


# ---------------------------------------------------------------- per take

def process_take(path: Path, spec: ClipSpec, mode: str, refs: dict[str, np.ndarray]) -> tuple[dict, list]:
    frames, fps = b1.decode_clip(path)
    idx = frame_indices(len(frames), fps, spec.fps_out)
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
    report = {
        "file": path.name, "sha256": b1.sha256(path), "source_frames": len(frames), "source_fps": fps,
        "frames_out": len(idx), "fps_out": spec.fps_out, "duration_s": round(len(idx) / spec.fps_out, 2),
        "frame_indices": idx, "fit": {k: round(v, 4) for k, v in fit.items()},
        "border_bg_min": round(min(border), 4),
        "start": end_match(canvas[0], small[spec.start], same_pose=True),
        "end": end_match(canvas[-1], small[spec.end], same_pose=True),
        "flicker": flicker(canvas),
        "fringe": {"pass": True, "worst": 0.0},  # filled from the decoded HEIC in encode()
    }
    if min(border) < MIN_BORDER_BG:
        report["start"]["pass"] = False
        report["border_note"] = "field is not a flat key colour at the border"
    return report, canvas


def encode(canvas: list[np.ndarray], spec: ClipSpec, report: dict, write: bool) -> int:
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


def process_still(path: Path, sid: str, r1: np.ndarray, write: bool) -> dict:
    """N-still (2048 magenta) -> rig canvas via crop_2048 -> day + night @3x HEIC pose."""
    rgb = b1.load_rgb(path)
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
    return out


# ---------------------------------------------------------------- run

def run(src: Path, check_only: bool, mode: str) -> int:
    b1_heif()
    refs = {s: load_ref(s, POSE_PX) for s in REF_STILLS}
    manifest: dict = {"tool": "process_motion_clips.py", "date": dt.date.today().isoformat(),
                      "decision": "FD #28", "clip_px": NEW_CLIP_PX, "stills": {}, "clips": {}}
    failures: list[str] = []
    for sid in STILLS:
        found = takes(src, sid, ".png")
        if not found:
            print(f"SKIP [{sid}]: no still in {src}")
            continue
        manifest["stills"][sid] = rep = process_still(found[0], sid, refs["R1"], write=not check_only)
        if not rep["pass"]:
            failures.append(f"{sid}: {rep}")
        if not check_only or (POSE_DIR / f"mascot_pose_{STILLS[sid]}_day.imageset").exists():
            refs[sid] = load_ref(sid, POSE_PX)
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
            print(f"  {key} {path.name}: score {rep['score']} start {rep['start']['iou']} "
                  f"end {rep['end']['iou']} flicker {rep['flicker']['planted_worst']}")
        ranked.sort(key=lambda r: r[0])
        best_score, best, canvas = ranked[0]
        if not check_only:
            encode(canvas, spec, best, write=True)
        ok = all(best[k]["pass"] for k in ("start", "end", "flicker", "fringe"))
        if not ok:
            failures.append(f"{key}: best take {best['file']} fails a check; regenerate (prompt pack §5)")
        manifest["clips"][key] = {"spec": spec.__dict__, "best": best,
                                  "takes": [{"file": r[1]["file"], "score": r[0]} for r in ranked]}
        new_bytes += best["bytes"]
        replaced += catalog_bytes(spec.replaces) if spec.replaces else 0
    new_bytes += sum(s["bytes"] for s in manifest["stills"].values())
    manifest["budget"] = budget = budget_report(new_bytes, replaced, NEW_CLIP_PX)
    if not budget["pass"]:
        failures.append(f"budget: {budget}")
    if not check_only:
        b1.write_json(MANIFEST, manifest)
    print(json.dumps(manifest["budget"], indent=1))
    for f in failures:
        print(f"FAIL {f}")
    print("PASS [motion-clips]" if not failures else f"FAIL [motion-clips]: {len(failures)} problem(s)")
    return 1 if failures else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--src", type=Path, required=True, help="folder with K*/N* raw takes")
    ap.add_argument("--check", action="store_true", help="score and check only; write nothing")
    ap.add_argument("--key", choices=("magenta", "green"), default="magenta")
    args = ap.parse_args()
    return run(args.src, args.check, args.key)


if __name__ == "__main__":
    sys.exit(main())
