#!/usr/bin/env python3
"""Flow metrics: how fast and how safely PRs land (Fast lane plan section 5). Every number is read from GitHub.

  flow_metrics.py [--days 14]          a table for people
  flow_metrics.py [--days 14] --json   the same numbers for a program, such as Luka Hub

What the numbers mean:
- Only PRs into `main` count. Scratch PRs are left out: another base, a `scratch/` branch or a title that starts
  with "scratch".
- Lead time runs from the push that created the branch to the merge. Without that push on record, from PR creation.
- "No human touch" is proven only when GitHub's auto-merge landed the PR and it has no `po-approved` label. Agents and
  the Product Owner share one login, so a direct merge is counted on its own line and proves neither.
- A revert counts against the PR it takes back. A fix-forward is a merged PR whose body says `Repairs #N`, or whose
  type is `fix` and that changes a code file of a PR merged in the 48 hours before. The second rule is a guess.
- Red CI leaves out "Risk tier": it is red by design until a verdict or a yes arrives. Its red runs are a separate line.
  A red run that a rerun turned green is not counted: GitHub lists only the last attempt.
- UI proof runs come from the bot's PR comment and its edit history. A run that a newer push replaced leaves no comment.
"""

from __future__ import annotations

import argparse
import json
import math
import re
import statistics
import subprocess
import sys
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import risk_tier  # noqa: E402

SCHEMA = 1
BASE = "main"
REPAIR_WINDOW = timedelta(hours=48)
# Plan section 5: T3 autonomy is proposed once this many T2 merges in a row had no revert.
T2_MERGES_NEEDED = 50
READERS = 6  # GitHub calls at the same time: enough to be quick, far below its limit
NO_TIER = "no tier"
UI_PROOF_AUTHOR = "github-actions"
UI_PROOF_RE = re.compile(r"UI proof: (PASS|FAIL) [0-9a-f]{40}")
SECOND_TRY_RE = re.compile(r"^- Passed only on the second try: (.+)$", re.M)
REPAIRS_RE = re.compile(r"^\W*Repairs #(\d+)\b", re.M | re.I)
TEST_FILE_RE = re.compile(r"Tests/|/test-[^/]+$")
MAC_GATE_STEP_RE = re.compile(r"Mac gate step failed: (.+?) \(exit \d+\)")

PULLS_QUERY = """
query($search: String!, $after: String) {
  search(type: ISSUE, query: $search, first: 25, after: $after) {
    pageInfo { hasNextPage endCursor }
    nodes { ... on PullRequest {
      number title body headRefName createdAt mergedAt mergeCommit { oid }
      labels(first: 30) { nodes { name } }
      files(first: 100) { nodes { path } }
      timelineItems(last: 5, itemTypes: [AUTO_MERGE_ENABLED_EVENT, AUTO_SQUASH_ENABLED_EVENT, AUTO_MERGE_DISABLED_EVENT]) {
        nodes { __typename }
      }
      comments(first: 100) { nodes {
        author { login } authorAssociation createdAt body
        userContentEdits(first: 50) { nodes { editedAt diff } }
      } }
    } }
  }
}
"""


def when(text: str) -> datetime:
    return datetime.fromisoformat(text.replace("Z", "+00:00"))


def is_scratch(branch: str, title: str) -> bool:
    return branch.startswith("scratch/") or title.lower().startswith("scratch")


# --- GitHub ---------------------------------------------------------------------


def search_pulls(repo: str, terms: str) -> list[dict]:
    pulls, after = [], None
    while True:
        args = ["api", "graphql", "-f", f"query={PULLS_QUERY}", "-f", f"search=repo:{repo} is:pr base:{BASE} {terms}"]
        page = risk_tier.gh_json(*args, *(["-f", f"after={after}"] if after else []))["data"]["search"]
        pulls += [node for node in page["nodes"] if node and not is_scratch(node["headRefName"], node["title"])]
        if not page["pageInfo"]["hasNextPage"]:
            return pulls
        after = page["pageInfo"]["endCursor"]


def branch_pushes(repo: str, since: datetime) -> dict[str, list[datetime]]:
    """Branch name to the times it was created by a push. GitHub keeps this after the branch is deleted."""
    age = datetime.now(timezone.utc) - since
    period = "month" if age < timedelta(days=28) else "quarter" if age < timedelta(days=88) else "year"
    path = f"repos/{repo}/activity?per_page=100&activity_type=branch_creation&time_period={period}"
    pushes: dict[str, list[datetime]] = {}
    for page in risk_tier.gh_json("api", "--paginate", "--slurp", path):
        for item in page:
            pushes.setdefault(item["ref"].removeprefix("refs/heads/"), []).append(when(item["timestamp"]))
    return pushes


def red_runs(repo: str, since: datetime) -> list[dict]:
    """Every red run since then: {branch, workflow, causes}. Jobs are read only for runs that can have a cause."""

    def listed(status: str) -> list[dict]:
        path = f"repos/{repo}/actions/runs?per_page=100&status={status}&created=>={since:%Y-%m-%dT%H:%M:%SZ}"
        return [run for page in risk_tier.gh_json("api", "--paginate", "--slurp", path) for run in page["workflow_runs"]]

    def entry(run: dict) -> dict:
        branch = run["head_branch"] or ""
        silent = is_scratch(branch, "") or run["name"] == risk_tier.CHECK_NAME
        return {"branch": branch, "workflow": run["name"], "causes": [] if silent else run_causes(repo, run)}

    with ThreadPoolExecutor(READERS) as pool:
        runs = [run for part in pool.map(listed, ("failure", "timed_out", "startup_failure")) for run in part]
        return list(pool.map(entry, runs))


def run_causes(repo: str, run: dict) -> list[str]:
    causes = []
    jobs = risk_tier.gh_json("api", f"repos/{repo}/actions/runs/{run['id']}/jobs?per_page=100")["jobs"]
    for job in jobs:
        if job["conclusion"] not in ("failure", "timed_out"):
            continue
        name = job["name"].split(":")[0].split(" (")[0]
        steps = []
        if name == "Mac gate":  # one workflow step runs the whole gate; its own steps are in the annotations
            notes = risk_tier.gh_json("api", f"repos/{repo}/check-runs/{job['id']}/annotations?per_page=50")
            steps = [match.group(1) for note in notes if (match := MAC_GATE_STEP_RE.search(note.get("message") or ""))]
        if not steps:
            steps = [step["name"] for step in job.get("steps") or [] if step["conclusion"] in ("failure", "timed_out")][:1]
        causes += [f"{name}: {step}" for step in steps] or [f"{name}: {job['conclusion']}"]
    return causes or [f"{run['name']}: the workflow did not start"]


# --- Numbers ----------------------------------------------------------------------


def tier_of(pull: dict) -> str:
    return next((name[5:] for name in labels_of(pull) if name.startswith("tier:")), NO_TIER)


def labels_of(pull: dict) -> set[str]:
    return {label["name"] for label in pull["labels"]["nodes"]}


def lead_hours(pull: dict, pushes: dict[str, list[datetime]]) -> float:
    created = when(pull["createdAt"])
    # A branch name can be used twice: the push that belongs to this PR is the last one before it was opened.
    start = max((push for push in pushes.get(pull["headRefName"], []) if push <= created), default=created)
    return (when(pull["mergedAt"]) - start).total_seconds() / 3600


def spread(hours: list[float]) -> dict:
    if not hours:
        return {"merged": 0, "median_hours": None, "p90_hours": None}
    ranked = sorted(hours)
    return {
        "merged": len(ranked),
        "median_hours": round(statistics.median(ranked), 2),
        "p90_hours": round(ranked[math.ceil(0.9 * len(ranked)) - 1], 2),
    }


def auto_merged(pull: dict) -> bool:
    events = [event["__typename"] for event in pull["timelineItems"]["nodes"]]
    return bool(events) and events[-1] != "AutoMergeDisabledEvent"


def code_files(pull: dict) -> set[str]:
    """What a fix can repair: code that ships or runs in CI, never tests, docs or the UI test map."""
    paths = {node["path"] for node in pull["files"]["nodes"]}
    return {path for path in paths if path.endswith((".swift", ".py", ".sh", ".yml")) and not TEST_FILE_RE.search(path)}


def reverted_pull(pull: dict, merged: list[dict]) -> dict | None:
    """The PR that `pull` takes back: named by GitHub's revert button or by scripts/ci/main_watch.sh."""
    if not pull["title"].lower().startswith("revert"):
        return None
    number = re.search(r"^Reverts \S*#(\d+)", pull["body"] or "", re.M)
    sha = re.search(r"\b[0-9a-f]{7,40}$", pull["title"])
    for other in merged:
        if number and other["number"] == int(number.group(1)):
            return other
        if sha and (other["mergeCommit"] or {}).get("oid", "").startswith(sha.group(0)):
            return other
    return None


def repairs(merged: list[dict]) -> list[dict]:
    """Reverts and fix-forwards that landed within 48 hours of the merge they repair."""
    found = []
    ordered = sorted(merged, key=lambda pull: pull["mergedAt"])
    for index, pull in enumerate(ordered):
        landed = when(pull["mergedAt"])
        recent = [other for other in ordered[:index] if landed - when(other["mergedAt"]) <= REPAIR_WINDOW]
        kind, target = "revert", reverted_pull(pull, recent)
        if target is None and not pull["title"].lower().startswith("revert"):
            kind = "fix-forward"
            named = {int(number) for number in REPAIRS_RE.findall(pull["body"] or "")}
            target = next((other for other in reversed(recent) if other["number"] in named), None)
            if target is None and not named and re.match(r"fix\b", pull["title"], re.I):
                target = next((other for other in reversed(recent) if code_files(other) & code_files(pull)), None)
        if target is not None:
            found.append({"kind": kind, "pr": pull["number"], "repairs": target["number"], "tier": tier_of(target)})
    return found


def first_verdict(pull: dict) -> str | None:
    for comment in sorted(pull["comments"]["nodes"], key=lambda comment: comment["createdAt"]):
        match = risk_tier.VERDICT_RE.fullmatch(comment["body"].split("\n", 1)[0])
        if match and comment["authorAssociation"] in risk_tier.TRUSTED_AUTHORS:
            return match.group(1)
    return None


def ui_proof_runs(pulls: list[dict], since: datetime) -> dict:
    results, second = Counter(), []
    for pull in pulls:
        for comment in pull["comments"]["nodes"]:
            if (comment["author"] or {}).get("login") != UI_PROOF_AUTHOR:
                continue
            # An edited comment lists every version, the first one too. One that was never edited lists none.
            versions = [(edit["editedAt"], edit["diff"] or "") for edit in comment["userContentEdits"]["nodes"]]
            for stamp, body in versions or [(comment["createdAt"], comment["body"])]:
                match = UI_PROOF_RE.match(body)
                if not match or when(stamp) < since:
                    continue
                tests = SECOND_TRY_RE.findall(body)
                results["runs"] += 1
                results["failed"] += match.group(1) == "FAIL"
                results["with_second_try"] += bool(tests)
                second += [{"pr": pull["number"], "test": test} for test in tests]
    return {key: results[key] for key in ("runs", "failed", "with_second_try")} | {"second_try_tests": second}


def t3_switch(merged: list[dict]) -> dict:
    """The two conditions of plan section 5 for proposing T3 autonomy, over the last 50 T2 merges."""
    ordered = sorted(merged, key=lambda pull: pull["mergedAt"])
    t2 = [pull for pull in ordered if tier_of(pull) == "T2"][-T2_MERGES_NEEDED:]
    t3 = [pull for pull in ordered if tier_of(pull) == "T3" and t2 and pull["mergedAt"] >= t2[0]["mergedAt"]]
    not_first_time = [pull["number"] for pull in t3 if first_verdict(pull) in (None, "REQUEST CHANGES")]
    # Any later revert counts here, not only one within 48 hours.
    reverts = [pull["number"] for pull in ordered if reverted_pull(pull, t2)]
    return {
        "t2_merges": len(t2), "t2_merges_needed": T2_MERGES_NEEDED, "t2_reverts": reverts,
        "t3_merges": len(t3), "t3_not_approved_first_time": not_first_time,
        "ready": len(t2) == T2_MERGES_NEEDED and not reverts and not not_first_time,
    }


def compute(pulls: list[dict], pushes: dict[str, list[datetime]], runs: list[dict], now: datetime, days: int) -> dict:
    since = now - timedelta(days=days)
    merged = [pull for pull in pulls if pull["mergedAt"]]
    window = [pull for pull in merged if when(pull["mergedAt"]) >= since]
    numbers = {pull["number"] for pull in window}
    recent = [item for item in repairs(merged) if item["pr"] in numbers]
    tiers = {}
    for tier in (*risk_tier.TIERS, NO_TIER):
        group = [pull for pull in window if tier_of(pull) == tier]
        tiers[tier] = spread([lead_hours(pull, pushes) for pull in group]) | {
            "reverts_48h": sum(item["kind"] == "revert" and item["tier"] == tier for item in recent),
            "fix_forwards_48h": sum(item["kind"] == "fix-forward" and item["tier"] == tier for item in recent),
        }
    no_yes = [pull for pull in window if risk_tier.APPROVED_LABEL not in labels_of(pull)]
    auto = sum(auto_merged(pull) for pull in no_yes)
    ours = [run for run in runs if not is_scratch(run["branch"], "")]
    red = [run for run in ours if run["workflow"] != risk_tier.CHECK_NAME]
    causes = Counter(cause for run in red for cause in run["causes"])
    return {
        "schema": SCHEMA,
        "generated_at": f"{now:%Y-%m-%dT%H:%M:%SZ}",
        "days": days,
        "merged": len(window),
        "merged_per_day": round(len(window) / days, 2),
        "no_human_touch": {
            "auto_merged_without_po_approval": auto,
            "share": round(auto / len(window), 3) if window else None,
            "merged_directly_without_po_approval": len(no_yes) - auto,
            "po_approved": len(window) - len(no_yes),
        },
        "lead_time": {"all": spread([lead_hours(pull, pushes) for pull in window]), "by_tier": tiers},
        "repairs_48h": recent,
        "red_ci": {
            "runs": len(red),
            "top_causes": [{"cause": cause, "runs": count} for cause, count in causes.most_common(3)],
            "risk_tier_waits": len(ours) - len(red),
        },
        "ui_proof": ui_proof_runs(pulls, since),
        "t3_switch": t3_switch(merged),
    }


# --- Output -----------------------------------------------------------------------


def duration(hours: float | None) -> str:
    if hours is None:
        return "-"
    minutes = round(hours * 60)
    return f"{minutes // 60}h {minutes % 60:02d}m" if minutes < 2880 else f"{minutes / 1440:.1f}d"


def table(data: dict) -> str:
    """Markdown, so it can be pasted into a PR as it is."""
    touch, proof, switch, red = data["no_human_touch"], data["ui_proof"], data["t3_switch"], data["red_ci"]
    lines = [f"Flow metrics, last {data['days']} days (to {data['generated_at']}), PRs into `{BASE}`, scratch PRs left out", ""]
    lines += ["| Tier | Merged | Lead time, median | Lead time, p90 | Reverts in 48 h | Fix-forwards in 48 h |", "|---|---|---|---|---|---|"]
    rows = [(tier, row) for tier, row in data["lead_time"]["by_tier"].items() if row["merged"] or tier != NO_TIER]
    for tier, row in rows:
        lines.append(
            f"| {tier} | {row['merged']} | {duration(row['median_hours'])} | {duration(row['p90_hours'])} "
            f"| {row['reverts_48h']} | {row['fix_forwards_48h']} |"
        )
    whole = data["lead_time"]["all"]
    kinds = Counter(item["kind"] for item in data["repairs_48h"])
    lines.append(
        f"| All | {whole['merged']} | {duration(whole['median_hours'])} | {duration(whole['p90_hours'])} "
        f"| {kinds['revert']} | {kinds['fix-forward']} |"
    )
    share = "-" if touch["share"] is None else f"{touch['share']:.0%}"
    lines += ["", "| Number | Value |", "|---|---|", f"| Merged PRs per day | {data['merged_per_day']} |"]
    lines.append(f"| Merged with no human touch (auto-merge, no `po-approved`) | {touch['auto_merged_without_po_approval']} ({share}) |")
    lines.append(f"| Merged directly, no `po-approved` (cannot tell who) | {touch['merged_directly_without_po_approval']} |")
    lines.append(f"| Merged with `po-approved` | {touch['po_approved']} |")
    for item in data["repairs_48h"]:
        lines.append(f"| {item['kind'].capitalize()} | #{item['pr']} repairs #{item['repairs']} ({item['tier']}) |")
    lines.append(f"| Red CI runs | {red['runs']} |")
    for rank, item in enumerate(red["top_causes"], 1):
        cause = item["cause"].replace("|", "/")
        lines.append(f"| Red CI cause {rank} | {cause} ({item['runs']}) |")
    lines.append(f"| `Risk tier` waiting for a permit | {red['risk_tier_waits']} red runs |")
    lines.append(f"| UI proof runs | {proof['runs']}, of them {proof['failed']} failed |")
    lines.append(f"| UI proof runs that needed a second try (limit 1 in 20) | {proof['with_second_try']} |")
    for item in proof["second_try_tests"]:
        lines.append(f"| Second try | #{item['pr']} {item['test']} |")
    lines.append(
        f"| T3 switch: T2 merges, reverts among them | {switch['t2_merges']} of {switch['t2_merges_needed']}, {len(switch['t2_reverts'])} |"
    )
    late = ", ".join(f"#{number}" for number in switch["t3_not_approved_first_time"]) or "none"
    lines.append(f"| T3 switch: T3 PRs not approved at the first review | {late} (of {switch['t3_merges']}) |")
    lines.append(f"| T3 switch: ready to propose | {'yes' if switch['ready'] else 'no'} |")
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--days", type=int, default=14)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args(argv)
    if args.days < 1:
        parser.error("--days must be at least 1")
    now = datetime.now(timezone.utc)
    since = now - timedelta(days=args.days)
    try:
        repo = risk_tier.repo_slug()
        # The T3 switch looks at the last 50 T2 merges, which can be older than the window.
        t2 = sorted(pull["mergedAt"] for pull in search_pulls(repo, "is:merged label:tier:T2 sort:created-desc"))
        start = min([since, *(when(stamp) for stamp in t2[-T2_MERGES_NEEDED:][:1])]) - REPAIR_WINDOW
        with ThreadPoolExecutor(READERS) as pool:
            pulls = pool.submit(search_pulls, repo, f"updated:>={start:%Y-%m-%dT%H:%M:%SZ}")
            pushes = pool.submit(branch_pushes, repo, start)
            runs = pool.submit(red_runs, repo, since)
        data = compute(pulls.result(), pushes.result(), runs.result(), now, args.days)
    except (OSError, subprocess.CalledProcessError) as error:
        print(f"ERROR: GitHub could not be read: {getattr(error, 'stderr', None) or error}", file=sys.stderr)
        return 1
    print(json.dumps(data, indent=2) if args.json else table(data))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
