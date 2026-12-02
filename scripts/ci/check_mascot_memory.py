#!/usr/bin/env python3
"""Enforce the Build #1 hedgehog rig RAM budget (<= 12 MB delta) from XCTMemoryMetric output.

Compares peak physical memory of `testHomeAnimatedMascotMemory` against
`testHomeReduceMotionBaselineMemory` produced by `MascotMemoryUITests` in
`09-mascot-memory.xcresult` (primary: `xcrun xcresulttool get test-results metrics` JSON;
fallback: `xcodebuild` log lines).

Exit codes:
  0 — Both metrics parsed and animated_peak_mb - reduce_motion_peak_mb <= budget_mb
  1 — Delta exceeds budget_mb
  2 — Required measurements missing or unparseable (fail-closed)
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Any

ANIMATED_TEST = "testHomeAnimatedMascotMemory"
BASELINE_TEST = "testHomeReduceMotionBaselineMemory"

UNIT_TO_MB = {
    "b": 1.0 / (1024.0 * 1024.0),
    "byte": 1.0 / (1024.0 * 1024.0),
    "bytes": 1.0 / (1024.0 * 1024.0),
    "kb": 1.0 / 1024.0,
    "kib": 1.0 / 1024.0,
    "mb": 1.0,
    "mib": 1.0,
    "gb": 1024.0,
    "gib": 1024.0,
}

XCODEBUILD_METRIC_RE = re.compile(
    r"Test Case '-\[[^\]]+\s+(?P<test>\w+)\]' measured "
    r"\[(?P<metric>[^,\]]+),\s*(?P<unit>[^\]]+)\]\s+"
    r"average:\s*(?P<avg>[0-9.]+)(?:.*?values:\s*\[(?P<values>[0-9.,\s]+)\])?",
)


def _to_mb(value: float, unit: str) -> float:
    factor = UNIT_TO_MB.get(unit.strip().lower())
    if factor is None:
        raise ValueError(f"Unsupported memory unit: {unit!r}")
    return value * factor


def _metric_priority(identifier: str, display_name: str) -> int:
    """Prefer Memory Peak Physical (2) over Memory Physical (1); ignore non-memory metrics (0)."""
    ident = identifier.lower()
    name = display_name.lower()
    if "physical_peak" in ident or "peak physical" in name:
        return 2
    if "memory.physical" in ident or "memory physical" in name:
        return 1
    return 0


def _iter_test_entries(payload: Any) -> list[dict[str, Any]]:
    if isinstance(payload, list):
        return [item for item in payload if isinstance(item, dict)]
    if isinstance(payload, dict):
        for key in ("tests", "testNodes", "testResults", "results"):
            val = payload.get(key)
            if isinstance(val, list):
                return [item for item in val if isinstance(item, dict)]
        if "testIdentifier" in payload or "testRuns" in payload:
            return [payload]
    return []


def parse_xcresult_metrics(path: Path) -> tuple[dict[str, tuple[float, str]], str] | None:
    if not path or not path.is_file():
        return None
    raw = path.read_text(encoding="utf-8").strip()
    if not raw:
        return None
    try:
        payload = json.loads(raw)
    except json.JSONDecodeError:
        return None

    best: dict[str, tuple[int, float, str]] = {}
    for entry in _iter_test_entries(payload):
        ident = str(entry.get("testIdentifier") or entry.get("testIdentifierURL") or "")
        target = None
        for candidate in (ANIMATED_TEST, BASELINE_TEST):
            if candidate in ident:
                target = candidate
                break
        if target is None:
            continue

        runs = entry.get("testRuns")
        if not isinstance(runs, list):
            runs = [entry]
        for run in runs:
            if not isinstance(run, dict):
                continue
            for metric in run.get("metrics") or []:
                if not isinstance(metric, dict):
                    continue
                m_id = str(metric.get("identifier") or "")
                m_name = str(metric.get("displayName") or m_id)
                prio = _metric_priority(m_id, m_name)
                if prio == 0:
                    continue
                values = [float(v) for v in (metric.get("measurements") or []) if isinstance(v, (int, float))]
                if not values:
                    continue
                unit = str(metric.get("unitOfMeasurement") or "kB")
                peak_mb = _to_mb(max(values), unit)
                prev = best.get(target)
                if prev is None or prio > prev[0] or (prio == prev[0] and peak_mb > prev[1]):
                    best[target] = (prio, peak_mb, m_name)

    if ANIMATED_TEST in best and BASELINE_TEST in best:
        return {k: (v[1], v[2]) for k, v in best.items()}, "xcresulttool"
    return None


def parse_xcodebuild_log(path: Path) -> tuple[dict[str, tuple[float, str]], str] | None:
    if not path or not path.is_file():
        return None
    best: dict[str, tuple[int, float, str]] = {}
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        match = XCODEBUILD_METRIC_RE.search(line)
        if not match:
            continue
        test_name = match.group("test")
        if test_name not in (ANIMATED_TEST, BASELINE_TEST):
            continue
        m_name = match.group("metric").strip()
        prio = _metric_priority("", m_name)
        if prio == 0:
            continue
        unit = match.group("unit").strip()
        vals_str = match.group("values")
        if vals_str:
            values = [float(x.strip()) for x in vals_str.split(",") if x.strip()]
            raw_peak = max(values) if values else float(match.group("avg"))
        else:
            raw_peak = float(match.group("avg"))
        peak_mb = _to_mb(raw_peak, unit)
        prev = best.get(test_name)
        if prev is None or prio > prev[0] or (prio == prev[0] and peak_mb > prev[1]):
            best[test_name] = (prio, peak_mb, m_name)

    if ANIMATED_TEST in best and BASELINE_TEST in best:
        return {k: (v[1], v[2]) for k, v in best.items()}, "xcodebuild-log"
    return None


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--metrics-json", type=Path, help="JSON from `xcrun xcresulttool get test-results metrics`")
    parser.add_argument("--log", type=Path, help="Fallback xcodebuild log for 09-mascot-memory")
    parser.add_argument("--budget-mb", type=float, default=12.0, help="Max allowed delta in MB (default: 12.0)")
    parser.add_argument("--report", type=Path, help="Optional JSON report output path")
    args = parser.parse_args(argv)

    parsed = None
    if args.metrics_json:
        parsed = parse_xcresult_metrics(args.metrics_json)
    if parsed is None and args.log:
        parsed = parse_xcodebuild_log(args.log)

    if parsed is None:
        print(
            f"ERROR [mascot-memory]: Could not find XCTMemoryMetric measurements for "
            f"{ANIMATED_TEST} and {BASELINE_TEST}.",
            file=sys.stderr,
        )
        return 2

    results, source = parsed
    animated_peak_mb, metric_name = results[ANIMATED_TEST]
    reduce_motion_peak_mb, _ = results[BASELINE_TEST]
    delta_mb = animated_peak_mb - reduce_motion_peak_mb
    passed = delta_mb <= args.budget_mb

    report = {
        "budget_mb": round(args.budget_mb, 3),
        "animated_peak_mb": round(animated_peak_mb, 3),
        "reduce_motion_peak_mb": round(reduce_motion_peak_mb, 3),
        "delta_mb": round(delta_mb, 3),
        "metric_name": metric_name,
        "source": source,
        "passed": passed,
    }
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")

    summary = (
        f"animated={animated_peak_mb:.2f} MB, reduce_motion={reduce_motion_peak_mb:.2f} MB, "
        f"delta={delta_mb:+.2f} MB (budget <= {args.budget_mb:.2f} MB, metric={metric_name}, source={source})"
    )
    if passed:
        print(f"PASS [mascot-memory]: {summary}")
        return 0
    print(f"FAIL [mascot-memory]: {summary}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
