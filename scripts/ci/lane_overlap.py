#!/usr/bin/env python3
"""Lane overlap: two open PRs never change the same Swift file (Fast lane plan session 03).

  lane_overlap.py scan                 CI: judge every open PR and set the commit status "Lane overlap" on its head
  lane_overlap.py claims [PATH ...]    before editing: which open PR already holds these files (default: the local diff)

The older PR keeps the file and the newer one is red until the older one is merged or closed. If both were red,
neither could ever merge. A revert of a broken `main` always goes first. It needs the title and the `revert/` branch
Main watch uses, in this repository. The repository is public, so a fork PR never holds a file against a branch of ours.
Only PRs with the same base branch are compared, so a PR stacked on another one is not an overlap.

One scan judges all open PRs, because a push, a merge or a close in one PR changes the answer for the others. That is
why the result is a commit status and not the job itself. A head that no scan has seen has no status, so it cannot
merge. Standard library only; GitHub is reached through `gh`.
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import risk_tier  # noqa: E402

CONTEXT = "Lane overlap"
REVERT_TITLE = "revert: main is red after"  # the title and the branch scripts/ci/main_watch.sh gives its PRs
REVERT_BRANCH = "revert/"
LIST_LIMIT = 3000  # GitHub lists at most this many files per PR
DESCRIPTION_LIMIT = 140


def swift_files(files: list[dict]) -> set[str]:
    """Every Swift path a PR touches, the old name of a renamed file included."""
    return {path for path in risk_tier.touched_paths(files) if path.lower().endswith(".swift")}


def load_pulls(repo: str) -> list[dict]:
    pulls = []
    for pull in risk_tier.gh_pages(f"repos/{repo}/pulls"):
        files = risk_tier.gh_pages(f"repos/{repo}/pulls/{pull['number']}/files")
        pulls.append(
            {
                "number": pull["number"],
                "title": pull["title"],
                "branch": pull["head"]["ref"],
                # A deleted fork has no head repository.
                "fork": (pull["head"]["repo"] or {}).get("full_name") != repo,
                "base": pull["base"]["ref"],
                "sha": pull["head"]["sha"],
                "lanes": sorted(label["name"] for label in pull["labels"] if label["name"].startswith("lane:")),
                "swift": swift_files(files),
                "cut_off": len(files) >= LIST_LIMIT,
            }
        )
    return pulls


def order(pull: dict) -> tuple[bool, bool, int]:
    """Who goes first: a revert of a broken main, then our own branches before forks, then the older PR."""
    revert = pull["title"].startswith(REVERT_TITLE) and pull["branch"].startswith(REVERT_BRANCH) and not pull["fork"]
    return not revert, pull["fork"], pull["number"]


def blockers(pull: dict, pulls: list[dict]) -> list[tuple[int, list[str]]]:
    """[(PR that goes first, shared Swift files)] for one PR."""
    ahead = [other for other in pulls if other["base"] == pull["base"] and order(other) < order(pull)]
    shared = [(other["number"], sorted(other["swift"] & pull["swift"])) for other in sorted(ahead, key=order)]
    return [(number, files) for number, files in shared if files]


def judge(pull: dict, pulls: list[dict]) -> tuple[str, str]:
    """(commit status state, one line that says why)."""
    if pull["cut_off"]:
        return "failure", f"GitHub cannot list all files of this PR ({LIST_LIMIT} or more). Split it."
    found = blockers(pull, pulls)
    if not found:
        return "success", "No other open PR ahead of this one changes the same Swift files."
    number, files = found[0]
    more = f" and {len(files) - 1} more" if len(files) > 1 else ""
    others = f" Also behind {', '.join(f'#{n}' for n, _ in found[1:])}." if found[1:] else ""
    text = f"#{number} goes first: it also changes {Path(files[0]).name}{more}.{others}"
    return "failure", text if len(text) <= DESCRIPTION_LIMIT else text[: DESCRIPTION_LIMIT - 3] + "..."


def current_result(repo: str, sha: str) -> tuple[str, str] | None:
    """The newest "Lane overlap" status on a commit."""
    for status in risk_tier.gh_json("api", f"repos/{repo}/commits/{sha}/status?per_page=100")["statuses"]:
        if status["context"] == CONTEXT:
            return status["state"], status["description"]
    return None


def cmd_scan(_: argparse.Namespace) -> int:
    repo = risk_tier.repo_slug()
    pulls = load_pulls(repo)
    lines = ["### Lane overlap", "", "| PR | Lane | Branch | Result |", "|---|---|---|---|"]
    results: dict[str, tuple[str, str]] = {}  # per head SHA: a status belongs to the commit, not to the PR
    for pull in sorted(pulls, key=order):
        state, reason = judge(pull, pulls)
        lines.append(f"| #{pull['number']} | {', '.join(pull['lanes']) or 'no lane label'} | `{pull['branch']}` | {state}: {reason} |")
        for number, files in blockers(pull, pulls):
            lines += [f"| | | | shared with #{number}: `{path}` |" for path in files[:20]]
        if pull["fork"] and pull["sha"] in results:
            continue  # forks sort last, so this is our own commit: a stranger's PR on it must not change its result
        if results.get(pull["sha"], ("success", ""))[0] == "success":
            results[pull["sha"]] = (state, reason)
    failed = False
    for sha, (state, reason) in results.items():
        fields = {"state": state, "context": CONTEXT, "description": reason, "target_url": os.environ.get("SCAN_RUN_URL", "")}
        args = [part for key, value in fields.items() if value for part in ("-f", f"{key}={value}")]
        try:
            if current_result(repo, sha) == (state, reason):
                continue  # GitHub takes at most 1,000 statuses per commit, and anyone can start a scan
            risk_tier.gh_json("api", "-X", "POST", f"repos/{repo}/statuses/{sha}", *args)
        except subprocess.CalledProcessError as error:
            failed = True
            print(f"::error::Could not set the status on {sha}: {error.stderr}")
    risk_tier.report(lines if pulls else ["Lane overlap: no open PR."])
    return 1 if failed else 0


def cmd_claims(args: argparse.Namespace) -> int:
    paths = args.paths or risk_tier.touched_paths(risk_tier.local_files(None))
    wanted = {path for path in paths if path.lower().endswith(".swift")}
    branch = risk_tier.git("branch", "--show-current").strip()
    held = [
        (pull, path)
        for pull in sorted(load_pulls(risk_tier.repo_slug()), key=order)
        if not pull["fork"] and pull["branch"] != branch
        for path in sorted(pull["swift"] & wanted)
    ]
    for pull, path in held:
        print(f"#{pull['number']} {pull['title']} (into {pull['base']}) changes {path}")
    print(f"{len(held)} claim(s) on {len(wanted)} Swift file(s)." if wanted else "No Swift files to look up.")
    return 1 if held else 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("scan").set_defaults(run=cmd_scan)
    claims = commands.add_parser("claims")
    claims.add_argument("paths", nargs="*")
    claims.set_defaults(run=cmd_claims)
    args = parser.parse_args(argv)
    return args.run(args)


if __name__ == "__main__":
    raise SystemExit(main())
