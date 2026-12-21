#!/usr/bin/env python3
"""UI proof: which UI tests prove a view change, the page of screenshots, and the PR comment that links it.

  ui_proof.py plan    [--base REF | --pr N | --all | PATH ...]   JSON: is proof needed, and which tests
  ui_proof.py collect --results DIR --out DIR --sha SHA       .xcresult bundles to ui-proof.html, PNGs, summary.json
  ui_proof.py retry   --results DIR --journey J               the failed tests that get one second try, one per line
  ui_proof.py comment --pr N --sha SHA --job-result R         CI: write the one comment, rerun 'Risk tier'

scripts/ci/ui_proof.sh drives the Simulator and calls `plan` and `collect`. Which files need proof is decided by
`ui_proof` in .github/risk-tiers.yml, which tests cover them by .agents/skills/verify-app/feature-map.json.
Standard library only.
"""

from __future__ import annotations

import argparse
import base64
import html
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import risk_tier  # noqa: E402

REPO_ROOT = risk_tier.REPO_ROOT
MAP_PATH = REPO_ROOT / ".agents/skills/verify-app/feature-map.json"
APP = "ios/LittleRhythmApp/"
UI_TESTS = REPO_ROOT / "ios/LittleRhythmUITests"
MAX_RETRIES = 5  # more failures than this are no accident
PROOF_PREFIX = "Proof "
COMMENT_AUTHOR = "github-actions[bot]"
JOURNEYS = {"standard": "Standard text, 375 pt", "ax5": "Largest text (AX5), 375 pt"}


# --- Plan ---------------------------------------------------------------------


def load_map(path: Path = MAP_PATH) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def surfaces_for(paths: list[str], feature_map: dict) -> tuple[list[str], bool]:
    """(the surfaces these files belong to, does any file belong to none and so to all of them)"""
    touched: set[str] = set()
    shared = False
    for path in paths:
        name = path.removeprefix(APP)
        hits = {
            surface
            for surface, entry in feature_map["surfaces"].items()
            if any(risk_tier.pattern_regex(pattern, ignore_case=False).fullmatch(name) for pattern in entry["files"])
        }
        shared = shared or not hits
        touched |= hits
    return [surface for surface in feature_map["surfaces"] if surface in touched], shared


def covers(wanted: str, test: str) -> bool:
    return test == wanted or test.startswith(f"{wanted}/")


def make_plan(paths: list[str], feature_map: dict, policy: dict, everything: bool = False) -> dict:
    """A touched surface runs all its tests. A shared file runs the short `smoke` set of every surface."""
    views = risk_tier.view_paths(paths, policy)
    surfaces = feature_map["surfaces"]
    touched, shared = (list(surfaces), False) if everything else surfaces_for(views, feature_map)
    standard, ax5 = list(feature_map["always"]), list(feature_map["always"])
    for surface, entry in surfaces.items():
        if shared or surface in touched:
            standard += entry["smoke"] + (entry["tests"] if surface in touched else [])
            ax5 += entry["ax5"]
    needed = everything or bool(views)
    return {
        "needed": needed,
        "views": views,
        "surfaces": touched + (["short check of every surface"] if shared else []),
        # A test inside a class that is already listed would only be named twice.
        "standard": [t for t in dict.fromkeys(standard) if not any(o != t and covers(o, t) for o in standard)] if needed else [],
        "ax5": list(dict.fromkeys(ax5)) if needed else [],
        # AX5 tests skip themselves at the standard size, after a slow launch.
        "skip": feature_map["skip"] + [test for entry in surfaces.values() for test in entry["ax5"]],
    }


def cmd_plan(args: argparse.Namespace) -> int:
    if args.pr:  # the same list the Risk tier check reads, so the two can never disagree about what changed
        paths = risk_tier.touched_paths(risk_tier.gh_pages(f"repos/{risk_tier.repo_slug()}/pulls/{args.pr}/files"))
    else:
        paths = args.paths or ([] if args.all else risk_tier.touched_paths(risk_tier.local_files(args.base)))
    print(json.dumps(make_plan(paths, load_map(), risk_tier.load_policy(), args.all)))
    return 0


# --- Collect ------------------------------------------------------------------


def test_cases(node: dict, suite: str = "") -> list[dict]:
    """Flatten `xcresulttool get test-results tests` into {name, result, seconds}."""
    kind = node.get("nodeType")
    if kind == "Test Case":
        name = f"{suite}/{node.get('name', '?').removesuffix('()')}"
        return [{"name": name, "result": node.get("result", "unknown"), "seconds": round(node.get("durationInSeconds") or 0, 1)}]
    suite = node.get("name", "") if kind == "Test Suite" else suite
    return [case for child in node.get("testNodes", []) + node.get("children", []) for case in test_cases(child, suite)]


def known_tests() -> set[str]:
    """Every `Class/testName` in the UI test sources."""
    found = set()
    for path in UI_TESTS.glob("*.swift"):
        text = path.read_text(encoding="utf-8")
        owner = re.search(r"^(?:@\w+ )*(?:(?:public|open|internal|final) )*(?:class|extension) (\w+Tests)\b", text, re.M)
        if owner:
            found.update(f"{owner.group(1)}/{name}" for name in re.findall(r"\bfunc (test\w+)\(", text))
    return found


def expected_tests(journey: str, plan: dict) -> set[str]:
    """What must have passed, by name. So a run that was cut off halfway cannot look complete."""
    skipped = set(plan["skip"]) if journey == "standard" else set()
    return {test for test in known_tests() if any(covers(wanted, test) for wanted in plan[journey])} - skipped


def judge(journey: str, expected: set[str], cases: list[dict], second: list[dict], stills: int, exit_code: str) -> tuple[list[str], list[str]]:
    """(why the journey is no proof, the tests that passed only on the second try)"""
    first: dict[str, str] = {}
    for case in cases:  # a test can be listed twice, for example after a crash; then anything but a pass wins
        if first.get(case["name"], "Passed") == "Passed":
            first[case["name"]] = case["result"]
    again = {case["name"] for case in second if case["result"] == "Passed"}
    retried = sorted(name for name, result in first.items() if result == "Failed" and name in again)
    problems = [f"{name} {result.lower()}" for name, result in first.items() if result != "Passed" and name not in retried]
    problems += [f"{test} never ran in the {journey} run" for test in sorted(expected - set(first))]
    if exit_code != "0" and "Failed" not in first.values():
        problems.append(f"the {journey} run ended with xcodebuild exit {exit_code}, but no test failed")
    if not expected:
        problems.append(f"the {journey} run had no tests")
    if not stills:
        problems.append(f"no proof screenshots in the {journey} run")
    return problems, retried


def xcresult(*args: str) -> str:
    return subprocess.run(["xcrun", "xcresulttool", *args], check=True, capture_output=True, text=True).stdout


def read_cases(bundle: Path) -> list[dict]:
    return test_cases(json.loads(xcresult("get", "test-results", "tests", "--path", str(bundle))))


def cmd_retry(args: argparse.Namespace) -> int:
    failed = [case["name"] for case in read_cases(Path(args.results) / f"{args.journey}.xcresult") if case["result"] == "Failed"]
    if len(failed) <= MAX_RETRIES:
        print("".join(f"{name}\n" for name in failed), end="")
    return 0


def export_stills(bundle: Path, folder: Path) -> list[Path]:
    """Copy the named PNG attachments of a bundle into `folder`, proof stills first."""
    raw = folder / "raw"
    raw.mkdir(parents=True)
    xcresult("export", "attachments", "--path", str(bundle), "--output-path", str(raw))
    stills = []
    for item in json.loads((raw / "manifest.json").read_text(encoding="utf-8")):
        for attachment in item.get("attachments", []):
            source = raw / attachment.get("exportedFileName", "")
            if source.suffix.lower() != ".png" or not source.is_file():
                continue
            human = re.sub(r"_\d+_[0-9A-Fa-f-]{36}\.png$", "", attachment.get("suggestedHumanReadableName", source.name))
            name = re.sub(r"[^\w .+·-]+", " ", human.removesuffix(".png").replace(":", ".")).strip() or source.stem
            target, count = folder / f"{name}.png", 2
            while target.exists():
                target, count = folder / f"{name} {count}.png", count + 1
            shutil.move(source, target)
            stills.append(target)
    shutil.rmtree(raw)
    return sorted(stills, key=lambda path: not path.name.startswith(PROOF_PREFIX))


def inline_jpeg(png: Path, work: Path) -> str:
    small = work / f"{png.stem}.jpg"
    subprocess.run(
        ["sips", "-s", "format", "jpeg", "-s", "formatOptions", "60", "--resampleWidth", "480", str(png), "--out", str(small)],
        check=True, capture_output=True,
    )
    data = base64.b64encode(small.read_bytes()).decode("ascii")
    small.unlink()
    return f"data:image/jpeg;base64,{data}"


PAGE = """<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>UI proof {short}</title>
<style>
body {{ font: 16px/1.5 -apple-system, system-ui, sans-serif; margin: 24px auto; max-width: 1200px; padding: 0 16px; background: #f6f3ee; color: #24211d; }}
.grid {{ display: grid; grid-template-columns: repeat(auto-fill, minmax(170px, 1fr)); gap: 20px 16px; }}
figure {{ margin: 0; }} img {{ width: 100%; border-radius: 12px; display: block; }} figcaption {{ font-size: 13px; margin-top: 6px; }}
summary {{ cursor: pointer; margin: 20px 0; }} .bad {{ color: #a3271b; }}
</style>
<h1>UI proof: {verdict}</h1>
<p>Commit <code>{sha}</code>. Synthetic data on a 375 pt Simulator.</p>
{body}
</html>
"""


def figures(stills: list[Path], work: Path) -> str:
    cells = "".join(
        f'<figure><img loading="lazy" alt="{html.escape(png.stem)}" src="{inline_jpeg(png, work)}">'
        f"<figcaption>{html.escape(png.stem.removeprefix(PROOF_PREFIX))}</figcaption></figure>"
        for png in stills
    )
    return f'<div class="grid">{cells}</div>'


def cmd_collect(args: argparse.Namespace) -> int:
    results, out = Path(args.results), Path(args.out)
    plan = json.loads((results / "plan.json").read_text(encoding="utf-8"))
    shots = out / "screenshots"
    summary: dict = {"sha": args.sha, "surfaces": plan["surfaces"], "problems": [], "retried": [], "stills": 0, "passed": 0}
    body = []
    for journey, title in JOURNEYS.items():
        bundle, retry = results / f"{journey}.xcresult", results / f"{journey}-retry.xcresult"
        stills: list[Path] = []
        cases: list[dict] = []
        second: list[dict] = []
        try:
            cases = read_cases(bundle)
            stills = export_stills(bundle, shots / journey)
            if retry.exists():
                second = read_cases(retry)
                stills += export_stills(retry, shots / f"{journey}-second-try")
        except (OSError, ValueError, subprocess.CalledProcessError) as error:
            summary["problems"].append(f"the {journey} run left no readable result ({type(error).__name__})")
        proof = [png for png in stills if png.name.startswith(PROOF_PREFIX)]
        exit_file = results / f"{journey}.exit"
        exit_code = exit_file.read_text(encoding="utf-8").strip() if exit_file.is_file() else "unknown"
        problems, retried = judge(journey, expected_tests(journey, plan), cases, second, len(proof), exit_code)
        summary["problems"] += problems
        summary["retried"] += retried
        summary["stills"] += len(stills)
        summary["passed"] += sum(case["result"] == "Passed" for case in cases) + len(retried)
        body.append(f"<h2>{title}</h2>" + figures(proof, out))
        body.append(f'<ul class="bad">{"".join(f"<li>{html.escape(line)}</li>" for line in problems)}</ul>' if problems else "")
        if retried:
            body.append(f"<p>Passed only on the second try: {html.escape(', '.join(retried))}</p>")
        rest = figures([png for png in stills if png not in proof], out)
        body.append(f"<details><summary>{len(stills) - len(proof)} more screenshots from {len(cases)} tests</summary>{rest}</details>")
    verdict = "FAIL" if summary["problems"] else "PASS"
    page = PAGE.format(short=args.sha[:8], sha=html.escape(args.sha), verdict=verdict, body="\n".join(body))
    (out / "ui-proof.html").write_text(page, encoding="utf-8")
    (out / "summary.json").write_text(json.dumps(summary), encoding="utf-8")
    for name in summary["retried"]:
        print(f"NOTE [ui-proof]: {name} passed only on the second try")
    for problem in summary["problems"]:
        print(f"FAIL [ui-proof]: {problem}", file=sys.stderr)
    print(f"{verdict} [ui-proof]: {summary['passed']} tests passed, {summary['stills']} screenshots: {out}/ui-proof.html")
    return 1 if summary["problems"] else 0


# --- Comment ------------------------------------------------------------------


def comment_body(sha: str, job_result: str, summary: dict, page_url: str, run_url: str) -> str:
    """The comment. `summary` comes from the job that ran the PR's code, so only plain words from it are used."""

    def plain(value: object) -> str:
        return re.sub(r"[^\w /().,-]", "", str(value))[:160]

    verdict = "PASS" if job_result == "success" and not summary.get("problems") and page_url else "FAIL"
    lines = [f"UI proof: {verdict} {sha}", ""]
    if page_url:
        lines += [f"**[Open the {int(summary.get('stills') or 0)} screenshots]({page_url})** (sign in to GitHub first)", ""]
    surfaces = ", ".join(plain(name) for name in summary.get("surfaces", [])) or "unknown"
    lines += [
        f"- Surfaces tested: {surfaces}. Tests passed: {int(summary.get('passed') or 0)}.",
        "- Day and Night, 375 pt, at the standard and the largest text size (AX5), on synthetic data.",
        "- Not covered: a real iPhone, haptics, VoiceOver speech, widgets and Live Activities.",
    ]
    lines += [f"- Passed only on the second try: {plain(name)}" for name in summary.get("retried", [])[:12]]
    lines += [f"- FAILED: {plain(problem)}" for problem in summary.get("problems", [])[:12]]
    if verdict == "FAIL" and not summary.get("problems"):
        lines.append("- FAILED: the job stopped before it had a result. Read its log.")
    return "\n".join(lines + ["", f"[Run and log]({run_url})", ""])


def cmd_comment(args: argparse.Namespace) -> int:
    repo = risk_tier.repo_slug()
    live = risk_tier.gh_json("api", f"repos/{repo}/pulls/{args.pr}")["head"]["sha"]
    if live != args.sha:
        print(f"This proof is for {args.sha}, but the PR head is now {live}. Nothing written: the newer run decides.")
        return 0
    try:
        summary = json.loads(os.environ.get("UI_PROOF_SUMMARY") or "{}")
    except ValueError:
        summary = {}
    body = comment_body(args.sha, args.job_result, summary, os.environ.get("UI_PROOF_PAGE_URL", ""), os.environ["UI_PROOF_RUN_URL"])
    path = f"repos/{repo}/issues/{args.pr}/comments"
    old = [
        comment["id"]
        for comment in risk_tier.gh_pages(path)
        if comment["user"]["login"] == COMMENT_AUTHOR and comment["body"].startswith("UI proof: ")
    ]
    target = ["PATCH", f"repos/{repo}/issues/comments/{old[-1]}"] if old else ["POST", path]
    comment = risk_tier.gh_json("api", "-X", *target, "-f", f"body={body}")
    print(f"{body}\n{comment['html_url']}")
    risk_tier.rerun_check(repo, args.sha, wait_seconds=120)
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    one = commands.add_parser("plan")
    one.add_argument("--base")
    one.add_argument("--pr", type=int)
    one.add_argument("--all", action="store_true")
    one.add_argument("paths", nargs="*")
    one.set_defaults(run=cmd_plan)
    two = commands.add_parser("collect")
    for name in ("--results", "--out", "--sha"):
        two.add_argument(name, required=True)
    two.set_defaults(run=cmd_collect)
    four = commands.add_parser("retry")
    four.add_argument("--results", required=True)
    four.add_argument("--journey", choices=JOURNEYS, required=True)
    four.set_defaults(run=cmd_retry)
    three = commands.add_parser("comment")
    three.add_argument("--pr", type=int, required=True)
    three.add_argument("--sha", required=True)
    three.add_argument("--job-result", required=True)
    three.set_defaults(run=cmd_comment)
    args = parser.parse_args(argv)
    return args.run(args)


if __name__ == "__main__":
    raise SystemExit(main())
