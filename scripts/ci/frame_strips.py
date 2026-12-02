#!/usr/bin/env python3
"""Turn Simulator screen recordings into labelled frame strips (contact sheets).

Used by the manual Codemagic `ios-screenshots` workflow so a reviewer on an iPad (or an
agent that cannot play video) can judge motion from still images. For every input video:

  <out>/<stem>-overview.png      12 evenly spaced frames (what the journey shows)
  <out>/<stem>-changes-NN.png    frames where the picture changes, sampled at 10 fps
                                 (what moves: springs, morphs, sheets, mascot clips)
  <out>/strips.json              per video: duration, overview and change timestamps

Each frame carries its time in seconds when ffmpeg has `drawtext`. Needs only ffmpeg and
ffprobe; a missing tool or a broken video is reported and skipped (exit 0), so a strip
problem never hides the test result.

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


def label_filter(font: str | None, text: str) -> str:
    if not font:
        return ""
    safe = text.replace(":", r"\:")
    return (
        f",drawtext=fontfile='{font}':text='{safe}':x=8:y=8:fontsize=20:"
        "fontcolor=white:box=1:boxcolor=black@0.6:boxborderw=6"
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


def extract_frame(video: Path, at: float, dest: Path, font: str | None) -> bool:
    vf = f"scale={FRAME_WIDTH}:-2" + label_filter(font, f"{at:.1f} s")
    res = run([
        "ffmpeg", "-v", "error", "-y", "-ss", f"{at:.3f}", "-i", str(video),
        "-frames:v", "1", "-vf", vf, str(dest),
    ])
    return res.returncode == 0 and dest.exists()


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


def change_times(video: Path) -> list[float]:
    res = run([
        "ffmpeg", "-hide_banner", "-i", str(video), "-vf",
        f"fps={CHANGE_SAMPLE_FPS},select='gt(scene,{CHANGE_THRESHOLD})',showinfo",
        "-f", "null", "-",
    ])
    times = [float(m.group(1)) for m in SHOWINFO_PTS.finditer(res.stderr)]
    if len(times) > CHANGE_MAX_FRAMES:
        step = len(times) / CHANGE_MAX_FRAMES
        times = [times[int(i * step)] for i in range(CHANGE_MAX_FRAMES)]
    return times


def strip_video(video: Path, out: Path, font: str | None) -> dict[str, object] | None:
    duration = duration_of(video)
    if duration < 0.5:
        print(f"WARN: {video.name}: no usable video (duration {duration:.2f} s); skipped.", file=sys.stderr)
        return None
    stem = video.stem
    entry: dict[str, object] = {"video": video.name, "duration_s": round(duration, 2)}
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        overview_times = [(i + 0.5) * duration / OVERVIEW_FRAMES for i in range(OVERVIEW_FRAMES)]
        frames = [work / f"o_{i:02d}.png" for i in range(OVERVIEW_FRAMES)]
        ok = [f for t, f in zip(overview_times, frames) if extract_frame(video, t, f, font)]
        rows = -(-len(ok) // OVERVIEW_COLUMNS)
        if tile(ok, OVERVIEW_COLUMNS, max(rows, 1), out / f"{stem}-overview.png"):
            entry["overview"] = f"{stem}-overview.png"
            entry["overview_times_s"] = [round(t, 2) for t in overview_times]

        times = change_times(video)
        per_page = CHANGE_COLUMNS * CHANGE_ROWS
        pages: list[str] = []
        for page_index in range(0, len(times), per_page):
            page_times = times[page_index:page_index + per_page]
            page_frames = []
            for offset, at in enumerate(page_times):
                dest = work / f"c_{page_index + offset:04d}.png"
                if extract_frame(video, at, dest, font):
                    page_frames.append(dest)
            rows = -(-len(page_frames) // CHANGE_COLUMNS)
            name = f"{stem}-changes-{page_index // per_page + 1:02d}.png"
            if tile(page_frames, CHANGE_COLUMNS, max(rows, 1), out / name):
                pages.append(name)
        entry["changes"] = pages
        entry["change_times_s"] = [round(t, 2) for t in times]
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
