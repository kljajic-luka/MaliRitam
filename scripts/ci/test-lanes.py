#!/usr/bin/env python3
"""Tests for parallel lanes: lane_overlap.py and its workflow, and the drift check that keeps shared status docs away."""

from __future__ import annotations

import contextlib
import importlib.util
import io
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import lane_overlap  # noqa: E402
import risk_tier  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parents[2]
LANE_YML = REPO_ROOT / ".github/workflows/lane-overlap.yml"
spec = importlib.util.spec_from_file_location("check_docs_drift", REPO_ROOT / "scripts/check-docs-drift.py")
drift = importlib.util.module_from_spec(spec)
spec.loader.exec_module(drift)

HOME, FEED = "ios/LittleRhythmApp/Views/HomeView.swift", "ios/LittleRhythmApp/Views/FeedSheet.swift"


def _pull(number: int, *swift: str, base: str = "main", title: str = "feat: x", sha: str = "", cut_off: bool = False) -> dict:
    return {
        "number": number, "title": title, "branch": f"b{number}", "base": base, "sha": sha or f"{number:040x}",
        "lanes": ["lane:ui"], "swift": set(swift), "cut_off": cut_off,
    }


def test_who_goes_first() -> None:
    revert = f"{lane_overlap.REVERT_TITLE} 1234abcd"
    cases = [
        ("alone", [_pull(1, HOME)], {1: "success"}),
        ("different files", [_pull(1, HOME), _pull(2, FEED)], {1: "success", 2: "success"}),
        ("same file: the older one keeps it", [_pull(2, HOME, FEED), _pull(1, HOME)], {1: "success", 2: "failure"}),
        ("docs only never overlap", [_pull(1), _pull(2)], {1: "success", 2: "success"}),
        ("a chain: a waiting PR still holds its files", [_pull(1, HOME), _pull(2, HOME, FEED), _pull(3, FEED)], {1: "success", 2: "failure", 3: "failure"}),
        ("a stacked PR has another base", [_pull(1, HOME), _pull(2, HOME, base="b1")], {1: "success", 2: "success"}),
        ("a revert of a broken main goes first", [_pull(1, HOME), _pull(2, HOME, title=revert)], {1: "failure", 2: "success"}),
        ("an unlisted file could overlap", [_pull(1, cut_off=True)], {1: "failure"}),
    ]
    for name, pulls, expected in cases:
        got = {pull["number"]: lane_overlap.judge(pull, pulls)[0] for pull in pulls}
        assert got == expected, f"{name}: expected {expected}, got {got}"
    text = lane_overlap.judge(_pull(9, HOME, FEED), [_pull(3, HOME, FEED), _pull(5, HOME), _pull(9, HOME, FEED)])[1]
    assert "#3 goes first" in text and "FeedSheet.swift and 1 more" in text and "#5" in text, text
    long = f"ios/{'x' * 200}.swift"
    assert len(lane_overlap.judge(_pull(2, long), [_pull(1, long)])[1]) <= lane_overlap.DESCRIPTION_LIMIT, "GitHub refuses a longer text"
    assert f'REVERT_TITLE="{lane_overlap.REVERT_TITLE}"' in (REPO_ROOT / "scripts/ci/main_watch.sh").read_text(encoding="utf-8")


def test_swift_files() -> None:
    files = [
        {"filename": HOME},
        {"filename": "ios/New.swift", "previous_filename": "ios/Old.swift"},
        {"filename": "docs/swift.md"},
        {"filename": "ios/CHANGELOG.md"},
    ]
    assert lane_overlap.swift_files(files) == {HOME, "ios/New.swift", "ios/Old.swift"}, "A rename holds both names"


def _github(files: dict[int, list[str]], refuse: str = "") -> tuple[dict, list[tuple]]:
    """Stubbed GitHub: open PRs by number with their files. Returns (stubs, status writes)."""
    writes: list[tuple] = []

    def pages(path: str) -> list[dict]:
        found = re.fullmatch(r"repos/owner/repo/pulls(?:/(\d+)/files)?", path)
        assert found, f"unexpected GitHub path {path}"
        if found.group(1):
            return [{"filename": name} for name in files[int(found.group(1))]]
        return [
            {"number": n, "title": f"feat: {n}", "head": {"ref": f"b{n}", "sha": f"{n:040x}"}, "base": {"ref": "main"}, "labels": [{"name": "lane:ui"}, {"name": "tier:T1"}]}
            for n in files
        ]

    def write(*args: str) -> dict:
        fields = dict(part.split("=", 1) for flag, part in zip(args, args[1:]) if flag == "-f")
        sha = args[3].rsplit("/", 1)[1]
        if sha == refuse:
            raise subprocess.CalledProcessError(1, "gh", stderr="refused")
        assert args[:3] == ("api", "-X", "POST") and fields["context"] == "Lane overlap", args
        writes.append((int(sha, 16), fields["state"]))
        return {}

    return {"gh_pages": pages, "gh_json": write, "repo_slug": lambda: "owner/repo"}, writes


def _run(stubs: dict, *argv: str) -> tuple[int, str]:
    saved = {name: getattr(risk_tier, name) for name in stubs}
    summary = os.environ.pop("GITHUB_STEP_SUMMARY", None)
    out = io.StringIO()
    try:
        for name, stub in stubs.items():
            setattr(risk_tier, name, stub)
        with contextlib.redirect_stdout(out):
            return lane_overlap.main(list(argv)), out.getvalue()
    finally:
        for name, original in saved.items():
            setattr(risk_tier, name, original)
        if summary is not None:
            os.environ["GITHUB_STEP_SUMMARY"] = summary


def test_scan_command() -> None:
    stubs, writes = _github({7: [HOME, "docs/a.md"], 8: [HOME], 9: [FEED]})
    code, out = _run(stubs, "scan")
    assert code == 0 and sorted(writes) == [(7, "success"), (8, "failure"), (9, "success")], f"One status per open PR: {writes}\n{out}"
    assert "| #8 | lane:ui | `b8` | failure: #7 goes first" in out, out
    stubs, writes = _github({7: [HOME], 8: [HOME]}, refuse=f"{7:040x}")
    code, out = _run(stubs, "scan")
    assert code == 1 and writes == [(8, "failure")], f"One refused status must not hide the others, and must be red: {writes}"
    stubs, writes = _github({})
    assert _run(stubs, "scan")[0] == 0 and not writes

    shared = [_pull(1, HOME), _pull(2, HOME, sha="f" * 40), _pull(3, sha="f" * 40)]
    saved, lane_overlap.load_pulls = lane_overlap.load_pulls, lambda repo: shared
    try:
        stubs, writes = _github({})
        _run(stubs, "scan")
    finally:
        lane_overlap.load_pulls = saved
    assert (int("f" * 40, 16), "failure") in writes and len(writes) == 2, f"Two PRs on one commit: the red result wins: {writes}"


def test_claims_command() -> None:
    stubs, _ = _github({7: [HOME], 8: [FEED]})
    stubs["git"] = lambda *args: "b8\n"
    code, out = _run(stubs, "claims", HOME, FEED, "docs/a.md")
    assert code == 1 and "#7" in out and "#8" not in out, f"Another PR's file is a claim, this branch's own is not: {out}"
    code, out = _run(stubs, "claims", FEED)
    assert code == 0, out


def test_workflow_contract() -> None:
    text = LANE_YML.read_text(encoding="utf-8")
    assert "    name: Lane overlap" not in text and 'name: "Lane overlap"' not in text, "The job must not share the status's name"
    assert lane_overlap.CONTEXT == "Lane overlap", "The required check context must stay exactly 'Lane overlap'"
    for event in ("opened", "synchronize", "reopened", "edited", "closed"):
        assert event in text, f"The scan must run on '{event}'"
    assert "cancel-in-progress: false" in text and "  group: lane-overlap\n" in text, "One scan at a time, across all PRs"
    assert "ref: ${{ github.event.repository.default_branch }}" in text, "The script must come from the default branch"
    assert "statuses: write" in text and "contents: write" not in text


def _tree(root: Path) -> None:
    files = {
        "docs/HANDOFF.md": "# Pointer\n\nSee [plan](plans/p.md). Notes before `2026-12-21` are in git.\n",
        ".github/PULL_REQUEST_TEMPLATE.md": "## Summary\n\n## Handoff\n",
        "AGENTS.md": "Lanes: `ui`, `core`, `ops`.\n",
        ".agents/skills/x/references/y.md": "Use the ui lane.\n",
        "docs/design/old.md": "History: Account A, TASK_BOARD.\n",
    }
    for name, text in files.items():
        (root / name).parent.mkdir(parents=True, exist_ok=True)
        (root / name).write_text(text, encoding="utf-8")


def test_no_shared_status_docs() -> None:
    pointer = "# Pointer\n\nSee [plan](plans/p.md).\n"
    cases = [
        ("clean", None, "", ""),
        ("the board is back", "docs/TASK_BOARD.md", "# Board\n", "TASK_BOARD.md is back"),
        ("a dated bullet", "docs/HANDOFF.md", pointer + "- **2026-12-22 · ui · Pads:** done\n", "is a pointer"),
        ("a dated heading", "docs/HANDOFF.md", pointer + "## 2026-12-22 pads\n", "is a pointer"),
        ("a long pointer", "docs/HANDOFF.md", pointer + "note\n" * 40, "is a pointer"),
        ("no active plan", "docs/HANDOFF.md", "# Pointer\n", "active plan"),
        ("no hand-off in the template", ".github/PULL_REQUEST_TEMPLATE.md", "## Summary\n", "'## Handoff' section"),
        ("an old lane name", "AGENTS.md", "Account B owns storage.\n", "AGENTS.md:1 still says 'Account B'"),
        ("an old trailer in a skill", ".agents/skills/x/references/y.md", "ok\nAccount: C\n", "y.md:2 still says 'Account: C'"),
    ]
    for name, path, text, expected in cases:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            _tree(root)
            if path:
                (root / path).write_text(text, encoding="utf-8")
            errors = drift.validate_no_shared_status_docs(root)
            assert (len(errors) == 1 and expected in errors[0]) if expected else not errors, f"{name}: {errors}"


def test_changelog_fragments() -> None:
    cases = [
        ("night-peek.md", "### Added\n- One.\n\n### Fixed\n- Two.\n", ""),
        ("README.md", "Anything.\n", ""),
        ("Night Peek.md", "### Added\n- One.\n", "name it after the branch"),
        ("night-peek.txt", "### Added\n- One.\n", "name it after the branch"),
        ("a.md", "", "is empty"),
        ("a.md", "- One.\n", "line 1"),
        ("a.md", "### New\n- One.\n", "line 1"),
        ("a.md", "### Added\n", "has no entry"),
        ("a.md", "### Added\n- One\n  second line.\n", "line 3"),
        ("a.md", "## [Unreleased]\n### Added\n- One.\n", "line 1"),
    ]
    for name, text, expected in cases:
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp) / "ios/changelog.d"
            folder.mkdir(parents=True)
            (folder / name).write_text(text, encoding="utf-8")
            errors = drift.changelog.fragment_errors(Path(tmp))
            assert any(expected in error for error in errors) if expected else not errors, f"{name} {text!r}: {errors}"


def test_changelog_only_changes_in_a_release_cut() -> None:
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}

    def git(repo: Path, *args: str) -> str:
        identity = ("-c", "user.name=T", "-c", "user.email=t@example.com")
        return subprocess.run(["git", *identity, *args], cwd=repo, env=env, check=True, capture_output=True, text=True).stdout.strip()

    def commit(repo: Path, path: str, text: str) -> str:
        (repo / path).parent.mkdir(parents=True, exist_ok=True)
        (repo / path).write_text(text, encoding="utf-8")
        git(repo, "add", "-A")
        git(repo, "commit", "-q", "-m", path)
        return git(repo, "rev-parse", "HEAD")

    log = "ios/CHANGELOG.md"
    plain, released = "## [Unreleased]\n", "## [Unreleased]\n\n## [1.0.0-beta.2] - 2026-12-30\n\n### Added\n\n- One.\n"
    with tempfile.TemporaryDirectory() as tmp:
        repo = Path(tmp)
        git(repo, "init", "-q", "-b", "main")
        start = commit(repo, log, plain)
        by_hand = lambda base: [e for e in drift.check_diff_invariants(repo, base) if "edited by hand" in e]  # noqa: E731
        commit(repo, log, plain + "\n### Added\n- One.\n")
        assert by_hand(start), "An entry typed into CHANGELOG.md must fail"
        git(repo, "reset", "-q", "--hard", start)
        commit(repo, "ios/changelog.d/one.md", "### Added\n- One.\n")
        assert not by_hand(start), "A fragment is the way to do it"
        cut = commit(repo, log, released)
        assert not by_hand(start), "A release cut may edit it"
        commit(repo, log, plain)
        assert not by_hand(cut), "Main watch must be able to revert a release cut"
        # A branch that is behind: main got the release cut, the branch did not touch the changelog.
        git(repo, "checkout", "-q", "-b", "behind", start)
        commit(repo, "docs/a.md", "x\n")
        assert not by_hand(cut), "What the base gained since is not this branch's edit"


def main() -> int:
    tests = [value for name, value in sorted(globals().items()) if name.startswith("test_")]
    for test in tests:
        test()
    print(f"PASS [test-lanes]: Lane overlap, claims, changelog fragments and the no-shared-status-doc rules ({len(tests)} tests) verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
