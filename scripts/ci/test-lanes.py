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

HEAD = "a" * 40
HOME, FEED = "ios/LittleRhythmApp/Views/HomeView.swift", "ios/LittleRhythmApp/Views/FeedSheet.swift"


def _pull(number: int, *swift: str, base: str = "main", title: str = "feat: x", sha: str = "", cut_off: bool = False, branch: str = "", fork: bool = False) -> dict:
    return {
        "number": number, "title": title, "branch": branch or f"b{number}", "fork": fork, "base": base, "sha": sha or f"{number:040x}",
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
        ("a revert of a broken main goes first", [_pull(1, HOME), _pull(2, HOME, title=revert, branch="revert/1234abcd")], {1: "failure", 2: "success"}),
        ("a borrowed revert title jumps no queue", [_pull(1, HOME), _pull(2, HOME, title=revert)], {1: "success", 2: "failure"}),
        ("nor does a fork's", [_pull(1, HOME), _pull(2, HOME, title=revert, branch="revert/x", fork=True)], {1: "success", 2: "failure"}),
        ("an older fork PR holds nothing against us", [_pull(1, HOME, fork=True), _pull(2, HOME)], {1: "failure", 2: "success"}),
        ("an unlisted file could overlap", [_pull(1, cut_off=True)], {1: "failure"}),
    ]
    for name, pulls, expected in cases:
        got = {pull["number"]: lane_overlap.judge(pull, pulls)[0] for pull in pulls}
        assert got == expected, f"{name}: expected {expected}, got {got}"
    text = lane_overlap.judge(_pull(9, HOME, FEED), [_pull(3, HOME, FEED), _pull(5, HOME), _pull(9, HOME, FEED)])[1]
    assert "#3 goes first" in text and "FeedSheet.swift and 1 more" in text and "#5" in text, text
    long = f"ios/{'x' * 200}.swift"
    assert len(lane_overlap.judge(_pull(2, long), [_pull(1, long)])[1]) <= lane_overlap.DESCRIPTION_LIMIT, "GitHub refuses a longer text"
    watch = (REPO_ROOT / "scripts/ci/main_watch.sh").read_text(encoding="utf-8")
    assert f'REVERT_TITLE="{lane_overlap.REVERT_TITLE}"' in watch and f'BRANCH="{lane_overlap.REVERT_BRANCH}$SHORT"' in watch
    assert "close this PR first" in watch, "A fix forward shares the revert's files, so the revert PR has to say this"


def test_load_pulls() -> None:
    def pull(number: int, repo: dict | None) -> dict:
        return {"number": number, "title": "t", "head": {"ref": "b", "sha": HEAD, "repo": repo}, "base": {"ref": "main"}, "labels": []}

    pulls = [pull(1, {"full_name": "owner/repo"}), pull(2, {"full_name": "stranger/repo"}), pull(3, None)]
    many = [{"filename": f"docs/{i}.md"} for i in range(lane_overlap.LIST_LIMIT)]
    saved = risk_tier.gh_pages
    risk_tier.gh_pages = lambda path: pulls if path.endswith("/pulls") else many if "/1/" in path else [{"filename": HOME}]
    try:
        got = {p["number"]: (p["fork"], p["cut_off"]) for p in lane_overlap.load_pulls("owner/repo")}
    finally:
        risk_tier.gh_pages = saved
    assert got == {1: (False, True), 2: (True, False), 3: (True, False)}, got


def test_swift_files() -> None:
    files = [
        {"filename": HOME},
        {"filename": "ios/New.swift", "previous_filename": "ios/Old.swift"},
        {"filename": "docs/swift.md"},
        {"filename": "ios/CHANGELOG.md"},
    ]
    assert lane_overlap.swift_files(files) == {HOME, "ios/New.swift", "ios/Old.swift"}, "A rename holds both names"


def _github(files: dict[int, list[str]], refuse: str = "", present: dict | None = None) -> tuple[dict, list[tuple]]:
    """Stubbed GitHub: open PRs by number with their files, and statuses already there. Returns (stubs, status writes)."""
    writes: list[tuple] = []

    def pages(path: str) -> list[dict]:
        found = re.fullmatch(r"repos/owner/repo/pulls(?:/(\d+)/files)?", path)
        assert found, f"unexpected GitHub path {path}"
        if found.group(1):
            return [{"filename": name} for name in files[int(found.group(1))]]
        return [
            {"number": n, "title": f"feat: {n}", "head": {"ref": f"b{n}", "sha": f"{n:040x}", "repo": {"full_name": "owner/repo"}}, "base": {"ref": "main"}, "labels": [{"name": "lane:ui"}, {"name": "tier:T1"}]}
            for n in files
        ]

    def write(*args: str) -> dict:
        read = re.fullmatch(r"repos/owner/repo/commits/(\w{40})/status\?per_page=100", args[1])
        if read:
            return {"statuses": [{"context": "Other", "state": "error", "description": "x"}] + (present or {}).get(int(read.group(1), 16), [])}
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
    good = {"context": "Lane overlap", "state": "success", "description": lane_overlap.judge(_pull(7), [])[1]}
    stubs, writes = _github({7: [HOME], 8: [HOME]}, present={7: [good], 8: [good]})
    assert _run(stubs, "scan")[0] == 0 and writes == [(8, "failure")], f"Only a changed answer is written: {writes}"
    behind_other = {**good, "state": "failure", "description": "#5 goes first: it also changes HomeView.swift."}
    stubs, writes = _github({7: [HOME], 8: [HOME]}, present={8: [behind_other]})
    assert _run(stubs, "scan")[0] == 0 and (8, "failure") in writes, f"A red PR must name the PR that blocks it now: {writes}"

    same = "f" * 40
    for name, pulls, expected in [
        ("two of our PRs: the red result wins", [_pull(1, HOME), _pull(2, HOME, sha=same), _pull(3, sha=same)], "failure"),
        ("a fork PR on our commit changes nothing", [_pull(5, HOME, sha=same), _pull(4, HOME, sha=same, fork=True)], "success"),
        ("a fork PR on its own commit gets a result too", [_pull(5, HOME), _pull(4, HOME, sha=same, fork=True)], "failure"),
    ]:
        saved, lane_overlap.load_pulls = lane_overlap.load_pulls, lambda repo, pulls=pulls: pulls
        try:
            stubs, writes = _github({})
            _run(stubs, "scan")
        finally:
            lane_overlap.load_pulls = saved
        assert [state for number, state in writes if number == int(same, 16)] == [expected], f"{name}: {writes}"


def test_claims_command() -> None:
    stubs, _ = _github({7: [HOME], 8: [FEED]})
    stubs["git"] = lambda *args: "b8\n"
    code, out = _run(stubs, "claims", HOME, FEED, "docs/a.md")
    assert code == 1 and "#7" in out and "#8" not in out, f"Another PR's file is a claim, this branch's own is not: {out}"
    code, out = _run(stubs, "claims", FEED)
    assert code == 0, out
    saved, lane_overlap.load_pulls = lane_overlap.load_pulls, lambda repo: [_pull(7, HOME, fork=True)]
    try:
        assert _run(stubs, "claims", HOME)[0] == 0, "A fork PR claims nothing"
    finally:
        lane_overlap.load_pulls = saved


def test_workflow_contract() -> None:
    text = "\n".join(line for line in LANE_YML.read_text(encoding="utf-8").splitlines() if not line.lstrip().startswith("#")) + "\n"
    assert "    name: Lane overlap" not in text and 'name: "Lane overlap"' not in text, "The job must not share the status's name"
    assert lane_overlap.CONTEXT == "Lane overlap", "The required check context must stay exactly 'Lane overlap'"
    for event in ("opened", "synchronize", "reopened", "edited", "closed"):
        assert event in text, f"The scan must run on '{event}'"
    assert '\n  push:\n    branches: ["**", "!dependabot/**"]\n' in text, (
        "A push to a conflicted PR starts no pull_request run, and Dependabot's push cannot write"
    )
    assert '\n  schedule:\n    - cron: "7,37 * * * *"\n' in text and "\n  workflow_dispatch:\n" in text, "Closing a conflicted PR starts no run at all"
    read_only = "github.event.pull_request.head.repo.full_name != github.repository || github.actor == 'dependabot[bot]'"
    group = re.search(r"^  group: (.+)$", text, re.M).group(1)
    assert "cancel-in-progress: false" in text and group.endswith("|| 'lane-overlap' }}"), "One scan at a time, across all PRs"
    assert f"({read_only}) && format('lane-overlap-read-only-{{0}}', github.run_id)" in group, "A read-only run must not replace a scan"
    assert re.findall(r"^    if: (.+)$", text, re.M) == [
        "github.event_name != 'pull_request' || "
        "(github.event.pull_request.head.repo.full_name == github.repository && github.actor != 'dependabot[bot]')"
    ], "Every run that can write must scan"
    assert "pull_request_target" not in text, "GitHub blocks it on public repositories: every run ends in startup_failure"
    assert len(re.findall(r"^\s+(?:- )?uses:", text, re.M)) == 1 and "\n          ref: ${{ github.event.repository.default_branch }}\n" in text, (
        "The run holds a write token: only the default branch may be checked out"
    )
    assert not re.search(r"pull_request\.(?!head\.repo\.full_name)|github\.head_ref", text), "No PR text may reach this workflow"
    assert re.findall(r"^\s+run: (.+)$", text, re.M) == ["python3 scripts/ci/lane_overlap.py scan"]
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


def test_lessons_name_their_check() -> None:
    cases = [
        ("a check that exists", "- 2026-12-22: a → b [check: `scripts/a.py::judge`]", ""),
        ("with a note", "- 2026-12-22: a → b [check: `scripts/a.py::judge`, it counts]", ""),
        ("none, with a reason", "- 2026-12-22: a → b [check: none, only eyes see it]", ""),
        ("a format example in a comment", "<!--\n- YYYY-MM-DD: a → b\n-->", ""),
        ("no check", "- 2026-12-22: a → b", "LESSONS.md:3 must read"),
        ("none without a reason", "- 2026-12-22: a → b [check: none]", "LESSONS.md:3 must read"),
        ("another bullet", "* 2026-12-22: a → b [check: none, x]", "LESSONS.md:3 must read"),
        ("plain text below a lesson", "- 2026-12-22: a → b [check: none, x]\nand more", "LESSONS.md:4 must read"),
        ("no date", "- a → b [check: none, x]", "LESSONS.md:3 must read"),
        ("the file is gone", "- 2026-12-22: a → b [check: `scripts/b.py::judge`]", "check that is gone: scripts/b.py"),
        ("the name is gone", "- 2026-12-22: a → b [check: `scripts/a.py::judg`]", "check that is gone: scripts/a.py::judg"),
    ]
    for name, line, expected in cases:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for path, text in {"scripts/a.py": "def judge(): pass\n", "docs/LESSONS.md": f"# Lessons\n\n{line}\n"}.items():
                (root / path).parent.mkdir(exist_ok=True)
                (root / path).write_text(text, encoding="utf-8")
            errors = drift.validate_lessons(root)
            assert (expected in errors[0] if errors else not expected), f"{name}: {errors}"


def test_changelog_fragments() -> None:
    cases = [
        ("night-peek.md", "### Added\n- One.\n\n### Fixed\n- Two.\n", ""),
        ("README.md", "Anything.\n", ""),
        ("Night Peek.md", "### Added\n- One.\n", "name it after the branch"),
        (".night-peek.md", "### Added\n- One.\n", "name it after the branch"),
        (".DS_Store", "x", ""),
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
        start = commit(repo, log, plain + "\n### Added\n- Old.\n\n## [0.9.0] - 2026-11-22\n- Frist.\n")
        by_hand = lambda base: [e for e in drift.check_diff_invariants(repo, base) if "edited by hand" in e]  # noqa: E731
        commit(repo, log, plain + "\n### Added\n- Old.\n- One.\n\n## [0.9.0] - 2026-11-22\n- Frist.\n")
        assert by_hand(start), "An entry typed into [Unreleased] must fail"
        commit(repo, log, plain + "\n### Added\n- Old.\n- One.\n\n## [0.9.1] - 2026-11-23\n- First.\n")
        assert by_hand(start), "A new version heading does not excuse it"
        git(repo, "reset", "-q", "--hard", start)
        commit(repo, log, plain + "\n### Added\n- Old.\n\n## [0.9.0] - 2026-11-22\n- First.\n")
        assert not by_hand(start), "A released section may be corrected"
        git(repo, "reset", "-q", "--hard", start)
        commit(repo, "ios/changelog.d/one.md", "### Added\n- One.\n")
        assert not by_hand(start), "A fragment is the way to do it"
        cut = commit(repo, log, released)
        assert not by_hand(start), "A release cut may edit it"
        commit(repo, log, plain + "\n### Added\n- One.\n")
        assert not by_hand(cut), "Main watch must be able to revert a release cut"
        # A branch that is behind: main got more entries, the branch did not touch the changelog.
        git(repo, "checkout", "-q", "-b", "behind", start)
        commit(repo, "docs/a.md", "x\n")
        assert not by_hand(cut), "What the base gained since is not this branch's edit"


def test_drift_script_end_to_end() -> None:
    """The rules above only count when the script calls them: run it on a copy of this repo with each rule broken."""
    listed = subprocess.run(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=REPO_ROOT, check=True, capture_output=True, text=True).stdout
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        for name in listed.split("\0"):
            # The script reads text only; links to anything else just have to resolve.
            if name and not name.startswith("legacy-web/") and (REPO_ROOT / name).is_file():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                if name.endswith((".md", ".py", ".json", ".swift")):
                    (root / name).write_bytes((REPO_ROOT / name).read_bytes())
                else:
                    (root / name).touch()
        run = lambda: subprocess.run(  # noqa: E731
            [sys.executable, "-B", "scripts/check-docs-drift.py"], cwd=root, capture_output=True, text=True
        )
        clean = run()
        assert clean.returncode == 0, f"The copy must pass: {clean.stderr}"
        for path, text, expected in [
            ("docs/TASK_BOARD.md", "# Board\n", "TASK_BOARD.md is back"),
            ("ios/changelog.d/bad.md", "no section\n", "bad.md line 1"),
            (".agents/rules/bad.md", "---\ntrigger: sometimes\n---\n", "invalid trigger"),
            (".agents/rules/old.md", "---\ntrigger: manual\ndescription: x\n---\nNega i terapija\n", "still says 'Nega i terapija'"),
        ]:
            (root / path).write_text(text, encoding="utf-8")
            broken = run()
            assert broken.returncode == 1 and expected in broken.stderr, f"{path} must turn the script red: {broken}"
            (root / path).unlink()
        (root / "docs/LESSONS.md").write_text("- 2026-12-22: a → b\n", encoding="utf-8")
        assert "LESSONS.md:1 must read" in run().stderr, "A lesson without its check must turn the script red"


def main() -> int:
    tests = [value for name, value in sorted(globals().items()) if name.startswith("test_")]
    for test in tests:
        test()
    print(f"PASS [test-lanes]: Lane overlap, claims, changelog fragments and the no-shared-status-doc rules ({len(tests)} tests) verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
