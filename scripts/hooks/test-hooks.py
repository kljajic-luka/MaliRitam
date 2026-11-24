#!/usr/bin/env python3
"""Deterministic smoke, bypass & false-positive tests for Antigravity hooks and check.sh --quiet."""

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
        # Quarantine & secret denials (including search/list/code_item + APFS case insensitivity)
        (
            "deny legacy-web view_file",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/legacy-web/package.json"}}}),
            "deny",
        ),
        (
            "deny uppercase LEGACY-WEB (APFS case-insensitivity)",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/LEGACY-WEB/package.json"}}}),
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
            "deny legacy-web view_code_item File",
            json.dumps({"toolCall": {"name": "view_code_item", "args": {"File": "/repo/legacy-web/src/index.ts"}}}),
            "deny",
        ),
        (
            "deny .env.local",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/.env.local"}}}),
            "deny",
        ),
        (
            "deny lowercase local.xcconfig",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/ios/local.xcconfig"}}}),
            "deny",
        ),
        (
            "deny uppercase .MRBAK backup file",
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/tmp/family.MRBAK"}}}),
            "deny",
        ),
        # Destructive git & rm bypass tests
        (
            "deny git push --force",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "git push --force origin feat/x"}}}),
            "deny",
        ),
        (
            "deny git -C /repo push --force",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "git -C /repo push --force origin main"}}}),
            "deny",
        ),
        (
            "deny git commit --no-verify",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "git commit --no-verify -m wip"}}}),
            "deny",
        ),
        (
            "deny git -C /repo reset --hard",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "git -C /repo reset --hard HEAD~1"}}}),
            "deny",
        ),
        (
            "deny rm -rf",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "rm -rf ios/LittleRhythmCore"}}}),
            "deny",
        ),
        (
            "deny split rm -r -f",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "rm -r -f ios/LittleRhythmCore"}}}),
            "deny",
        ),
        (
            "deny /bin/rm -rf",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "/bin/rm -rf ios/LittleRhythmCore"}}}),
            "deny",
        ),
        (
            "deny sudo rm --force -r",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "sudo rm --force -r ios/LittleRhythmCore"}}}),
            "deny",
        ),
        # Ask confirmations (plain git push, sensitive config, hook self-edit)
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
            "ask edit guard-paths.py self-protection",
            json.dumps({"toolCall": {"name": "replace_file_content", "args": {"TargetFile": "/repo/scripts/hooks/guard-paths.py"}}}),
            "ask",
        ),
        # False-positive regressions: commit/PR prose mentioning legacy-web, .mrbak, --no-verify, git push
        (
            "allow git commit prose mentioning legacy-web",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": 'git commit -m "chore: keep legacy-web quarantined"'}}}),
            "allow",
        ),
        (
            "allow git commit prose mentioning --no-verify",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": 'git commit -m "chore: block --no-verify in hook"'}}}),
            "allow",
        ),
        (
            "allow gh pr create body mentioning family.mrbak",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": 'gh pr create --title "test" --body "Verify family.mrbak restore"'}}}),
            "allow",
        ),
        (
            "allow git commit prose mentioning git push",
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": 'git commit -m "docs: explain git push rules"'}}}),
            "allow",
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

        # 2. iOS Swift changed without HANDOFF -> continue twice, then cap to allow on 3rd (snake_case id too)
        stale_env = {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": "ios/LittleRhythmApp/Views/HomeView.swift\n"}
        r1 = run_hook(STOP, json.dumps({"conversation_id": "conv-stale"}), stale_env)
        r2 = run_hook(STOP, json.dumps({"conversation_id": "conv-stale"}), stale_env)
        r3 = run_hook(STOP, json.dumps({"conversation_id": "conv-stale"}), stale_env)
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

        # 5. True LRU order: inserting 105 keys starting with 'z' then a new key '000-newest' keeps '000-newest'
        seeded = {f"z-old-{i:03d}": 1 for i in range(105)}
        Path(state_file).write_text(json.dumps(seeded), encoding="utf-8")
        r6 = run_hook(STOP, json.dumps({"conversationId": "000-newest"}), stale_env)
        assert r6["decision"] == "continue"
        persisted = json.loads(Path(state_file).read_text(encoding="utf-8"))
        assert "000-newest" in persisted, "LRU trimming dropped the newest key due to alphabetical sorting!"
        assert len(persisted) == 100

    return 5


def test_quiet_check_failure_propagation() -> int:
    # Verify bash subshell pattern in scripts/check.sh actually propagates non-zero exit codes
    proc = subprocess.run(
        ["bash", "-euo", "pipefail", "-c", "set +e; ( set -euo pipefail; false; echo unreachable ) >/dev/null 2>&1; exit $?"],
        check=False,
    )
    assert proc.returncode != 0, "check.sh --quiet subshell failed to propagate non-zero exit code!"
    check_text = (REPO_ROOT / "scripts/check.sh").read_text(encoding="utf-8")
    assert "( set -euo pipefail; run_all_checks )" in check_text
    return 1


def main() -> int:
    guard_count = test_guard_hook()
    stop_count = test_stop_hook()
    quiet_count = test_quiet_check_failure_propagation()
    print(
        f"PASS [hooks]: guard-paths.py ({guard_count}/{guard_count}), "
        f"stop-handoff.py ({stop_count}/{stop_count}) & check.sh --quiet ({quiet_count}/{quiet_count}) verified."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
