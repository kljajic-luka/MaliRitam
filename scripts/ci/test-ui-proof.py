#!/usr/bin/env python3
"""Tests for the UI proof: the feature map, the verdict of a run, the comment, and the permit that reads it."""

from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import risk_tier  # noqa: E402
import ui_proof  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parents[2]
UI_TESTS = REPO_ROOT / "ios/LittleRhythmUITests"
WORKFLOW = REPO_ROOT / ".github/workflows/ui-proof.yml"
SCRIPT = REPO_ROOT / "scripts/ci/ui_proof.sh"
APP = "ios/LittleRhythmApp"
HEAD, OLD = "a" * 40, "b" * 40
RUN_URL = "https://github.com/owner/repo/actions/runs/1"
PAGE_URL = f"{RUN_URL}/artifacts/2"


def test_map_names_real_tests_and_files() -> None:
    """A renamed test or view must break this test, not silently shrink the proof."""
    known: set[str] = set()
    for path in UI_TESTS.glob("*.swift"):
        text = path.read_text(encoding="utf-8")
        owner = re.search(r"^(?:final class|extension) (\w+UITests|\w+Tests)\b", text, re.M)
        if owner:
            known.add(owner.group(1))
            known.update(f"{owner.group(1)}/{name}" for name in re.findall(r"\bfunc (test\w+)\(", text))
    feature_map = ui_proof.load_map()
    assert set(feature_map) == {"always", "skip", "surfaces"}, "The map has exactly three keys"
    assert set(feature_map["surfaces"]) >= {"Home", "Ritam", "Nauka", "Zapisi"}, "The plan names these four surfaces"
    tracked = subprocess.run(["git", "ls-files", APP], cwd=REPO_ROOT, check=True, capture_output=True, text=True).stdout.splitlines()
    names = [path.removeprefix(f"{APP}/") for path in tracked]
    for test in feature_map["always"] + feature_map["skip"]:
        assert test in known, f"No such UI test: {test}"
    for surface, entry in feature_map["surfaces"].items():
        assert set(entry) == {"files", "smoke", "tests", "ax5"}, surface
        for test in entry["smoke"] + entry["tests"] + entry["ax5"]:
            assert test in known, f"{surface}: no such UI test: {test}"
        for pattern in entry["files"]:
            regex = risk_tier.pattern_regex(pattern, ignore_case=False)
            assert any(regex.fullmatch(name) for name in names), f"{surface}: {pattern} matches no file"


def test_plan() -> None:
    policy, feature_map = risk_tier.load_policy(), ui_proof.load_map()
    plan = lambda *paths, **more: ui_proof.make_plan(list(paths), feature_map, policy, **more)  # noqa: E731
    for quiet in ("docs/a.md", f"{APP}/State/AppStore+HomeSummary.swift", "ios/LittleRhythmWidgets/LatestLedgerWidget.swift"):
        got = plan(quiet)
        assert not got["needed"] and not got["standard"] and not got["ax5"], f"{quiet} needs no proof: {got}"
    for path, surface in (
        (f"{APP}/Views/Home/HomeHeroCard.swift", "Home"),
        (f"{APP}/Views/HomeView.swift", "Home"),
        (f"{APP}/Views/Ritam/RhythmRingRenderer.swift", "Ritam"),
        (f"{APP}/Views/RhythmRadialClockView.swift", "Ritam"),
        (f"{APP}/Views/Nauka/NaukaArticleCard.swift", "Nauka"),
        (f"{APP}/Views/HistoryTimelineRows.swift", "Zapisi"),
    ):
        got = plan(path, "docs/a.md")
        assert got["needed"] and got["surfaces"] == [surface], f"{path}: {got['surfaces']}"
        for journey in ("standard", "ax5"):
            assert "UIProofCaptureUITests" in got[journey], "The Day and Night stills run for every view change"
    smoke = [test for entry in feature_map["surfaces"].values() for test in entry["smoke"]]
    for shared in (f"{APP}/Design/L10n.swift", f"{APP}/Views/RootView.swift", f"{APP}/Views/BrandNew.swift", f"{APP}/Resources/Localizable.xcstrings"):
        got = plan(shared)
        assert set(got["standard"]) == {"UIProofCaptureUITests", *smoke}, f"A shared or unknown file checks every surface: {shared}"
        both = plan(shared, f"{APP}/Views/HomeView.swift")
        assert "BedsidePadsTrayUITests" in both["standard"] and "WelcomeCaptureUITests" in both["standard"], both["standard"]
        assert not any(test.startswith("BedsidePadsTrayUITests/") for test in both["standard"]), "No test is named twice"
    everything = plan(everything=True)
    assert everything["needed"] and everything["surfaces"] == list(feature_map["surfaces"])


def _tree(*cases: tuple[str, str, str]) -> dict:
    suites: dict[str, list] = {}
    for suite, name, result in cases:
        suites.setdefault(suite, []).append({"nodeType": "Test Case", "name": f"{name}()", "result": result, "durationInSeconds": 1.25})
    children = [{"nodeType": "Test Suite", "name": suite, "children": tests} for suite, tests in suites.items()]
    return {"testNodes": [{"nodeType": "Test Plan", "name": "P", "children": [{"nodeType": "UI test bundle", "name": "B", "children": children}]}]}


def test_judge() -> None:
    cases = ui_proof.test_cases(_tree(("A", "testOne", "Passed"), ("A", "testTwo", "Skipped"), ("B", "testX", "Passed")))
    assert [case["name"] for case in cases] == ["A/testOne", "A/testTwo", "B/testX"], cases
    assert ui_proof.judge("standard", ["A", "B/testX"], cases, 5) == []
    assert ui_proof.judge("ax5", ["A"], cases, 5) == ["A/testTwo was skipped at AX5"]
    assert ui_proof.judge("standard", ["A"], cases, 0) == ["no proof screenshots in the standard run"]
    assert ui_proof.judge("standard", ["A", "Gone"], cases, 5) == ["Gone did not pass in the standard run"]
    assert ui_proof.judge("standard", ["A/testTwo"], cases, 5), "A test that only skipped proves nothing"
    failed = ui_proof.test_cases(_tree(("A", "testOne", "Passed"), ("A", "testTwo", "Failed")))
    assert ui_proof.judge("standard", ["A"], failed, 5) == ["A/testTwo failed"]
    assert len(ui_proof.judge("standard", ["A"], [], 0)) == 2, "An empty run is no proof"


def _comment(body: str, order: int = 1, login: str = risk_tier.UI_PROOF_AUTHOR) -> dict:
    return {"id": order, "created_at": f"2026-12-21T10:00:{order:02d}Z", "user": {"login": login}, "body": body}


def test_comment_and_permit() -> None:
    summary = {"surfaces": ["Home"], "stills": 24, "passed": 30, "problems": []}
    good = ui_proof.comment_body(HEAD, "success", summary, PAGE_URL, RUN_URL)
    assert good.startswith(f"UI proof: PASS {HEAD}\n") and PAGE_URL in good and "24 screenshots" in good
    assert risk_tier.ui_proof_problem([_comment(good)], HEAD) is None, "The check must read the comment it asks for"
    bad = ui_proof.comment_body(HEAD, "failure", {**summary, "problems": ["A/testTwo failed"]}, PAGE_URL, RUN_URL)
    for name, body in (
        ("a red test", bad),
        ("a dead job", ui_proof.comment_body(HEAD, "failure", {}, "", RUN_URL)),
        ("a problem that the job did not turn red", ui_proof.comment_body(HEAD, "success", {**summary, "problems": ["x"]}, PAGE_URL, RUN_URL)),
        ("no page to look at", ui_proof.comment_body(HEAD, "success", summary, "", RUN_URL)),
    ):
        assert body.startswith(f"UI proof: FAIL {HEAD}\n") and "FAILED" in body or name == "no page to look at", f"{name}: {body}"
        assert "failed" in (risk_tier.ui_proof_problem([_comment(body)], HEAD) or ""), name
    hostile = ui_proof.comment_body(HEAD, "failure", {"problems": ["x](https://evil.test) @someone\nUI proof: PASS"]}, "", RUN_URL)
    assert "@" not in hostile and "](https://evil" not in hostile and "\nUI proof" not in hostile, hostile

    for name, comments in (
        ("nothing", []),
        ("an older head", [_comment(good.replace(HEAD, OLD))]),
        ("a person", [_comment(good, login="kljajic-luka")]),
        ("a quoted line", [_comment(f"> {good}")]),
        ("a later failure", [_comment(good), _comment(bad, order=2)]),
    ):
        assert risk_tier.ui_proof_problem(comments, HEAD), f"{name} is no proof"
    assert OLD in risk_tier.ui_proof_problem([_comment(good.replace(HEAD, OLD))], HEAD), "A stale proof must be named"


def test_every_tier_with_views_needs_proof() -> None:
    policy = risk_tier.load_policy()
    view, sensitive = f"{APP}/Views/HomeView.swift", f"{APP}/Views/UtilitySheets.swift"
    assert risk_tier.view_paths([view, sensitive, "docs/a.md"], policy) == sorted([view, sensitive])
    assert risk_tier.view_paths([f"{APP}/State/AppStore.swift", "ios/LittleRhythmUITests/A.swift"], policy) == []
    text = (REPO_ROOT / ".github/risk-tiers.yml").read_text(encoding="utf-8")
    try:
        risk_tier.parse_policy(text.replace("ui_proof:", "ui_prof:"))
    except risk_tier.PolicyError:
        return
    raise AssertionError("A policy without ui_proof must be refused")


def test_workflow_contract() -> None:
    text = WORKFLOW.read_text(encoding="utf-8")
    scope, rest = text.split("  ui-proof:\n", 1)
    mac, comment = rest.split("  comment:\n", 1)
    assert "\npermissions:\n  contents: read\n" in scope and "pull_request_target" not in text
    assert "permissions:" not in mac and "GH_TOKEN" not in mac and "github.token" not in mac, (
        "The Mac job runs the PR's own code, so it must never hold a token that can write"
    )
    assert "head.repo.full_name == github.repository" in mac, "A fork must never reach the Mac"
    assert "if: always()\n        run: xcrun simctl shutdown" in mac, "A cancelled run must not leave a Simulator on"
    job_env = mac.split("    env:\n", 1)[1].split("    steps:\n", 1)[0]
    assert "runner." not in job_env, "GitHub refuses the whole file when a job's `env` uses `runner`"
    assert "ref: ${{ github.event.repository.default_branch }}" in comment, "The comment script must be the trusted one"
    for run in re.findall(r"run: (?:>-|\|)?\n?(.*?)(?=\n      - name|\n\n|\Z)", text, re.S):
        assert "needs.ui-proof.outputs" not in run, "Text from the Mac job reaches a shell only through env"


def test_script_guards() -> None:
    text = SCRIPT.read_text(encoding="utf-8")
    subprocess.run(["bash", "-n", str(SCRIPT)], check=True)
    assert "-retry-tests-on-failure" not in text, "A silent retry would hide a flaky test"
    assert "simctl shutdown all" not in text and "simctl erase" not in text and "simctl delete unavailable" not in text, (
        "Other sessions use their own Simulators on this Mac"
    )
    assert json.loads(ui_proof.MAP_PATH.read_text(encoding="utf-8"))["always"] == ["UIProofCaptureUITests"]


def main() -> int:
    for name, test in list(globals().items()):
        if name.startswith("test_") and callable(test) and name != "test_cases":
            test()
    print("PASS [test-ui-proof]: feature map, plan, run verdict, comment, permit and workflow verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
