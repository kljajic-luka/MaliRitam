#!/usr/bin/env python3
"""Deterministic smoke & boundary tests for Antigravity PreToolUse and Stop hooks."""

from __future__ import annotations

import json
import os
import subprocess
import tempfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
GUARD = str(REPO_ROOT / "scripts/hooks/guard-paths.py")
STOP = str(REPO_ROOT / "scripts/hooks/stop-handoff.py")


def run_hook(script: str, raw_input: str, env_extra: dict[str, str] | None = None) -> dict[str, str]:
    env = os.environ.copy()
    if env_extra:
        env.update(env_extra)
    proc = subprocess.run(
        [script],
        input=raw_input,
        text=True,
        capture_output=True,
        check=True,
        env=env,
    )
    return json.loads(proc.stdout)


def test_guard_hook() -> int:
    cases: list[tuple[str, str, str]] = [
        (
            "deny legacy-web view_file",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/legacy-web/package.json"}}}),
            "deny",
        ),
        (
            "deny legacy-web grep_search SearchPath",
            json.dumps({"toolCall": {"name": "grep_search", "args": {"SearchPath": "/repo/legacy-web/src", "Query": "foo"}}}),
            "deny",
        ),
        (
            "deny legacy-web find_by_name SearchDirectory",
            json.dumps({"toolCall": {"name": "find_by_name", "args": {"SearchDirectory": "/repo/legacy-web"}}}),
            "deny",
        ),
        (
            "deny legacy-web list_dir DirectoryPath",
            json.dumps({"toolCall": {"name": "list_dir", "args": {"DirectoryPath": "/repo/legacy-web"}}}),
            "deny",
        ),
        (
            "deny .env.local",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/.env.local"}}}),
            "deny",
        ),
        (
            "deny .mrbak backup file",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/tmp/family.mrbak"}}}),
            "deny",
        ),
        (
            "deny git push --force",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "git push --force origin feat/x"}}}),
            "deny",
        ),
        (
            "deny git commit --no-verify",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "git commit --no-verify -m wip"}}}),
            "deny",
        ),
        (
            "deny git reset --hard",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "git reset --hard HEAD~1"}}}),
            "deny",
        ),
        (
            "deny rm -rf",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "rm -rf ios/LittleRhythmCore"}}}),
            "deny",
        ),
        (
            "ask plain git push",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "git push -u origin feat/safe"}}}),
            "ask",
        ),
        (
            "ask write_to_file project.yml",
            json.dumps({"toolCall": {"name": "write_to_file", "args": {"TargetFile": "/repo/ios/project.yml", "CodeContent": ""}}}),
            "ask",
        ),
        (
            "allow view_file project.yml",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/ios/project.yml"}}}),
            "allow",
        ),
        (
            "allow HomeView.swift",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/ios/LittleRhythmApp/Views/HomeView.swift"}}}),
            "allow",
        ),
        (
            "allow malformed JSON fail-open",
            "{not-valid-json",
            "allow",
        ),
    ]

    for label, payload, expected in cases:
        got = run_hook(GUARD, payload)["decision"]
        assert got == expected, f"guard-paths.py '{label}' failed: expected {expected}, got {got}"
    return len(cases)


def test_stop_hook() -> int:
    with tempfile.TemporaryDirectory() as tmpdir:
        state_file = str(Path(tmpdir) / "counts.json")
        base_env = {"MALI_RITAM_STOP_STATE_FILE": state_file}

        # 1. Clean working tree -> allow
        res = run_hook(
            STOP,
            json.dumps({"conversationId": "conv-clean"}),
            {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": ""},
        )
        assert res["decision"] == "allow", f"Expected allow on clean tree, got {res}"

        # 2. iOS Swift changed without HANDOFF -> continue twice, then cap to allow on 3rd
        stale_env = {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": "ios/LittleRhythmApp/Views/HomeView.swift\n"}
        r1 = run_hook(STOP, json.dumps({"conversationId": "conv-stale"}), stale_env)
        r2 = run_hook(STOP, json.dumps({"conversationId": "conv-stale"}), stale_env)
        r3 = run_hook(STOP, json.dumps({"conversationId": "conv-stale"}), stale_env)
        assert r1["decision"] == "continue", f"Expected continue #1, got {r1}"
        assert r2["decision"] == "continue", f"Expected continue #2, got {r2}"
        assert r3["decision"] == "allow", f"Expected cap allow #3, got {r3}"

        # 3. iOS Swift changed WITH HANDOFF updated -> allow
        synced_env = {
            **base_env,
            "MALI_RITAM_TEST_CHANGED_FILES": "ios/LittleRhythmApp/Views/HomeView.swift\ndocs/HANDOFF.md\n",
        }
        r4 = run_hook(STOP, json.dumps({"conversationId": "conv-synced"}), synced_env)
        assert r4["decision"] == "allow", f"Expected allow when HANDOFF updated, got {r4}"

        # 4. Error stop -> allow immediately without nudging
        r5 = run_hook(
            STOP,
            json.dumps({"conversationId": "conv-err", "stopReason": "error"}),
            stale_env,
        )
        assert r5["decision"] == "allow", f"Expected allow on error stop, got {r5}"

    return 4


def main() -> int:
    guard_count = test_guard_hook()
    stop_count = test_stop_hook()
    print(f"PASS [hooks]: guard-paths.py ({guard_count}/{guard_count}) & stop-handoff.py ({stop_count}/{stop_count}) verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
