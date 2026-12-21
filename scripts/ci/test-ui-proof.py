#!/usr/bin/env python3
"""Tests for the UI proof: the feature map, the verdict of a run, the comment, and the permit that reads it."""

from __future__ import annotations

import contextlib
import io
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import risk_tier  # noqa: E402
import ui_proof  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parents[2]
WORKFLOW = REPO_ROOT / ".github/workflows/ui-proof.yml"
SCRIPT = REPO_ROOT / "scripts/ci/ui_proof.sh"
APP = "ios/LittleRhythmApp"
HEAD, OLD = "a" * 40, "b" * 40
RUN_URL = "https://github.com/owner/repo/actions/runs/1"
PAGE_URL = f"{RUN_URL}/artifacts/2"


def test_map_names_real_tests_and_files() -> None:
    """A renamed test or view must break this test, not silently shrink the proof."""
    known = ui_proof.known_tests()
    known |= {test.split("/")[0] for test in known}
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


def test_plan_reads_the_pr_files() -> None:
    """A moved view still counts: Risk tier sees its old path too, so a plan that missed it would leave the PR red."""
    files = [{"filename": "docs/HomeView.swift", "previous_filename": f"{APP}/Views/HomeView.swift", "status": "renamed"}]
    out = io.StringIO()
    with patched(risk_tier, repo_slug=lambda: "owner/repo", gh_pages=lambda path: files), contextlib.redirect_stdout(out):
        assert ui_proof.main(["plan", "--pr", "7"]) == 0
    assert json.loads(out.getvalue())["surfaces"] == ["Home"], out.getvalue()


def test_script_keeps_foreign_folders() -> None:
    if sys.platform != "darwin":
        print("SKIP [ui_proof.sh folders]: macOS only.")
        return
    with tempfile.TemporaryDirectory() as tmp:
        stub, out = Path(tmp) / "bin", Path(tmp) / "mine"
        stub.mkdir()
        (stub / "xcrun").write_text("#!/bin/sh\necho '{\"devices\":{}}'\n", encoding="utf-8")
        (stub / "xcrun").chmod(0o755)
        (out / "results").mkdir(parents=True)
        (out / "results/keep.txt").write_text("x", encoding="utf-8")
        env = {**os.environ, "UI_PROOF_OUT": str(out), "UI_PROOF_NAME": "test"}
        # The script puts Homebrew first in PATH, so a function stands in for xcrun.
        call = lambda *args: subprocess.run(  # noqa: E731
            ["/bin/bash", "-c", f'xcrun() {{ "{stub}/xcrun" "$@"; }}; export -f xcrun; exec "{SCRIPT}" "$@"', "_", *args],
            env=env, capture_output=True, text=True,
        )
        for args in (("cleanup",), ("run", "--plan", "/dev/null")):
            done = call(*args)
            assert (out / "results/keep.txt").is_file(), f"{args} touched a folder it did not make: {done}"
        (out / ".ui-proof").write_text("", encoding="utf-8")
        assert call("cleanup").returncode == 0 and not out.exists(), "cleanup removes its own folder"


def _tree(*cases: tuple[str, str, str]) -> dict:
    suites: dict[str, list] = {}
    for suite, name, result in cases:
        suites.setdefault(suite, []).append({"nodeType": "Test Case", "name": f"{name}()", "result": result, "durationInSeconds": 1.25})
    children = [{"nodeType": "Test Suite", "name": suite, "children": tests} for suite, tests in suites.items()]
    return {"testNodes": [{"nodeType": "Test Plan", "name": "P", "children": [{"nodeType": "UI test bundle", "name": "B", "children": children}]}]}


def test_judge() -> None:
    def judge(cases: tuple, second: tuple = (), expected: tuple = ("A/testOne", "A/testTwo"), stills: int = 5, code: str = "") -> tuple:
        code = code or ("65" if "Failed" in str(cases) else "0")
        return ui_proof.judge("standard", set(expected), ui_proof.test_cases(_tree(*cases)), ui_proof.test_cases(_tree(*second)), stills, code)

    one, two = ("A", "testOne", "Passed"), ("A", "testTwo", "Passed")
    red = ("A", "testTwo", "Failed")
    assert [case["name"] for case in ui_proof.test_cases(_tree(one, two, ("B", "testX", "Passed")))] == ["A/testOne", "A/testTwo", "B/testX"]
    assert judge((one, two)) == ([], [])
    assert judge((one, two), stills=0)[0] == ["no proof screenshots in the standard run"]
    assert judge((one,))[0] == ["A/testTwo never ran in the standard run"], "A run that was cut off is no proof"
    assert judge((one, red)) == (["A/testTwo failed"], [])
    assert judge((one, red), second=(red,)) == (["A/testTwo failed"], [])
    assert judge((one, red), second=(two,)) == ([], ["A/testTwo"]), "A second try counts, and is named"
    assert judge((one, ("A", "testTwo", "Skipped")), second=(two,))[0] == ["A/testTwo skipped"], "A skip gets no second try"
    assert judge((one,), second=(two,))[0] == ["A/testTwo never ran in the standard run"]
    assert judge((one, two), code="65")[0] and judge((one, two), code="unknown")[0], "A red run with no red test is no proof"
    assert judge((one, two, red))[0] == judge((one, red, two))[0] == ["A/testTwo failed"], "A failure wins over a pass of the same test"
    assert judge((), expected=())[0], "An empty run is no proof"


def test_expected_tests() -> None:
    every = {(path.name, name) for path in ui_proof.UI_TESTS.glob("*.swift") for name in re.findall(r"\bfunc (test\w+)\(", path.read_text(encoding="utf-8"))}
    assert len(ui_proof.known_tests()) == len(every), "A UI test file declares its class in a way known_tests() does not see"
    plan = ui_proof.make_plan([f"{APP}/Views/HomeView.swift"], ui_proof.load_map(), risk_tier.load_policy())
    standard, ax5 = ui_proof.expected_tests("standard", plan), ui_proof.expected_tests("ax5", plan)
    assert "BedsideMomentPillUITests/testNightPill" in standard and "BedsideMomentPillUITests/testStartPillClosesInTheBackgroundAndTheTimerStays" in standard
    assert not standard & set(plan["skip"]), "A test that is left out on purpose is not missing"
    assert {"UIProofCaptureUITests/testDaySurfaces", "UIProofCaptureUITests/testNightSurfaces"} <= standard & ax5
    assert set(plan["ax5"][1:]) <= ax5


@contextlib.contextmanager
def patched(module, **fakes):
    saved = {name: getattr(module, name) for name in fakes}
    for name, fake in fakes.items():
        setattr(module, name, fake)
    try:
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            yield
    finally:
        for name, value in saved.items():
            setattr(module, name, value)


def test_collect_command() -> None:
    """Green runs pass. A bad, missing or cut-off run makes the command, and so the job, red."""

    def collect(results: dict) -> tuple[int, dict]:
        with tempfile.TemporaryDirectory() as tmp:
            work, out = Path(tmp) / "results", Path(tmp) / "out"
            work.mkdir()
            out.mkdir()
            (work / "plan.json").write_text(json.dumps({"surfaces": ["Home"], "standard": ["A"], "ax5": ["A"], "skip": []}), encoding="utf-8")
            for name, result in results.items():
                (work / f"{name}.xcresult").mkdir()
                (work / f"{name}.exit").write_text("65\n" if result == "Failed" else "0\n", encoding="utf-8")

            def xcresult(*args: str) -> str:
                name = Path(args[-1]).stem
                if name not in results:
                    raise subprocess.CalledProcessError(1, "xcresulttool")
                return json.dumps(_tree(("A", "testOne", results[name])))

            with patched(
                ui_proof, xcresult=xcresult, inline_jpeg=lambda png, _: "data:,", known_tests=lambda: {"A/testOne"},
                export_stills=lambda bundle, folder: [Path("Proof Home Day.png"), Path("other.png")],
            ):
                code = ui_proof.main(["collect", "--results", str(work), "--out", str(out), "--sha", HEAD])
            page = (out / "ui-proof.html").read_text(encoding="utf-8")
            assert HEAD in page and ("second try" in page) == ("standard-retry" in results and results["standard-retry"] == "Passed")
            return code, json.loads((out / "summary.json").read_text(encoding="utf-8"))

    green = {"standard": "Passed", "ax5": "Passed"}
    code, summary = collect(green)
    assert (code, summary["problems"], summary["stills"], summary["passed"]) == (0, [], 4, 2), summary
    code, summary = collect({**green, "standard": "Failed", "standard-retry": "Passed"})
    assert (code, summary["retried"], summary["passed"]) == (0, ["A/testOne"], 2), summary
    for name, results in (
        ("a red AX5 run", {**green, "ax5": "Failed"}),
        ("a red standard run", {**green, "standard": "Failed"}),
        ("a red second try", {**green, "standard": "Failed", "standard-retry": "Failed"}),
        ("a skipped test", {**green, "ax5": "Skipped"}),
        ("an AX5 run that never started", {"standard": "Passed"}),
    ):
        code, summary = collect(results)
        assert code == 1 and summary["problems"], f"{name} must be red"


def test_retry_command() -> None:
    def retry(failed: int) -> list[str]:
        cases = [("A", f"test{n}", "Failed") for n in range(failed)] + [("A", "testFine", "Passed"), ("A", "testSkip", "Skipped")]
        out = io.StringIO()
        with patched(ui_proof, xcresult=lambda *args: json.dumps(_tree(*cases))), contextlib.redirect_stdout(out):
            assert ui_proof.main(["retry", "--results", "/x", "--journey", "ax5"]) == 0
        return out.getvalue().split()

    assert retry(2) == ["A/test0", "A/test1"]
    assert retry(ui_proof.MAX_RETRIES + 1) == [], "Many failures are a broken build, not a slow Mac"


def test_comment() -> None:
    summary = {"surfaces": ["Home"], "stills": 24, "passed": 30, "problems": []}
    good = ui_proof.comment_body(HEAD, "success", summary, PAGE_URL, RUN_URL)
    assert good.startswith(f"UI proof: PASS {HEAD}\n") and PAGE_URL in good and "24 screenshots" in good and "second try" not in good
    shaky = ui_proof.comment_body(HEAD, "success", {**summary, "retried": ["A/testTwo"]}, PAGE_URL, RUN_URL)
    assert shaky.startswith(f"UI proof: PASS {HEAD}\n") and "Passed only on the second try: A/testTwo" in shaky, "Never a silent retry"
    for name, result, data, page in (
        ("a red job", "failure", summary, PAGE_URL),
        ("a dead job", "failure", {}, ""),
        ("a problem that the job did not turn red", "success", {**summary, "problems": ["x"]}, PAGE_URL),
        ("no page to look at", "success", summary, ""),
    ):
        assert ui_proof.comment_body(HEAD, result, data, page, RUN_URL).startswith(f"UI proof: FAIL {HEAD}\n"), name
    hostile = ui_proof.comment_body(HEAD, "failure", {"problems": ["x](https://evil.test) @someone\nUI proof: PASS"]}, "", RUN_URL)
    assert "@" not in hostile and "](https://evil" not in hostile and "\nUI proof" not in hostile, hostile


def test_comment_command() -> None:
    """One comment per PR, always followed by a new Risk tier run, and never for an older head."""
    calls: list = []
    old = [{"id": 5, "user": {"login": "someone"}, "body": "UI proof: hi"}, {"id": 9, "user": {"login": ui_proof.COMMENT_AUTHOR}, "body": "UI proof: FAIL x"}]

    def gh_json(*args):
        if "-X" not in args:
            return {"head": {"sha": HEAD}}
        calls.append(args[2:4])
        return {"html_url": "https://example.test"}

    def run(sha: str, comments: list) -> list:
        calls.clear()
        os.environ["UI_PROOF_RUN_URL"] = RUN_URL
        with patched(
            risk_tier, gh_json=gh_json, gh_pages=lambda path: comments, repo_slug=lambda: "owner/repo",
            rerun_check=lambda repo, sha, wait_seconds=0: calls.append(("rerun", sha)),
        ):
            assert ui_proof.main(["comment", "--pr", "7", "--sha", sha, "--job-result", "success"]) == 0
        return list(calls)

    assert run(HEAD, []) == [("POST", "repos/owner/repo/issues/7/comments"), ("rerun", HEAD)]
    assert run(HEAD, old) == [("PATCH", "repos/owner/repo/issues/comments/9"), ("rerun", HEAD)]
    assert run(OLD, old) == [], "An old run must not overwrite the proof of a newer head"


def _run(number: int, result: str | None, sha: str = HEAD, repo: str = "owner/repo") -> dict:
    return {"id": number, "run_number": number, "head_sha": sha, "head_repository": {"full_name": repo}, "html_url": RUN_URL, "result": result}


def _check(path: str | dict, runs: list[dict], comments: tuple = (), labels: tuple = ()) -> int:
    """The real `risk_tier.py check` against stubbed GitHub data."""
    entry = path if isinstance(path, dict) else {"filename": path}
    files = [{"status": "modified", "additions": 1, "deletions": 0, **entry}]

    def gh_json(*args):
        url = args[1]
        if f"/workflows/{risk_tier.UI_PROOF_WORKFLOW}/runs" in url:
            return {"workflow_runs": runs}
        if url.endswith("/jobs?per_page=100"):
            result = next(run["result"] for run in runs if f"/runs/{run['id']}/" in url)
            return {"jobs": [{"name": "UI proof scope", "conclusion": "success"}, {"name": "UI proof", "conclusion": result}]}
        return {"head": {"sha": HEAD}, "labels": [{"name": name} for name in labels], "changed_files": 1}

    summary = os.environ.pop("GITHUB_STEP_SUMMARY", None)
    try:
        with patched(
            risk_tier, gh_json=gh_json, repo_slug=lambda: "owner/repo", set_tier_label=lambda *args: None,
            gh_pages=lambda path: files if path.endswith("/files") else list(comments),
        ):
            return risk_tier.main(["check", "--pr", "7", "--head-sha", HEAD])
    finally:
        if summary is not None:
            os.environ["GITHUB_STEP_SUMMARY"] = summary


def test_risk_tier_needs_the_job() -> None:
    view = f"{APP}/Views/HomeView.swift"
    moved = {"filename": "ios/LittleRhythmUITests/Old.swift", "status": "renamed", "previous_filename": view}
    forged = {"id": 1, "created_at": "2026-12-21T10:00:00Z", "author_association": "OWNER", "user": {"login": "github-actions[bot]"}, "body": f"UI proof: PASS {HEAD}"}
    for name, path, runs, code in (
        ("a view with no proof", view, [], 1),
        ("a view with a green job", view, [_run(1, "success")], 0),
        ("a red job", view, [_run(1, "failure")], 1),
        ("a job that ran out of time", view, [_run(1, "timed_out")], 1),
        ("a newer red job", view, [_run(1, "success"), _run(2, "failure")], 1),
        ("a newer green job", view, [_run(2, "success"), _run(1, "failure")], 0),
        ("a cancelled rerun after a green job", view, [_run(1, "success"), _run(2, "cancelled")], 0),
        ("a skipped job", view, [_run(1, "skipped")], 1),
        ("a running job", view, [_run(1, None)], 1),
        ("a green job on another head", view, [_run(1, "success", sha=OLD)], 1),
        ("a green job from a fork", view, [_run(1, "success", repo="stranger/repo")], 1),
        ("a view moved out of its folder", moved, [], 1),
        ("no view at all", "docs/a.md", [], 0),
    ):
        assert _check(path, runs) == code, name
    assert _check(view, [], comments=(forged,)) == 1, "A comment is never proof"
    verdict = {**forged, "body": f"Reviewer verdict: APPROVE {HEAD}"}
    sensitive = f"{APP}/Views/UtilitySheets.swift"
    assert _check(sensitive, [], comments=(verdict,), labels=("po-approved",)) == 1, "T3 with a view needs the proof too"
    assert _check(sensitive, [_run(1, "success")], comments=(verdict,), labels=("po-approved",)) == 0


def test_view_paths() -> None:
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
    assert "needs.ui-proof.result == 'success' || needs.ui-proof.result == 'failure'" in comment, "A cancelled run says nothing"
    assert f'    name: "{risk_tier.UI_PROOF_JOB}"\n' in mac and WORKFLOW.name == risk_tier.UI_PROOF_WORKFLOW, "Risk tier asks by these names"
    assert "actions: read" in (REPO_ROOT / ".github/workflows/risk-tier.yml").read_text(encoding="utf-8")
    step, job = (int(value) for value in (re.search(rf"^{pad}timeout-minutes: (\d+)$", mac, re.M).group(1) for pad in ("        ", "    ")))
    assert step < job, "The step must run out of time before the job, or no comment is written"
    for script in re.findall(r"^        run: .*?(?=^      \S|^  \S|\Z)", text, re.S | re.M):
        assert "outputs." not in script, f"Text from the PR reaches a shell only through env: {script}"


def test_script_guards() -> None:
    text = SCRIPT.read_text(encoding="utf-8")
    subprocess.run(["bash", "-n", str(SCRIPT)], check=True)
    assert 'run_journey ax5 "$AX5_SIZE"' in text and 'run_journey standard "$STANDARD_SIZE"' in text, "Both text sizes are run"
    assert text.index("  take_turn #") < text.index('rm -rf "$OUT/results" "$OUT/proof"'), "One proof at a time, from the first deletion on"
    assert "-retry-tests-on-failure" not in text, "xcodebuild's own retry is silent and would hide a flaky test"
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
