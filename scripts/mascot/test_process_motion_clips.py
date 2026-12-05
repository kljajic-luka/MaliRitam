#!/usr/bin/env python3
"""Tests for process_motion_clips.py on synthetic frames (Linux: numpy + Pillow; the end-to-end
case also needs ffmpeg and pillow-heif and is skipped without them).

    python3 scripts/mascot/test_process_motion_clips.py
"""

from __future__ import annotations

import importlib.util
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True  # no __pycache__ next to the scripts (not git-ignored)
sys.path.insert(0, str(Path(__file__).resolve().parent))
import process_motion_clips as pm  # noqa: E402

HAS_HEIF = importlib.util.find_spec("pillow_heif") is not None
HAS_FFMPEG = shutil.which("ffmpeg") is not None and shutil.which("ffprobe") is not None
CREAM, SAGE, MAGENTA = np.array([0.95, 0.90, 0.82]), np.array([0.49, 0.61, 0.47]), np.array([1.0, 0.0, 1.0])


def body(h: int, w: int, cx: float, floor: float, height: float, bg=MAGENTA, tone: float = 1.0) -> np.ndarray:
    """Synthetic 'hedgehog': a sage ring around a cream ellipse whose bottom sits on `floor`."""
    yy, xx = np.mgrid[0:h, 0:w]
    ry, rx = height / 2, height * 0.42
    cy = floor - ry
    d = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2
    img = np.ones((h, w, 3)) * bg
    img[d <= 1.0] = SAGE * tone
    img[d <= 0.55] = CREAM * tone
    return img


def rgba_on_canvas(n: int, tone: float = 1.0, dx: float = 0.0) -> np.ndarray:
    rgb = body(n, n, n * (0.5 + dx), n * 0.9574, n * 0.70, tone=tone)
    keyed, _ = pm.key_frame(rgb)
    return keyed


class FrameRate(unittest.TestCase):
    def test_on_twos_keeps_last_frame(self):
        idx = pm.frame_indices(72, 24.0, 12)
        self.assertEqual(idx[:3], [0, 2, 4])
        self.assertEqual(idx[-1], 71)
        self.assertEqual(len(idx), 37)

    def test_on_ones(self):
        self.assertEqual(len(pm.frame_indices(48, 24.0, 24)), 48)

    def test_retime_an_8s_take_to_3s(self):
        idx = pm.frame_indices(192, 24.0, 12, 3.0)
        self.assertEqual(len(idx), 37)
        self.assertEqual((idx[0], idx[-1]), (0, 191))
        steps = np.diff(idx)
        self.assertLessEqual(int(steps.max() - steps.min()), 1)


class Plates(unittest.TestCase):
    def test_plate_round_trip_keeps_the_still_on_the_2048_grid(self):
        still = body(2048, 2048, 1024, 1960, 1470)
        plate = np.asarray(pm.make_plate(still), dtype=np.float64) / 255.0
        self.assertEqual(plate.shape, (1080, 1920, 3))
        back = pm.plate_to_2048(plate)
        a, _ = pm.key_frame(still)
        b, _ = pm.key_frame(back)
        self.assertGreater(pm.b1.silhouette_iou(a, b), 0.98)

    def test_a_small_square_still_is_scaled_to_the_2048_grid(self):
        small = body(512, 512, 256, 490, 368)
        self.assertEqual(pm.plate_to_2048(small).shape, (2048, 2048, 3))

    def test_iphone_still_formats_are_found(self):
        with tempfile.TemporaryDirectory() as tmp:
            for name in ("N1.jpg", "N2.HEIC", "N3.png", "notes.txt"):
                (Path(tmp) / name).write_bytes(b"x")
            found = {p.name for sid in ("N1", "N2", "N3") for p in pm.takes(Path(tmp), sid, pm.STILL_EXT)}
            self.assertEqual(found, {"N1.jpg", "N2.HEIC", "N3.png"})


class Key(unittest.TestCase):
    def test_magenta_near_field_is_keyed_and_body_is_clean(self):
        rgb = body(200, 320, 160, 190, 150, bg=np.array([254, 3, 252]) / 255.0)
        keyed, border = pm.key_frame(rgb, "magenta")
        self.assertGreater(border, 0.99)
        self.assertEqual(keyed[5, 5, 3], 0.0)
        self.assertGreater(keyed[120, 160, 3], 0.99)
        inside = keyed[..., 3] > 0.99
        excess = np.minimum(keyed[..., 0], keyed[..., 2]) - keyed[..., 1]
        self.assertLess(float(excess[inside].max()), 0.02)

    def test_green_key(self):
        rgb = body(120, 120, 60, 110, 90, bg=np.array([0.0, 1.0, 0.0]))
        keyed, border = pm.key_frame(rgb, "green")
        self.assertGreater(border, 0.99)
        self.assertGreater(keyed[70, 60, 3], 0.99)

    def test_rejects_a_field_that_is_not_a_key_colour(self):
        with self.assertRaises(ValueError):
            pm.key_frame(body(80, 80, 40, 75, 60, bg=np.array([0.5, 0.5, 0.5])))


class FitAndMatch(unittest.TestCase):
    def test_fit_maps_a_16x9_frame_onto_the_rig_canvas(self):
        still = rgba_on_canvas(600)
        frame = body(360, 640, 300, 330, 230)  # off-centre, smaller, 16:9 with magenta sides
        keyed, _ = pm.key_frame(frame)
        fit = pm.fit_to_still(keyed, still)
        out = pm.to_canvas(keyed, fit, 288, 600)
        small = rgba_on_canvas(288)
        self.assertGreaterEqual(pm.end_match(out, small, same_pose=True)["iou"], 0.96)

    def test_end_match_passes_same_and_fails_shifted(self):
        a = rgba_on_canvas(288)
        self.assertTrue(pm.end_match(a, a, same_pose=True)["pass"])
        self.assertFalse(pm.end_match(rgba_on_canvas(288, dx=0.08), a, same_pose=True)["pass"])

    def test_end_match_fails_on_colour_drift(self):
        a = rgba_on_canvas(288)
        self.assertFalse(pm.end_match(rgba_on_canvas(288, tone=0.8), a, same_pose=True)["pass"])


class Flicker(unittest.TestCase):
    def test_steady_frames_pass(self):
        f = rgba_on_canvas(144)
        self.assertTrue(pm.flicker([f, f.copy(), f.copy()])["pass"])

    def test_lighting_jump_fails(self):
        self.assertFalse(pm.flicker([rgba_on_canvas(144), rgba_on_canvas(144, tone=0.9)])["pass"])

    def test_boiling_feet_fail(self):
        a = rgba_on_canvas(144)
        b = a.copy()
        rng = np.random.default_rng(1)
        y0, y1 = int((0.9574 - 0.12) * 144), int(0.9574 * 144)
        b[y0:y1, :, :3] = np.clip(b[y0:y1, :, :3] + rng.normal(0, 0.12, b[y0:y1, :, :3].shape), 0, 1)
        self.assertFalse(pm.flicker([a, b])["pass"])


class ScoreAndBudget(unittest.TestCase):
    def test_owned_bytes_never_counts_the_shipped_idle_and_sleep_widget_stills(self):
        shipped = sum(f.stat().st_size for f in pm.b1.WIDGET_DIR.glob("mascot_widget_*.imageset/*.png"))
        self.assertLessEqual(pm.owned_bytes(), pm.catalog_total() - shipped)

    def _rep(self, ok: bool, iou: float = 0.99) -> dict:
        end = {"pass": ok, "iou": iou, "drift": 0.01}
        return {"start": end, "end": end, "flicker": {"pass": True, "planted_worst": 0.01, "light_worst": 0.002},
                "fringe": {"pass": True}}

    def test_failing_take_ranks_after_passing_take(self):
        self.assertLess(pm.score(self._rep(True, 0.97)), pm.score(self._rep(False, 0.99)))

    def test_budget_arithmetic(self):
        b = pm.budget_report(current=10_000_000, new_bytes=2_000_000, replaced_bytes=1_200_000, px=288)
        self.assertEqual(b["projected_bytes"], 10_800_000)
        self.assertTrue(b["pass"])
        self.assertAlmostEqual(b["decoded_frame_mb"], 0.332, places=3)
        over = pm.budget_report(current=12_000_000, new_bytes=1_000_000, replaced_bytes=0, px=288)
        self.assertFalse(over["pass"])

    def test_clip_registry_matches_the_prompt_pack(self):
        self.assertEqual(set(pm.CLIPS), {"K2_wake_stretch", "K3_cuddle"})
        self.assertEqual(pm.CLIPS["K2_wake_stretch"].replaces, "wake")
        self.assertEqual((pm.CLIPS["K3_cuddle"].start, pm.CLIPS["K3_cuddle"].end), ("R1", "N1"))
        self.assertEqual(pm.CLIPS["K3_cuddle"].appearances, ("day",))  # night: crossfade (spec §4)
        self.assertEqual(set(pm.STILLS), {"N1", "N2"})
        self.assertEqual(pm.SPRITE[0], "N3")


@unittest.skipUnless(HAS_HEIF and HAS_FFMPEG, "needs pillow-heif and ffmpeg")
class EndToEnd(unittest.TestCase):
    def test_synthetic_take_is_decoded_fitted_and_scored(self):
        from PIL import Image
        with tempfile.TemporaryDirectory() as tmp:
            frames = Path(tmp) / "f"
            frames.mkdir()
            for i in range(24):  # 1 s at 24 fps: a gentle 'breath' in height
                h = 200 + 6 * np.sin(np.pi * i / 23)
                arr = np.clip(np.rint(body(360, 640, 320, 330, h) * 255), 0, 255).astype(np.uint8)
                Image.fromarray(arr).save(frames / f"{i:03d}.png")
            clip = Path(tmp) / "K3_cuddle_take1.mp4"
            subprocess.run(["ffmpeg", "-v", "error", "-framerate", "24", "-i", str(frames / "%03d.png"),
                            "-pix_fmt", "yuv444p", "-crf", "10", str(clip)], check=True)
            ref = rgba_on_canvas(600)
            spec = pm.ClipSpec("K3_cuddle", "cuddle", "R1", "N1", ("day",), 12, 1.0)
            rep, canvas = pm.process_take(clip, spec, "magenta", {"R1": ref, "N1": ref})
            self.assertEqual(rep["frames_out"], 13)
            self.assertEqual(canvas[0].shape, (288, 288, 4))
            self.assertGreater(rep["start"]["iou"], 0.95)
            self.assertTrue(rep["flicker"]["pass"])
            rep["bytes"] = pm.encode(canvas[:2], spec, rep, write=False)
            self.assertGreater(rep["bytes"], 0)
            self.assertTrue(rep["fringe"]["pass"])


if __name__ == "__main__":
    unittest.main(verbosity=1)
