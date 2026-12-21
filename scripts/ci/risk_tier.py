#!/usr/bin/env python3
"""Risk tier: decides in code which merge permit a PR needs (Fast lane plan section 3).

  risk_tier.py classify [--base REF] [PATH ...]    tier of the local diff (or of the given paths)
  risk_tier.py budget   [--base REF]               net Swift lines of the local diff; exit 1 above the budget
  risk_tier.py check    --pr N [--head-sha SHA]    CI: set the tier label, exit 1 when the permit is missing
  risk_tier.py verdict  --pr N --verdict V --body-file F   post a reviewer verdict for the current head

A PR that changes a file listed under `ui_proof` in the policy also needs a green "UI proof" job for its head
(.github/workflows/ui-proof.yml), whatever its tier.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
POLICY_PATH = REPO_ROOT / ".github/risk-tiers.yml"
TIERS = ("T0", "T1", "T2", "T3")
SWIFT_BUDGET = 450
APPROVED_LABEL = "po-approved"
SIZE_LABEL = "size-exception"
CHECK_NAME = "Risk tier"
WORKFLOW_FILE = "risk-tier.yml"
VERDICTS = ("APPROVE", "APPROVE WITH MINOR NOTES", "REQUEST CHANGES")
# Matched against the first line of a comment only: a verdict line quoted further down is an example, not a verdict.
VERDICT_RE = re.compile(r"Reviewer verdict: (APPROVE WITH MINOR NOTES|APPROVE|REQUEST CHANGES) ([0-9a-f]{40})\s*")
TRUSTED_AUTHORS = {"OWNER", "MEMBER", "COLLABORATOR"}
# The job whose result is the proof. The comment that links its screenshots is for people: anyone who can write to the
# repository can edit a comment, but nobody can edit the result of a job.
UI_PROOF_WORKFLOW = "ui-proof.yml"
UI_PROOF_JOB = "UI proof"


class PolicyError(Exception):
    pass


# --- Policy -----------------------------------------------------------------


def parse_policy(text: str) -> dict:
    """Parse the small YAML subset the policy uses. Anything else is an error, never a guess."""
    policy: dict = {"t3_needs_po_approval": None, "ui_proof": [], "tiers": {}}
    current: list[str] | None = None
    for number, raw in enumerate(text.splitlines(), 1):
        line = raw.rstrip()
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        switch = re.fullmatch(r"t3_needs_po_approval: (true|false)", line)
        header = re.fullmatch(r"(T[0-3]):", line)
        item = re.fullmatch(r'  - "([^"]+)"', line)
        if switch and policy["t3_needs_po_approval"] is None:
            policy["t3_needs_po_approval"] = switch.group(1) == "true"
            current = None
        elif header and header.group(1) not in policy["tiers"]:
            current = policy["tiers"][header.group(1)] = []
        elif line == "ui_proof:" and not policy["ui_proof"]:
            current = policy["ui_proof"]
        elif item and current is not None:
            current.append(item.group(1))
        else:
            raise PolicyError(f"risk-tiers.yml line {number} is not understood: {raw!r}")
    if policy["t3_needs_po_approval"] is None:
        raise PolicyError("risk-tiers.yml has no 't3_needs_po_approval: true|false' line")
    missing = [tier for tier in TIERS if not policy["tiers"].get(tier)]
    if missing:
        raise PolicyError(f"risk-tiers.yml has no patterns for {', '.join(missing)}")
    if not policy["ui_proof"]:
        raise PolicyError("risk-tiers.yml has no patterns for ui_proof")
    return policy


def load_policy(path: Path = POLICY_PATH) -> dict:
    try:
        return parse_policy(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError) as error:
        raise PolicyError(f"cannot read {path}: {error}") from error


def pattern_regex(pattern: str, ignore_case: bool) -> re.Pattern:
    out = ""
    rest = pattern
    while rest:
        if rest == "**":
            out, rest = out + ".+", ""
        elif rest.startswith("**/"):
            out, rest = out + "(?:[^/]+/)*", rest[3:]
        elif rest.startswith("*"):
            out, rest = out + "[^/]*", rest[1:]
        else:
            out, rest = out + re.escape(rest[0]), rest[1:]
    return re.compile(out, re.I if ignore_case else 0)


def classify_path(path: str, policy: dict) -> tuple[str, str]:
    """(tier, reason): the highest tier with a matching pattern, or T3 when nothing matches."""
    for tier in reversed(TIERS):
        for pattern in policy["tiers"][tier]:
            if pattern_regex(pattern, ignore_case=tier == "T3").fullmatch(path):
                return tier, pattern
    return "T3", "no pattern matches (unknown path)"


def classify(paths: list[str], policy: dict) -> tuple[str, list[tuple[str, str, str]]]:
    rows = [(path, *classify_path(path, policy)) for path in sorted(set(paths))]
    if not rows:
        return "T3", [("(no files)", "T3", "an empty file list cannot be judged")]
    return max(row[1] for row in rows), rows


def view_paths(paths: list[str], policy: dict) -> list[str]:
    """The changed files a caregiver can see, so the PR needs Simulator proof."""
    patterns = [pattern_regex(pattern, ignore_case=False) for pattern in policy["ui_proof"]]
    return sorted({path for path in paths if any(regex.fullmatch(path) for regex in patterns)})


# --- Swift size budget --------------------------------------------------------


def net_swift_lines(files: list[dict]) -> int:
    """Added minus deleted lines over the PR's Swift files. A deleted file does not buy room for new code."""
    net = 0
    for entry in files:
        path = entry["filename"]
        if path.startswith("ios/") and path.endswith(".swift") and entry["status"] != "removed":
            net += entry["additions"] - entry["deletions"]
    return max(0, net)


# --- Permits ------------------------------------------------------------------


def latest_verdict(comments: list[dict], head_sha: str) -> tuple[str | None, str | None]:
    """(verdict for this head, newest other SHA that has a verdict)."""
    current = stale = None
    for comment in sorted(comments, key=lambda c: (c["created_at"], c["id"])):
        if comment.get("author_association") not in TRUSTED_AUTHORS:
            continue
        match = VERDICT_RE.fullmatch((comment.get("body") or "").split("\n", 1)[0])
        if match and match.group(2) == head_sha:
            current = match.group(1)
        elif match:
            stale = match.group(2)
    return current, stale


def ui_proof_problem(repo: str, head_sha: str) -> str | None:
    """Why GitHub has no green 'UI proof' job for this head, or None when it has one. The newest result decides."""
    path = f"repos/{repo}/actions/workflows/{UI_PROOF_WORKFLOW}/runs?head_sha={head_sha}&event=pull_request&per_page=50"
    for run in sorted(gh_json("api", path)["workflow_runs"], key=lambda run: run["run_number"], reverse=True):
        # A fork's run uses the fork's own copy of the workflow, so it proves nothing.
        if run["head_sha"] != head_sha or (run.get("head_repository") or {}).get("full_name") != repo:
            continue
        jobs = gh_json("api", f"repos/{repo}/actions/runs/{run['id']}/jobs?per_page=100")["jobs"]
        result = next((job["conclusion"] for job in jobs if job["name"] == UI_PROOF_JOB), None)
        if result == "success":
            return None
        if result in ("failure", "timed_out"):
            return f"The UI proof failed on this head ({head_sha}): {run['html_url']}. Fix the cause and push."
        # Skipped, cancelled or still running: an older run of the same head may hold the answer.
    return (
        f"This PR changes views, so it needs a green '{UI_PROOF_JOB}' job for head {head_sha}. That workflow starts this "
        "check again when it is done. If none is running, close and reopen the PR (see .agents/skills/verify-app/SKILL.md)."
    )


def missing_permits(tier: str, labels: set[str], comments: list[dict], head_sha: str, policy: dict, net: int) -> list[str]:
    problems = []
    if tier in ("T2", "T3"):
        verdict, stale = latest_verdict(comments, head_sha)
        if verdict is None:
            seen = f" The last verdict is for {stale}, which is not this head." if stale else ""
            problems.append(
                f"{tier} needs a fresh reviewer verdict for head {head_sha}.{seen} The reviewer posts it with "
                "`scripts/ci/risk_tier.py verdict` (see .agents/skills/independent-review/SKILL.md)."
            )
        elif verdict == "REQUEST CHANGES":
            problems.append(f"The reviewer asked for changes on this head ({head_sha}).")
    if tier == "T3" and policy["t3_needs_po_approval"] and APPROVED_LABEL not in labels:
        problems.append(f"T3 needs the Product Owner's yes: the label `{APPROVED_LABEL}`, set only after a yes in chat.")
    if net > SWIFT_BUDGET and SIZE_LABEL not in labels:
        problems.append(
            f"Net Swift lines are {net}, above the {SWIFT_BUDGET} budget. Split the PR, or add the label "
            f"`{SIZE_LABEL}` and say why in the PR body."
        )
    return problems


# --- Git and GitHub -------------------------------------------------------------


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=REPO_ROOT, check=True, capture_output=True, text=True).stdout


def fork_point(base: str | None) -> str:
    """Where this branch left `base` (default origin/main), so new commits on main never count as this diff."""
    for ref in [base] if base else ["origin/main", "HEAD"]:
        try:
            return git("merge-base", ref, "HEAD").strip()
        except subprocess.CalledProcessError:
            continue
    raise SystemExit(f"ERROR: cannot find a merge base with {base}")


def local_files(base: str | None) -> list[dict]:
    """The local diff (commits, working tree and untracked files) in the shape GitHub's PR files API uses."""
    start = fork_point(base)
    files = []
    removed = set(git("diff", "--name-only", "--diff-filter=D", "-M", "-z", start).split("\0"))
    fields = iter(git("diff", "--numstat", "-M", "-z", start).split("\0"))
    for row in fields:
        if not row:
            continue
        added, deleted, path = row.split("\t", 2)
        entry = {
            "status": "modified",
            "additions": int(added) if added.isdigit() else 0,
            "deletions": int(deleted) if deleted.isdigit() else 0,
        }
        if not path:  # a rename: git gives the old and the new path as the next two fields
            entry.update(status="renamed", previous_filename=next(fields))
            path = next(fields)
        elif path in removed:
            entry["status"] = "removed"
        files.append({"filename": path, **entry})
    for path in git("ls-files", "--others", "--exclude-standard", "-z").split("\0"):
        if path and (REPO_ROOT / path).is_file():
            lines = len((REPO_ROOT / path).read_bytes().splitlines())
            files.append({"filename": path, "status": "added", "additions": lines, "deletions": 0})
    return files


def touched_paths(files: list[dict]) -> list[str]:
    """Every path a diff touches. A rename touches two, so moving a file out of a T3 folder is still T3."""
    return [name for entry in files for name in (entry["filename"], entry.get("previous_filename")) if name]


def gh_json(*args: str):
    return json.loads(subprocess.run(["gh", *args], check=True, capture_output=True, text=True, cwd=REPO_ROOT).stdout)


def gh_pages(path: str) -> list[dict]:
    return [item for page in gh_json("api", "--paginate", "--slurp", f"{path}?per_page=100") for item in page]


def repo_slug() -> str:
    return os.environ.get("GITHUB_REPOSITORY") or gh_json("repo", "view", "--json", "nameWithOwner")["nameWithOwner"]


def set_tier_label(repo: str, number: int, labels: set[str], tier: str) -> None:
    wanted = f"tier:{tier}"
    try:
        for old in sorted(name for name in labels if name.startswith("tier:") and name != wanted):
            subprocess.run(["gh", "api", "-X", "DELETE", f"repos/{repo}/issues/{number}/labels/{old}"], check=True, capture_output=True)
        if wanted not in labels:
            gh_json("api", "-X", "POST", f"repos/{repo}/issues/{number}/labels", "-f", f"labels[]={wanted}")
    except subprocess.CalledProcessError as error:
        # Dependabot and fork PRs get a read-only token. The label is a hint; this check's result is the gate.
        print(f"WARN: could not set the label {wanted}: {(error.stderr or b'')!r}", file=sys.stderr)


# --- Commands -------------------------------------------------------------------


def report(lines: list[str]) -> None:
    text = "\n".join(lines)
    print(text)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as handle:
            handle.write(text + "\n")


def cmd_classify(args: argparse.Namespace) -> int:
    paths = args.paths or touched_paths(local_files(args.base))
    tier, rows = classify(paths, load_policy())
    for path, file_tier, reason in rows:
        print(f"{file_tier}  {path}  [{reason}]", file=sys.stderr)
    print(tier)
    return 0


def cmd_budget(args: argparse.Namespace) -> int:
    net = net_swift_lines(local_files(args.base))
    if net <= SWIFT_BUDGET:
        print(f"PASS [loc-budget]: net changed Swift lines {net} (budget {SWIFT_BUDGET}).")
        return 0
    excused = os.environ.get("SIZE_EXCEPTION") == "1"
    if not excused:
        try:
            excused = SIZE_LABEL in {label["name"] for label in gh_json("pr", "view", "--json", "labels")["labels"]}
        except (OSError, subprocess.CalledProcessError, ValueError):
            pass  # no gh, no network or no PR yet: no label, so no exception
    if excused:
        print(f"PASS [loc-budget]: net changed Swift lines {net} (> {SWIFT_BUDGET}), excused by `{SIZE_LABEL}`.")
        return 0
    print(
        f"FAIL [loc-budget]: net changed Swift lines {net} (> {SWIFT_BUDGET}). Split the PR, or add the PR label "
        f"`{SIZE_LABEL}` and say why in the PR body. Before the PR exists, run with SIZE_EXCEPTION=1; the "
        f"'{CHECK_NAME}' check on the PR still asks for the label.",
        file=sys.stderr,
    )
    return 1


def cmd_check(args: argparse.Namespace) -> int:
    repo = repo_slug()
    pull = gh_json("api", f"repos/{repo}/pulls/{args.pr}")
    head_sha = pull["head"]["sha"]
    if args.head_sha and args.head_sha != head_sha:
        print(f"::error::This run is for {args.head_sha}, but the PR head is now {head_sha}. The newer run decides.")
        return 1
    files = gh_pages(f"repos/{repo}/pulls/{args.pr}/files")
    labels = {label["name"] for label in pull["labels"]}
    problems = []
    try:
        policy = load_policy()
        tier, rows = classify(touched_paths(files), policy)
    except PolicyError as error:
        policy = {"t3_needs_po_approval": True, "ui_proof": []}
        tier, rows = "T3", [("(policy)", "T3", str(error))]
        problems.append(str(error))
    # GitHub lists at most 3,000 files per PR. A longer PR cannot be judged, so it is T3.
    if len(files) != pull["changed_files"]:
        tier = "T3"
        rows.append(("(file list)", "T3", f"GitHub listed {len(files)} of {pull['changed_files']} files"))
    net = net_swift_lines(files)
    set_tier_label(repo, args.pr, labels, tier)
    views = view_paths(touched_paths(files), policy)
    comments = gh_pages(f"repos/{repo}/issues/{args.pr}/comments") if tier in ("T2", "T3") else []
    problems += missing_permits(tier, labels, comments, head_sha, policy, net)
    if views:
        proof = ui_proof_problem(repo, head_sha)
        problems += [proof] if proof else []

    top = [row for row in rows if row[1] == tier]
    lines = [f"### {CHECK_NAME}: {tier}, {'permit missing' if problems else 'permit complete'}", ""]
    lines += [f"- Head: `{head_sha}`", f"- Net Swift lines: {net} (budget {SWIFT_BUDGET})"]
    lines += [f"- `{path}` is {tier}: `{reason}`" for path, _, reason in top[:15]]
    if len(top) > 15:
        lines.append(f"- and {len(top) - 15} more {tier} files")
    if views:
        lines.append(f"- UI proof needed: {len(views)} view or design file(s), such as `{views[0]}`")
    lines += [f"- MISSING: {problem}" for problem in problems]
    report(lines)
    for problem in problems:
        print(f"::error::{problem}")
    return 1 if problems else 0


def rerun_check(repo: str, head_sha: str, wait_seconds: int = 0) -> None:
    """Start the newest 'Risk tier' run for this head again, because a comment does not start it by itself."""
    deadline = time.monotonic() + wait_seconds
    while True:
        runs = gh_json("api", f"repos/{repo}/actions/workflows/{WORKFLOW_FILE}/runs?head_sha={head_sha}&per_page=20")["workflow_runs"]
        newest = max(runs, key=lambda run: run["run_number"], default=None)
        if newest and newest["status"] == "completed":
            subprocess.run(["gh", "run", "rerun", str(newest["id"]), "--repo", repo], check=True)
            print(f"'{CHECK_NAME}' is running again for {head_sha}.")
            return
        if time.monotonic() >= deadline:
            break
        time.sleep(5)
    if newest:
        print(f"'{CHECK_NAME}' is still running. If it finishes red, run: gh run rerun {newest['id']} --repo {repo}")
    else:
        print(f"WARN: no '{CHECK_NAME}' run exists for this head yet; it reads the comments when it starts.")


def cmd_verdict(args: argparse.Namespace) -> int:
    repo = repo_slug()
    head_sha = gh_json("api", f"repos/{repo}/pulls/{args.pr}")["head"]["sha"]
    if args.sha != head_sha:
        print(f"ERROR: you reviewed {args.sha}, but the PR head is {head_sha}. Review the new head first.", file=sys.stderr)
        return 1
    review = Path(args.body_file).read_text(encoding="utf-8").strip()
    if not review:
        print("ERROR: the review body is empty; a verdict needs its evidence.", file=sys.stderr)
        return 1
    body = f"Reviewer verdict: {args.verdict} {head_sha}\n\n{review}\n"
    comment = gh_json("api", "-X", "POST", f"repos/{repo}/issues/{args.pr}/comments", "-f", f"body={body}")
    print(f"Posted {comment['html_url']}")
    rerun_check(repo, head_sha)
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    one = commands.add_parser("classify")
    one.add_argument("--base")
    one.add_argument("paths", nargs="*")
    one.set_defaults(run=cmd_classify)
    two = commands.add_parser("budget")
    two.add_argument("--base")
    two.set_defaults(run=cmd_budget)
    three = commands.add_parser("check")
    three.add_argument("--pr", type=int, required=True)
    three.add_argument("--head-sha")
    three.set_defaults(run=cmd_check)
    four = commands.add_parser("verdict")
    four.add_argument("--pr", type=int, required=True)
    four.add_argument("--sha", required=True, help="full SHA the reviewer checked out and read")
    four.add_argument("--verdict", choices=VERDICTS, required=True)
    four.add_argument("--body-file", required=True)
    four.set_defaults(run=cmd_verdict)
    args = parser.parse_args(argv)
    return args.run(args)


if __name__ == "__main__":
    raise SystemExit(main())
