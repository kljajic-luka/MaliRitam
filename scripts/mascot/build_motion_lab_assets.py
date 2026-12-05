#!/usr/bin/env python3
"""Living-hedgehog motion lab: browser copies of the real Build #1 mascot art.

Reads the shipped asset catalog (rig PNG layers, pose and clip HEIC frames, widget stills) and
writes small WebP copies plus `assets.json` under design/mascot/motion/lab/assets/ so the
self-contained HTML lab plays the REAL rig and clips in iPhone/iPad Safari. Design-time only:
nothing here is bundled into the app. Needs Pillow, numpy and pillow-heif (dev machine only).

    pip install pillow-heif
    python3 scripts/mascot/build_motion_lab_assets.py            # (re)write lab assets
    python3 scripts/mascot/build_motion_lab_assets.py --check    # verify the copies are current
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import sys
from pathlib import Path

from PIL import Image

REPO = Path(__file__).resolve().parents[2]
RIG_DIR = REPO / "ios/LittleRhythmApp/Resources/Assets.xcassets/Mascot/Build1"
WIDGET_DIR = REPO / "ios/LittleRhythmWidgets/Assets.xcassets/Mascot"
LAB_ASSETS = REPO / "design/mascot/motion/lab/assets"

RIG_LAYERS = ("idle", "base", "ear_left", "ear_right", "eyes_half", "eyes_closed", "eyes_happy", "sleep")
POSES = ("reader", "shelter", "wave")
CLIPS = {"curl": ("day", "night"), "wake": ("day",)}
LAB_RIG_PX = 400  # 200 pt canvas @2x: enough for the 92 pt hero at @3x and the 200 pt preview
LAB_CLIP_PX = 360  # clip frames are 120 pt @3x already
WEBP_QUALITY = 86


def _heif() -> None:
    import pillow_heif  # dev machine only

    pillow_heif.register_heif_opener()


def to_webp(img: Image.Image, px: int) -> bytes:
    """Premultiplied downscale (no dark fringe) and lossy WebP with exact alpha."""
    img = img.convert("RGBA")
    if img.width != px:
        img = img.convert("RGBa").resize((px, px), Image.LANCZOS).convert("RGBA")
    buf = io.BytesIO()
    img.save(buf, "WEBP", quality=WEBP_QUALITY, method=6, exact=False, alpha_quality=100)
    return buf.getvalue()


def sources() -> dict[str, tuple[Path, int]]:
    """Lab asset name -> (catalog source file, output px)."""
    out: dict[str, tuple[Path, int]] = {}
    for layer in RIG_LAYERS:
        for app in ("day", "night"):
            name = f"mascot_rig_{layer}_{app}"
            out[f"rig_{layer}_{app}"] = (RIG_DIR / f"{name}.imageset/{name}@3x.png", LAB_RIG_PX)
    for pose in POSES:
        for app in ("day", "night"):
            name = f"mascot_pose_{pose}_{app}"
            out[f"pose_{pose}_{app}"] = (RIG_DIR / f"Poses/{name}.imageset/{name}.heic", LAB_RIG_PX)
    for clip, apps in CLIPS.items():
        for app in apps:
            frames = sorted((RIG_DIR / "Clips").glob(f"mascot_clip_{clip}_{app}_*.imageset"))
            for i, folder in enumerate(frames):
                out[f"clip_{clip}_{app}_{i:02d}"] = (folder / f"{folder.name.removesuffix('.imageset')}.heic", LAB_CLIP_PX)
    return out


def build(check_only: bool) -> int:
    if not check_only:
        _heif()
    srcs = sources()
    missing = [str(p) for p, _ in srcs.values() if not p.is_file()]
    if missing:
        print("FAIL [lab-assets]: missing catalog sources:\n  " + "\n  ".join(missing))
        return 1
    index: dict = {"note": "Browser copies of the shipped Build #1 mascot art for the motion lab; "
                           "regenerate with scripts/mascot/build_motion_lab_assets.py. Never bundled.",
                   "rig_canvas_pt": 200, "clip_canvas_pt": 120, "clip_fps": 12, "files": {}}
    stale = []
    for name, (src, px) in sorted(srcs.items()):
        dst = LAB_ASSETS / f"{name}.webp"
        index["files"][name] = {"file": dst.name, "px": px, "source": str(src.relative_to(REPO)),
                                "source_sha256": hashlib.sha256(src.read_bytes()).hexdigest()[:16]}
        if check_only:
            if not dst.is_file():
                stale.append(name)
        else:
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_bytes(to_webp(Image.open(src), px))
    index["clips"] = {f"{c}_{a}": sum(1 for n in srcs if n.startswith(f"clip_{c}_{a}_"))
                      for c, apps in CLIPS.items() for a in apps}
    index_path = LAB_ASSETS / "assets.json"
    body = json.dumps(index, indent=1, sort_keys=True) + "\n"
    if check_only:
        if not index_path.is_file() or index_path.read_text() != body:
            stale.append("assets.json")
        if stale:
            print(f"FAIL [lab-assets]: {len(stale)} stale lab asset(s); re-run without --check")
            return 1
        print("PASS [lab-assets]: lab copies match the shipped catalog")
        return 0
    index_path.write_text(body)
    total = sum(p.stat().st_size for p in LAB_ASSETS.glob("*.webp"))
    print(f"wrote {len(srcs)} lab assets ({total / 1024:.0f} KB) to {LAB_ASSETS.relative_to(REPO)}")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true", help="verify only; write nothing")
    return build(ap.parse_args().check)


if __name__ == "__main__":
    sys.exit(main())
