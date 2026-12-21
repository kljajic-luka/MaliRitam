#!/usr/bin/env python3
"""Antigravity & Claude Code Stop hook: nudges the agent back into the loop if iOS source/config files changed
while the branch's PR has no filled `## Handoff` section, capped at 2 nudges per conversation to prevent quota loops.
When GitHub cannot be asked (no `gh`, no network), the stop is allowed: a hook never blocks on what it cannot know.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

MAX_NUDGES_PER_CONVERSATION = 2
MAX_TRACKED_CONVERSATIONS = 100
GH_TIMEOUT_SECONDS = 6  # the hook itself is stopped after 10
IOS_SENSITIVE_RE = re.compile(
    r"^ios/.*(?:\.swift$|project\.yml$|Package\.swift$|Info\.plist$|PrivacyInfo\.xcprivacy$)"
)
ERROR_STOP_REASONS = {"error", "errored", "cancelled", "canceled", "user_cancelled", "aborted", "timeout"}


def state_file_path() -> Path:
    override = os.environ.get("MALI_RITAM_STOP_STATE_FILE")
    if override:
        return Path(override)
    return Path(tempfile.gettempdir()) / "mali-ritam-stop-handoff-counts.json"


def load_counts(path: Path) -> dict[str, int]:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
        if isinstance(data, dict):
            return {str(k): int(v) for k, v in data.items() if isinstance(v, int)}
    except (OSError, ValueError, TypeError):
        pass
    return {}


def save_counts(path: Path, counts: dict[str, int]) -> None:
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        # Preserve insertion/recency order (no sort_keys) so trimming acts as a true LRU.
        trimmed = dict(list(counts.items())[-MAX_TRACKED_CONVERSATIONS:])
        path.write_text(json.dumps(trimmed), encoding="utf-8")
    except OSError as exc:
        print(f"WARN [stop-handoff.py]: could not persist nudge counter ({exc}).", file=sys.stderr)


def _git_status_files(repo_root: Path) -> list[str]:
    override = os.environ.get("MALI_RITAM_TEST_CHANGED_FILES")
    if override is not None:
        return [line.strip() for line in override.splitlines() if line.strip()]
    try:
        out = subprocess.check_output(
            ["git", "status", "--porcelain", "-uall"],
            cwd=repo_root,
            text=True,
            stderr=subprocess.DEVNULL,
        )
    except (OSError, subprocess.CalledProcessError):
        return []
    files: list[str] = []
    for line in out.splitlines():
        if not line.strip():
            continue
        path_part = line[3:].strip()
        if " -> " in path_part:
            path_part = path_part.split(" -> ", 1)[1].strip()
        files.append(path_part.strip('"'))
    return files


def _git_committed_branch_files(repo_root: Path) -> list[str]:
    override = os.environ.get("MALI_RITAM_TEST_COMMITTED_FILES")
    if override is not None:
        return [line.strip() for line in override.splitlines() if line.strip()]
    # When MALI_RITAM_TEST_CHANGED_FILES is set without MALI_RITAM_TEST_COMMITTED_FILES,
    # stay isolated from the host repo's branch state so unit tests remain deterministic.
    if os.environ.get("MALI_RITAM_TEST_CHANGED_FILES") is not None:
        return []
    base_ref = os.environ.get("MALI_RITAM_STOP_BASE_REF", "origin/main")
    try:
        out = subprocess.check_output(
            ["git", "diff", "--name-only", f"{base_ref}...HEAD"],
            cwd=repo_root,
            text=True,
            stderr=subprocess.DEVNULL,
        )
    except (OSError, subprocess.CalledProcessError):
        return []
    return [line.strip() for line in out.splitlines() if line.strip()]


def changed_files(repo_root: Path) -> list[str]:
    seen: dict[str, None] = {}
    for path in _git_status_files(repo_root) + _git_committed_branch_files(repo_root):
        seen[path] = None
    return list(seen.keys())


def handoff_written(body: str) -> bool:
    """True when the PR body has a `## Handoff` section with words beyond the template's labels and comments."""
    section = re.search(r"^## Handoff\b[^\n]*\n(.*?)(?=^## |\Z)", body.replace("\r\n", "\n"), re.M | re.S)
    if not section:
        return False
    text = re.sub(r"<!--.*?-->", "", section.group(1), flags=re.S)
    text = re.sub(r"^\s*- \*\*[^*\n]+\*\*", "", text, flags=re.M)
    return bool(re.search(r"\w", text))


def handoff_problem(repo_root: Path) -> str | None:
    """What is missing, or None when the hand-off is written or GitHub cannot be asked."""
    body = os.environ.get("MALI_RITAM_TEST_PR_BODY")
    if body is None:
        try:
            done = subprocess.run(
                ["gh", "pr", "view", "--json", "body", "--jq", ".body"],
                cwd=repo_root, capture_output=True, text=True, timeout=GH_TIMEOUT_SECONDS, check=False,
            )
        except (OSError, subprocess.TimeoutExpired) as exc:
            print(f"WARN [stop-handoff.py]: could not ask GitHub for the PR ({exc}); allowing stop.", file=sys.stderr)
            return None
        if done.returncode != 0 and "no pull requests found" not in done.stderr:
            print(f"WARN [stop-handoff.py]: gh failed ({done.stderr.strip()[:200]}); allowing stop.", file=sys.stderr)
            return None
        if done.returncode != 0:
            return "this branch has no PR yet"
        body = done.stdout
    return None if handoff_written(body) else "the '## Handoff' section of this branch's PR is missing or empty"


def resolve_conversation_id(payload: dict[str, object]) -> str:
    for key in ("conversationId", "conversation_id", "sessionId", "session_id"):
        val = payload.get(key)
        if val is not None and str(val).strip():
            return str(val).strip()
    return f"ppid-{os.getppid()}"


def emit(decision: str, reason: str | None = None) -> int:
    payload: dict[str, str] = {"decision": decision}
    if reason:
        payload["reason"] = reason
    print(json.dumps(payload))
    return 0


def main() -> int:
    raw = sys.stdin.read().strip()
    payload: dict[str, object] = {}
    if raw:
        try:
            parsed = json.loads(raw)
            if isinstance(parsed, dict):
                payload = parsed
        except json.JSONDecodeError as exc:
            print(f"WARN [stop-handoff.py]: malformed JSON payload ({exc}); allowing stop.", file=sys.stderr)
            return emit("allow")

    stop_reason = str(
        payload.get("stopReason") or payload.get("stop_reason") or payload.get("reason") or payload.get("status") or ""
    ).lower()
    if stop_reason in ERROR_STOP_REASONS or bool(payload.get("error")) or bool(payload.get("isError")):
        return emit("allow")

    repo_root = Path(__file__).resolve().parents[2]
    changed = changed_files(repo_root)
    if not changed:
        return emit("allow")

    if not any(IOS_SENSITIVE_RE.search(path) for path in changed):
        return emit("allow")

    conv_id = resolve_conversation_id(payload)
    counter_path = state_file_path()
    counts = load_counts(counter_path)
    used = counts.get(conv_id, 0)

    if used >= MAX_NUDGES_PER_CONVERSATION:
        print(
            f"WARN [stop-handoff.py]: nudge cap ({MAX_NUDGES_PER_CONVERSATION}) reached for {conv_id}; allowing stop.",
            file=sys.stderr,
        )
        return emit("allow")

    problem = handoff_problem(repo_root)
    if problem is None:
        return emit("allow")

    # Pop + reinsert to refresh recency order for LRU trimming.
    counts.pop(conv_id, None)
    counts[conv_id] = used + 1
    save_counts(counter_path, counts)
    return emit(
        "continue",
        (
            f"iOS source or compliance files changed, but {problem} "
            f"(nudge {used + 1}/{MAX_NUDGES_PER_CONVERSATION}). Write the verified checks, open ends and the next step "
            "into the PR body under '## Handoff' (or run /session-handoff) before ending the turn. "
            "Never write them into docs/HANDOFF.md."
        ),
    )


if __name__ == "__main__":
    raise SystemExit(main())
