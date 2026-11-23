#!/usr/bin/env python3
"""Skill wrapper delegating directly to canonical scripts/lint-copy.py."""

from __future__ import annotations

import runpy
from pathlib import Path

CANONICAL = Path(__file__).resolve().parents[4] / "scripts/lint-copy.py"
runpy.run_path(str(CANONICAL), run_name="__main__")
