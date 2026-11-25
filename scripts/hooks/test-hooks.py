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
        ("deny malformed JSON fail-closed", "{not-valid-json", "deny"),
        ("deny empty payload fail-closed", "", "deny"),
        ("deny non-object JSON fail-closed", "[]", "deny"),
        ("deny .. traversal (view_file)", json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/ios/../legacy-web/package.json"}}}), "deny"),
        ("deny .. traversal (run_command)", json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "cat ios/../legacy-web/package.json"}}}), "deny"),
        ("ask gh pr merge --admin", json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "gh pr merge 26 --squash --admin --delete-branch"}}}), "ask"),
        ("allow normal gh pr list", json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": "gh pr list --state open"}}}), "allow"),
    ]

    for label, payload, expected in cases:
        got = run_hook(GUARD, payload)["decision"]
        assert got == expected, f"guard-paths.py '{label}' failed: expected {expected}, got {got}"

    # Symlink canonicalization bypass tests
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        (tmp / "legacy-web").mkdir()
        secret_file = tmp / "legacy-web" / "index.ts"
        secret_file.write_text("export {};\n", encoding="utf-8")
        link = tmp / "harmless.swift"
        link.symlink_to(secret_file)
        for payload in (
            json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": str(link)}}}),
            json.dumps({"toolCall": {"name": "run_command", "args": {"CommandLine": f"cat {link}"}}}),
        ):
            assert run_hook(GUARD, payload)["decision"] == "deny"

    return len(cases) + 2


def test_stop_hook() -> int:
    with tempfile.TemporaryDirectory() as tmpdir:
        state_file = str(Path(tmpdir) / "counts.json")
        base_env = {"MALI_RITAM_STOP_STATE_FILE": state_file}

        # 1. Clean working tree -> allow
        res = run_hook(STOP, json.dumps({"conversationId": "conv-clean"}), {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": ""})
        assert res["decision"] == "allow", f"Expected allow on clean tree, got {res}"

        # 2. iOS Swift changed without HANDOFF -> continue twice, then cap to allow on 3rd (snake_case id too)
        stale_env = {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": "ios/LittleRhythmApp/Views/HomeView.swift\n"}
        r1 = run_hook(STOP, json.dumps({"conversation_id": "conv-stale"}), stale_env)
        r2 = run_hook(STOP, json.dumps({"conversation_id": "conv-stale"}), stale_env)
        r3 = run_hook(STOP, json.dumps({"conversation_id": "conv-stale"}), stale_env)
        assert (r1["decision"], r2["decision"], r3["decision"]) == ("continue", "continue", "allow")

        # 3. iOS Swift changed WITH HANDOFF updated -> allow
        synced_env = {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": "ios/LittleRhythmApp/Views/HomeView.swift\ndocs/HANDOFF.md\n"}
        assert run_hook(STOP, json.dumps({"conversationId": "conv-synced"}), synced_env)["decision"] == "allow"

        # 4. Error stop -> allow immediately without nudging
        assert run_hook(STOP, json.dumps({"conversationId": "conv-err", "stopReason": "error"}), stale_env)["decision"] == "allow"

        # 5. True LRU order: inserting 105 keys starting with 'z' then a new key '000-newest' keeps '000-newest'
        Path(state_file).write_text(json.dumps({f"z-old-{i:03d}": 1 for i in range(105)}), encoding="utf-8")
        assert run_hook(STOP, json.dumps({"conversationId": "000-newest"}), stale_env)["decision"] == "continue"
        persisted = json.loads(Path(state_file).read_text(encoding="utf-8"))
        assert "000-newest" in persisted and len(persisted) == 100

        # 6. Committed branch diff with clean working tree catches missing HANDOFF update
        assert run_hook(
            STOP,
            json.dumps({"conversationId": "conv-committed-stale"}),
            {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": "", "MALI_RITAM_TEST_COMMITTED_FILES": "ios/LittleRhythmApp/Views/FeedbackSheet.swift\n"},
        )["decision"] == "continue"
        assert run_hook(
            STOP,
            json.dumps({"conversationId": "conv-committed-synced"}),
            {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": "", "MALI_RITAM_TEST_COMMITTED_FILES": "ios/LittleRhythmApp/Views/FeedbackSheet.swift\ndocs/HANDOFF.md\n"},
        )["decision"] == "allow"

    return 7


def test_quiet_check_failure_propagation() -> int:
    # Verify bash subshell pattern in scripts/check.sh actually propagates non-zero exit codes
    proc = subprocess.run(
        ["bash", "-euo", "pipefail", "-c", "set +e; ( set -euo pipefail; false; echo unreachable ) >/dev/null 2>&1; exit $?"],
        check=False,
    )
    assert proc.returncode != 0, "check.sh --quiet subshell failed to propagate non-zero exit code!"
    assert "( set -euo pipefail; run_all_checks )" in (REPO_ROOT / "scripts/check.sh").read_text(encoding="utf-8")
    return 1


def test_static_sensors() -> int:
    import importlib.util, sys

    sys.dont_write_bytecode = True

    def load_module(name: str, rel: str):
        spec = importlib.util.spec_from_file_location(name, REPO_ROOT / rel)
        assert spec and spec.loader
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        return mod

    lint_copy = load_module("lint_copy", "scripts/lint-copy.py")
    docs_drift = load_module("check_docs_drift", "scripts/check-docs-drift.py")

    # 1. Apple 5.1.3(ii) CloudKit / NSUbiquitousKeyValueStore sensor
    assert lint_copy.check_cloudkit_v1_source("import CloudKit\n", "ios/Foo.swift")
    assert lint_copy.check_cloudkit_v1_source("let s = NSUbiquitousKeyValueStore.default\n", "ios/Foo.swift")
    assert not lint_copy.check_cloudkit_v1_source("// Future v1.1: import CloudKit\nstruct Foo {}\n", "ios/Foo.swift")

    # 2. Anti-hollow-test sensor
    assert any("zero #expect/XCTAssert" in e for e in lint_copy.check_hollow_tests_source("@Test\nfunc hollow() { let x = 1 }\n", "ios/Tests/A.swift")[1])
    assert any("tautological" in e for e in lint_copy.check_hollow_tests_source("@Test\nfunc taut() { #expect(true) }\n", "ios/Tests/A.swift")[1])
    assert any("tautological" in e for e in lint_copy.check_hollow_tests_source("func testTaut() { XCTAssertTrue(true) }\n", "ios/Tests/A.swift")[1])
    assert any("empty catch" in e for e in lint_copy.check_hollow_tests_source("@Test\nfunc s() { do { try f() } catch {}\n#expect(1 == 1) }\n", "ios/Tests/A.swift")[1])
    assert not lint_copy.check_hollow_tests_source("func assertH(_ x: Int) { #expect(x > 0) }\n@Test\nfunc ok() { assertH(2) }\n", "ios/Tests/A.swift")[1]

    # 3. Context budget (AGENTS.md <= 100) & YAML frontmatter trigger guard
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        for name, body, expect_err in [
            ("big.md", "\n".join(f"l{i}" for i in range(101)) + "\n", True),
            ("ok.md", "\n".join(f"l{i}" for i in range(100)) + "\n", False),
        ]:
            p = tmp / name
            p.write_text(body, encoding="utf-8")
            assert bool(docs_drift.validate_agents_budget(p)) is expect_err
        for name, fm, expect_err in [
            ("bad.md", "---\ntrigger: alwaysOn\ndescription: bad\n---\nBody\n", True),
            ("camel.md", "---\nalwaysOn: true\ntrigger: always_on\ndescription: bad\n---\nBody\n", True),
            ("glob_no.md", "---\ntrigger: glob\ndescription: missing\n---\nBody\n", True),
            ("glob_ok.md", "---\ntrigger: glob\nglobs: \"ios/**\"\ndescription: ok\n---\nBody\n", False),
        ]:
            p = tmp / name
            p.write_text(fm, encoding="utf-8")
            assert bool(docs_drift.validate_rule_frontmatter(p, tmp)) is expect_err

    return 14


def main() -> int:
    guard_count = test_guard_hook()
    stop_count = test_stop_hook()
    quiet_count = test_quiet_check_failure_propagation()
    sensor_count = test_static_sensors()
    print(
        f"PASS [hooks]: guard-paths.py ({guard_count}/{guard_count}), "
        f"stop-handoff.py ({stop_count}/{stop_count}), check.sh --quiet ({quiet_count}/{quiet_count}) "
        f"& static sensors ({sensor_count}/{sensor_count}) verified."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
