#!/usr/bin/env python3
"""Tests for flow_metrics.py: what counts, against which tier, and how it reads GitHub. No network."""

from __future__ import annotations

import contextlib
import io
import json
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest import mock

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import flow_metrics as flow  # noqa: E402
import ui_proof  # noqa: E402

NOW = datetime(2026, 12, 22, 12, 0, tzinfo=timezone.utc)
HEAD = "a" * 40
APP = "ios/LittleRhythmApp/Views/HomeView.swift"


def _at(hours_ago: float) -> str:
    return f"{NOW - timedelta(hours=hours_ago):%Y-%m-%dT%H:%M:%SZ}"


def _comment(body: str, hours_ago: float = 1, login: str = "owner", edits: tuple = ()) -> dict:
    return {
        "author": {"login": login}, "authorAssociation": "OWNER" if login == "owner" else "NONE",
        "createdAt": _at(hours_ago), "body": body,
        "userContentEdits": {"nodes": [{"editedAt": _at(ago), "diff": text} for ago, text in edits]},
    }


def _pull(number: int, merged: float | None, tier: str = "T1", opened: float | None = None, **more) -> dict:
    labels = [*([f"tier:{tier}"] if tier else []), *more.get("labels", ())]
    return {
        "number": number, "title": more.get("title", "feat: x"), "body": more.get("body", ""),
        "headRefName": more.get("branch", f"b{number}"), "createdAt": _at(opened if opened is not None else (merged or 0) + 1),
        "mergedAt": None if merged is None else _at(merged), "mergeCommit": {"oid": f"{number:x}".rjust(8, "0") + "0" * 32},
        "labels": {"nodes": [{"name": name} for name in labels]},
        "files": {"nodes": [{"path": path} for path in more.get("files", (APP,))]},
        "timelineItems": {"nodes": [{"__typename": name} for name in more.get("events", ())]},
        "comments": {"nodes": list(more.get("comments", ()))},
    }


def _compute(pulls: list[dict], pushes: dict | None = None, runs: tuple = (), days: int = 14) -> dict:
    return flow.compute(pulls, pushes or {}, list(runs), NOW, days)


def test_lead_time() -> None:
    pushes = {"b1": [NOW - timedelta(hours=90), NOW - timedelta(hours=12), NOW - timedelta(hours=1)]}
    data = _compute([_pull(1, 2, opened=10), _pull(2, 2, opened=5), _pull(3, 2, "T3", opened=4), _pull(4, None), _pull(5, 24 * 20)], pushes)
    tiers = data["lead_time"]["by_tier"]
    assert tiers["T1"]["merged"] == 2, "Open PRs and merges before the window do not count"
    assert (tiers["T1"]["median_hours"], tiers["T1"]["p90_hours"]) == (6.5, 10.0), f"last push before opening, else opening: {tiers['T1']}"
    assert tiers["T3"]["median_hours"] == 2.0 and tiers["T0"]["median_hours"] is None
    assert flow.spread([float(n) for n in range(1, 11)])["p90_hours"] == 9.0
    assert data["merged_per_day"] == round(3 / 14, 2)


def test_no_human_touch_is_only_what_github_proves() -> None:
    on, off = "AutoSquashEnabledEvent", "AutoMergeDisabledEvent"
    touch = _compute([
        _pull(1, 1, events=(on,)), _pull(2, 1, events=(on, off)), _pull(3, 1),
        _pull(4, 1, "T3", events=(on,), labels=("po-approved",)),
    ])["no_human_touch"]
    assert touch == {"auto_merged_without_po_approval": 1, "share": 0.25, "merged_directly_without_po_approval": 2, "po_approved": 1}, touch


def test_repairs() -> None:
    broken = _pull(16, 40, "T2")
    sha = broken["mergeCommit"]["oid"][:8]
    cases = [
        ("main watch names the commit", _pull(2, 10, title=f"revert: main is red after {sha}"), ("revert", "T2")),
        ("the revert button names the PR", _pull(2, 10, title='Revert "feat: x"', body="Reverts o/r#16"), ("revert", "T2")),
        ("a fix of the same code", _pull(2, 10, title="fix(ios): y"), ("fix-forward", "T2")),
        ("any type that names it", _pull(2, 10, title="ci: y", body="Repairs #16", files=()), ("fix-forward", "T2")),
        ("a fix of other code", _pull(2, 10, title="fix: y", files=("scripts/a.py",)), None),
        ("shared tests and docs are no repair", _pull(2, 10, title="fix: y", files=("docs/a.md",)), None),
        ("a feature on the same code", _pull(2, 10), None),
        ("a revert of something older", _pull(2, 10, title="revert: main is red after 99999999"), None),
        ("prefixes are not types", _pull(2, 10, title="fixture: y"), None),
    ]
    for name, pull, expected in cases:
        found = _compute([pull, broken])["repairs_48h"]
        assert [(item["kind"], item["tier"]) for item in found] == ([expected] if expected else []), f"{name}: {found}"
    late = _pull(2, 10, title="fix: y"), _pull(16, 59, "T2")
    assert not _compute(list(late))["repairs_48h"], "49 hours later is a new problem"
    assert flow.code_files(_pull(1, 1, files=(APP, "ios/LittleRhythmUITests/A.swift", "scripts/ci/test-a.py", "docs/a.md", "x/feature-map.json"))) == {APP}


def test_red_ci() -> None:
    run = lambda branch, workflow, *causes: {"branch": branch, "workflow": workflow, "causes": list(causes)}  # noqa: E731
    red = _compute([], runs=(
        run("feat/a", "CI", "Mac gate: Core tests"), run("feat/a", "CI", "Mac gate: Core tests", "Tier 1: Lint"),
        run("feat/a", "UI proof", "UI proof: tests"), run("feat/b", "X", "X: y"), run("feat/a", "Risk tier"),
        run("scratch/a", "CI", "Tier 1: Lint"), run("scratch/a", "Risk tier"),
    ))["red_ci"]
    assert red["runs"] == 4 and red["risk_tier_waits"] == 1 and len(red["top_causes"]) == 3, red
    assert red["top_causes"][0] == {"cause": "Mac gate: Core tests", "runs": 2}, red


def test_run_causes() -> None:
    failed = {"name": "Checkout", "conclusion": "success"}, {"name": "Run the gate", "conclusion": "failure"}
    jobs = [
        {"id": 1, "name": "Mac gate", "conclusion": "failure", "steps": list(failed)},
        {"id": 2, "name": "Tier 1: Fast Guardrails (Copy)", "conclusion": "failure", "steps": list(failed)},
        {"id": 3, "name": "Tier 2: Secrets", "conclusion": "skipped", "steps": []},
    ]
    notes = [{"message": "Mac gate step failed: Core tests (exit 1)"}, {"message": "Process completed with exit code 1."}]

    def answer(*args: str):
        return notes if "annotations" in args[1] else {"jobs": jobs}

    with mock.patch.object(flow.risk_tier, "gh_json", answer):
        causes = flow.run_causes("o/r", {"id": 9, "name": "CI"})
        assert causes == ["Mac gate: Core tests", "Tier 1: Run the gate"], causes
        notes.clear()
        assert flow.run_causes("o/r", {"id": 9, "name": "CI"})[0] == "Mac gate: Run the gate"
        jobs.clear()
        assert flow.run_causes("o/r", {"id": 9, "name": "CI"}) == ["CI: the workflow did not start"]
    gate = (Path(__file__).parent / "mac_gate.sh").read_text(encoding="utf-8")
    assert "Mac gate step failed: $name (exit $code)" in gate, "flow_metrics.py reads this line"


def test_ui_proof_history() -> None:
    summary = {"stills": 2, "surfaces": ["Home"], "passed": 4, "retried": ["A/testX", "A/testY"]}
    flaky = ui_proof.comment_body(HEAD, "success", summary, "https://page", "https://run")
    clean = ui_proof.comment_body(HEAD, "success", summary | {"retried": []}, "https://page", "https://run")
    failed = ui_proof.comment_body(HEAD, "failure", {}, "", "https://run")
    bot = flow.UI_PROOF_AUTHOR
    assert ui_proof.COMMENT_AUTHOR == f"{bot}[bot]", "GraphQL leaves out the [bot] that REST shows"
    pulls = [
        _pull(1, 1, comments=[_comment(clean, 9, bot, edits=((1, clean), (2, flaky), (9, failed), (24 * 30, failed)))]),
        _pull(2, None, comments=[_comment(clean, 1, bot), _comment(flaky, 1, "someone")]),
    ]
    proof = _compute(pulls)["ui_proof"]
    assert (proof["runs"], proof["failed"], proof["with_second_try"]) == (4, 1, 1), proof
    assert proof["second_try_tests"] == [{"pr": 1, "test": "A/testX"}, {"pr": 1, "test": "A/testY"}], proof


def test_t3_switch() -> None:
    ok, no = _comment(f"Reviewer verdict: APPROVE {HEAD}\n\nok", 5), _comment(f"Reviewer verdict: REQUEST CHANGES {HEAD}\n\nno", 6)
    fake = _comment(f"Reviewer verdict: APPROVE {HEAD}", 9, "stranger")
    t2 = [_pull(100 + n, 60 + n, "T2", files=()) for n in range(50)]
    cases = [
        ("ready", [*t2, _pull(1, 3, "T3", comments=[ok])], True),
        ("49 merges", [*t2[1:], _pull(1, 3, "T3", comments=[ok])], False),
        ("a T3 PR was sent back first", [*t2, _pull(1, 3, "T3", comments=[ok, no])], False),
        ("only a stranger approved", [*t2, _pull(1, 3, "T3", comments=[fake])], False),
        ("a T2 merge was reverted a week later", [*[_pull(100 + n, 200 + n, "T2", files=()) for n in range(50)], _pull(1, 5, title='Revert "x"', body="Reverts o/r#100")], False),
        ("a T2 merge was reverted", [*t2, _pull(1, 50, title='Revert "x"', body="Reverts o/r#100")], False),
    ]
    for name, pulls, expected in cases:
        assert _compute(pulls)["t3_switch"]["ready"] is expected, f"{name}: {_compute(pulls)['t3_switch']}"


def test_command() -> None:
    calls = []

    def answer(*args: str):
        calls.append(args)
        if "graphql" in args:
            again = any(arg.startswith("after=") for arg in args)
            page = [_pull(2, 2, title="SCRATCH: y"), _pull(3, 2, branch="scratch/z")] if again else [_pull(1, 2, "T2")]
            return {"data": {"search": {"pageInfo": {"hasNextPage": not again, "endCursor": "c"}, "nodes": page}}}
        if "/activity" in args[-1]:
            return [[{"ref": "refs/heads/b1", "timestamp": _at(8)}]]
        if "/jobs" in args[1]:
            return {"jobs": []}
        return [{"workflow_runs": [{"id": 1, "name": "Risk tier", "head_branch": "b1"}, {"id": 2, "name": "CI", "head_branch": "b1"}]}]

    class Clock(datetime):
        @classmethod
        def now(cls, tz=None):
            return NOW

    with mock.patch.object(flow.risk_tier, "gh_json", answer), mock.patch.object(flow.risk_tier, "repo_slug", lambda: "o/r"), \
            mock.patch.object(flow, "datetime", Clock):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            assert flow.main(["--json"]) == 0
        data = json.loads(out.getvalue())
        text = io.StringIO()
        with contextlib.redirect_stdout(text):
            assert flow.main([]) == 0
    assert data["schema"] == flow.SCHEMA and data["merged"] == 1 and data["lead_time"]["all"]["median_hours"] == 6.0, data
    assert data["red_ci"]["risk_tier_waits"] == 3 and data["red_ci"]["runs"] == 3, data["red_ci"]
    assert "| T2 | 1 | 6h 00m |" in text.getvalue() and "| - |" in text.getvalue(), text.getvalue()
    assert all("base:main" in " ".join(call) for call in calls if "graphql" in call), "Other bases are scratch work"


def main() -> int:
    tests = [value for name, value in sorted(globals().items()) if name.startswith("test_")]
    for test in tests:
        test()
    print(f"PASS [test-flow-metrics]: lead time, repairs, red CI, second tries and the T3 switch ({len(tests)} tests) verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
