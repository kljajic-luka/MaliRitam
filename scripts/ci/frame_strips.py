#!/usr/bin/env python3
"""Turn Simulator screen recordings into labelled frame strips (contact sheets).

Used by the manual Codemagic `ios-screenshots` workflow so a reviewer on an iPad (or an
agent that cannot play video) can judge motion from still images. For every input video:

  <out>/<stem>-overview.png      12 evenly spaced frames (what the journey shows)
  <out>/<stem>-changes-NN.png    frames where the picture changes, sampled at 10 fps
                                 (what moves: springs, morphs, sheets, mascot clips)
  <out>/strips.json              per video: duration, overview and change timestamps

Each frame carries its time in seconds (ffmpeg `drawtext`, else Pillow). Overview stamps are
slot times (a frame may come from up to half a slot later); change-frame stamps are within
0.1 s. Needs ffmpeg and ffprobe (Pillow optional); a missing tool or a broken video is
reported and skipped (exit 0), so a strip problem never hides the test result.

Usage: frame_strips.py --out DIR VIDEO.mp4 [VIDEO.mp4 ...]
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

FRAME_WIDTH = 240
OVERVIEW_FRAMES = 12
OVERVIEW_COLUMNS = 6
CHANGE_SAMPLE_FPS = 10
CHANGE_THRESHOLD = 0.006
CHANGE_MAX_FRAMES = 96
CHANGE_COLUMNS = 8
CHANGE_ROWS = 3
FONT_CANDIDATES = (
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Helvetica.ttc",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
)
SHOWINFO_PTS = re.compile(r"pts_time:\s*([0-9.]+)")


def run(cmd: list[str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(cmd, capture_output=True, text=True, check=False)


def has_drawtext() -> bool:
    filters = run(["ffmpeg", "-hide_banner", "-filters"]).stdout
    return re.search(r"\sdrawtext\s", filters) is not None


def label_filter(font: str | None) -> str:
    """drawtext that stamps each frame with its own time, e.g. "27.3 s"."""
    if not font:
        return ""
    stamp = r"%{eif\:floor(t)\:d}.%{eif\:mod(floor(t*10)\,10)\:d} s"
    return (
        f",drawtext=fontfile='{font}':text='{stamp}':x=8:y=h-th-14:fontsize=22:"
        "fontcolor=white:box=1:boxcolor=black@0.85:boxborderw=6"
    )


def duration_of(video: Path) -> float:
    probe = run([
        "ffprobe", "-v", "error", "-show_entries", "format=duration",
        "-of", "default=noprint_wrappers=1:nokey=1", str(video),
    ])
    try:
        return float(probe.stdout.strip())
    except ValueError:
        return 0.0


def decode_frames(video: Path, selector: str, dest: Path, font: str | None) -> list[tuple[float, Path]]:
    """One full decode pass (no input seeking: Simulator recordings are sparse, variable-rate
    H.264, and fast seeks return stale frames). Returns (time, png) for every selected frame."""
    dest.mkdir(parents=True, exist_ok=True)
    res = run([
        "ffmpeg", "-hide_banner", "-y", "-i", str(video), "-vf",
        f"{selector},showinfo,scale={FRAME_WIDTH}:-2{label_filter(font)}",
        "-fps_mode", "vfr", str(dest / "f_%04d.png"),
    ])
    times = [float(m.group(1)) for m in SHOWINFO_PTS.finditer(res.stderr)]
    files = sorted(dest.glob("f_*.png"))
    frames = list(zip(times, files))
    if not font:
        stamp_with_pillow(frames)
    return frames


def stamp_with_pillow(frames: list[tuple[float, Path]]) -> None:
    """Fallback when ffmpeg lacks drawtext (Homebrew's build on Codemagic): label with Pillow
    if it is installed, otherwise leave frames unlabelled (times stay in strips.json)."""
    try:
        from PIL import Image, ImageDraw, ImageFont
    except ImportError:
        return
    try:
        font = ImageFont.load_default(size=22)
    except TypeError:  # Pillow < 10.1
        font = ImageFont.load_default()
    for at, path in frames:
        with Image.open(path) as source:
            image = source.convert("RGB")
        draw = ImageDraw.Draw(image)
        text = f"{at:.1f} s"
        left, top, right, bottom = draw.textbbox((0, 0), text, font=font)
        width, height = right - left, bottom - top
        y = image.height - height - 20
        draw.rectangle((2, y - 6, 2 + width + 12, y + height + 8), fill=(0, 0, 0))
        draw.text((8 - left, y - top), text, fill=(255, 255, 255), font=font)
        image.save(path)


def tile(frames: list[Path], columns: int, rows: int, dest: Path) -> bool:
    if not frames:
        return False
    with tempfile.TemporaryDirectory() as tmp:
        for index, frame in enumerate(frames):
            shutil.copyfile(frame, Path(tmp) / f"f_{index:04d}.png")
        res = run([
            "ffmpeg", "-v", "error", "-y", "-framerate", "1", "-i", str(Path(tmp) / "f_%04d.png"),
            "-vf", f"tile={columns}x{rows}:padding=6:margin=6:color=white",
            "-frames:v", "1", str(dest),
        ])
    return res.returncode == 0 and dest.exists()


def strip_video(video: Path, out: Path, font: str | None) -> dict[str, object] | None:
    duration = duration_of(video)
    if duration < 0.5:
        print(f"WARN: {video.name}: no usable video (duration {duration:.2f} s); skipped.", file=sys.stderr)
        return None
    stem = video.stem
    entry: dict[str, object] = {"video": video.name, "duration_s": round(duration, 2)}
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        # fps holds the last frame through static stretches; frame k sits at k * half. Odd k are
        # the midpoints of OVERVIEW_FRAMES equal slices.
        half = duration / (2 * OVERVIEW_FRAMES)
        overview = decode_frames(video, f"fps=fps=1/{half:.5f}", work / "overview", font)[1::2][:OVERVIEW_FRAMES]
        rows = -(-len(overview) // OVERVIEW_COLUMNS)
        if tile([f for _, f in overview], OVERVIEW_COLUMNS, max(rows, 1), out / f"{stem}-overview.png"):
            entry["overview"] = f"{stem}-overview.png"
            entry["overview_times_s"] = [round(t, 2) for t, _ in overview]

        changes = decode_frames(
            video, f"fps={CHANGE_SAMPLE_FPS},select='gt(scene,{CHANGE_THRESHOLD})'", work / "changes", font,
        )
        if len(changes) > CHANGE_MAX_FRAMES:
            stride = len(changes) / CHANGE_MAX_FRAMES
            changes = [changes[int(i * stride)] for i in range(CHANGE_MAX_FRAMES)]
        per_page = CHANGE_COLUMNS * CHANGE_ROWS
        pages: list[str] = []
        for page_index in range(0, len(changes), per_page):
            page = [f for _, f in changes[page_index:page_index + per_page]]
            rows = -(-len(page) // CHANGE_COLUMNS)
            name = f"{stem}-changes-{page_index // per_page + 1:02d}.png"
            if tile(page, CHANGE_COLUMNS, max(rows, 1), out / name):
                pages.append(name)
        entry["changes"] = pages
        entry["change_times_s"] = [round(t, 2) for t, _ in changes]
    return entry


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("videos", nargs="+", type=Path)
    args = parser.parse_args()

    if not shutil.which("ffmpeg") or not shutil.which("ffprobe"):
        print("WARN: ffmpeg/ffprobe not found; frame strips skipped.", file=sys.stderr)
        return 0
    args.out.mkdir(parents=True, exist_ok=True)
    font = None
    if has_drawtext():
        font = next((f for f in FONT_CANDIDATES if Path(f).exists()), None)
    index = []
    for video in args.videos:
        if not video.is_file():
            print(f"WARN: {video} missing; skipped.", file=sys.stderr)
            continue
        entry = strip_video(video, args.out, font)
        if entry:
            index.append(entry)
            print(f"strips: {video.name} -> {entry.get('overview')} + {len(entry['changes'])} change page(s)")
    (args.out / "strips.json").write_text(json.dumps(index, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
