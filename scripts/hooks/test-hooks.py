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
        # Claude Code payload format (tool_name + tool_input)
        ("claude deny legacy-web Read", json.dumps({"tool_name": "Read", "tool_input": {"file_path": "/repo/legacy-web/package.json"}}), "deny"),
        ("claude deny Bash git push --force", json.dumps({"tool_name": "Bash", "tool_input": {"command": "git push --force origin feat/x"}}), "deny"),
        ("claude allow Bash swift test", json.dumps({"tool_name": "Bash", "tool_input": {"command": "swift test --package-path ios/LittleRhythmCore"}}), "allow"),
        ("claude ask Edit sensitive project.yml", json.dumps({"tool_name": "Edit", "tool_input": {"file_path": "/repo/ios/project.yml"}}), "ask"),
        ("antigravity ask write_file Info.plist", json.dumps({"toolCall": {"name": "write_file", "args": {"Path": "/repo/ios/LittleRhythmApp/Info.plist"}}}), "ask"),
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

    # Opt-in lane freeze tests (env var, repo .git/ dir, worktree gitdir: file, traversal & symlink escape)
    freeze_tests = 0
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        repo = tmp / "repo"
        (repo / ".git").mkdir(parents=True)
        (repo / "ios/LittleRhythmCore/Sources").mkdir(parents=True)
        (repo / "ios/LittleRhythmCoreExtra").mkdir(parents=True)
        (repo / "ios/LittleRhythmApp/Views").mkdir(parents=True)

        core_file = repo / "ios/LittleRhythmCore/Sources/Sync.swift"
        sibling_prefix_file = repo / "ios/LittleRhythmCoreExtra/Sneaky.swift"
        app_file = repo / "ios/LittleRhythmApp/Views/HomeView.swift"
        app_file.write_text("struct HomeView {}\n", encoding="utf-8")

        base_env = {"MALI_RITAM_FREEZE_ROOT": str(repo), "MALI_RITAM_FREEZE_PATHS": ""}

        # 1. Env var freeze: inside allowed (including with repo cwd), outside/sibling/traversal denied, read allowed
        env_freeze = {**base_env, "MALI_RITAM_FREEZE_PATHS": "ios/LittleRhythmCore"}
        assert run_hook(GUARD, json.dumps({"toolCall": {"name": "edit_file", "args": {"Path": str(core_file), "cwd": str(repo)}}}), env_freeze)["decision"] == "allow"
        assert run_hook(GUARD, json.dumps({"tool_name": "Write", "tool_input": {"file_path": str(core_file)}}), env_freeze)["decision"] == "allow"
        assert run_hook(GUARD, json.dumps({"toolCall": {"name": "edit_file", "args": {"Path": str(app_file)}}}), env_freeze)["decision"] == "deny"
        assert run_hook(GUARD, json.dumps({"tool_name": "Edit", "tool_input": {"file_path": str(sibling_prefix_file)}}), env_freeze)["decision"] == "deny"
        assert run_hook(GUARD, json.dumps({"toolCall": {"name": "write_file", "args": {"Path": f"{repo}/ios/LittleRhythmCore/../LittleRhythmApp/Views/HomeView.swift"}}}), env_freeze)["decision"] == "deny"
        assert run_hook(GUARD, json.dumps({"toolCall": {"name": "view_file", "args": {"AbsolutePath": str(app_file)}}}), env_freeze)["decision"] == "allow"
        # Deny beats ask for sensitive config outside frozen prefix
        assert run_hook(GUARD, json.dumps({"tool_name": "Edit", "tool_input": {"file_path": str(repo / "ios/project.yml")}}), env_freeze)["decision"] == "deny"
        # Symlink inside frozen dir pointing outside -> denied
        escape_link = repo / "ios/LittleRhythmCore/Sources/escape.swift"
        escape_link.symlink_to(app_file)
        assert run_hook(GUARD, json.dumps({"toolCall": {"name": "edit_file", "args": {"Path": str(escape_link)}}}), env_freeze)["decision"] == "deny"
        # Invalid '..' entry in freeze config -> fail closed
        bad_freeze = {**base_env, "MALI_RITAM_FREEZE_PATHS": "../outside"}
        assert run_hook(GUARD, json.dumps({"toolCall": {"name": "edit_file", "args": {"Path": str(core_file)}}}), bad_freeze)["decision"] == "deny"
        freeze_tests += 9

        # 2. Normal repo .git/mali-ritam-lane-freeze file (with comments)
        (repo / ".git/mali-ritam-lane-freeze").write_text("# Lane 1\nios/LittleRhythmCore\n", encoding="utf-8")
        assert run_hook(GUARD, json.dumps({"toolCall": {"name": "write_file", "args": {"Path": str(core_file)}}}), base_env)["decision"] == "allow"
        assert run_hook(GUARD, json.dumps({"toolCall": {"name": "write_file", "args": {"Path": str(app_file)}}}), base_env)["decision"] == "deny"
        freeze_tests += 2

        # 3. Git worktree (.git file with gitdir: pointer)
        wt = tmp / "worktree-lane2"
        wt_gitdir = repo / ".git/worktrees/lane2"
        wt_gitdir.mkdir(parents=True)
        (wt / "ios/LittleRhythmApp/Views").mkdir(parents=True)
        (wt / "ios/LittleRhythmCore").mkdir(parents=True)
        (wt / ".git").write_text(f"gitdir: {wt_gitdir}\n", encoding="utf-8")
        (wt_gitdir / "mali-ritam-lane-freeze").write_text("ios/LittleRhythmApp/Views\n", encoding="utf-8")
        wt_env = {"MALI_RITAM_FREEZE_ROOT": str(wt), "MALI_RITAM_FREEZE_PATHS": ""}
        assert run_hook(GUARD, json.dumps({"tool_name": "Edit", "tool_input": {"file_path": str(wt / "ios/LittleRhythmApp/Views/HomeView.swift")}}), wt_env)["decision"] == "allow"
        assert run_hook(GUARD, json.dumps({"tool_name": "Edit", "tool_input": {"file_path": str(wt / "ios/LittleRhythmCore/Sync.swift")}}), wt_env)["decision"] == "deny"
        freeze_tests += 2

    return len(cases) + 2 + freeze_tests


def test_stop_hook() -> int:
    with tempfile.TemporaryDirectory() as tmpdir:
        state_file = str(Path(tmpdir) / "counts.json")
        base_env = {"MALI_RITAM_STOP_STATE_FILE": state_file}

        # 1. Clean working tree -> allow
        res = run_hook(STOP, json.dumps({"conversationId": "conv-clean"}), {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": ""})
        assert res["decision"] == "allow", f"Expected allow on clean tree, got {res}"

        # 2. iOS Swift changed without a hand-off in the PR body -> continue twice, then cap to allow on 3rd (snake_case id too)
        stale_env = {**base_env, "MALI_RITAM_TEST_CHANGED_FILES": "ios/LittleRhythmApp/Views/HomeView.swift\n", "MALI_RITAM_TEST_PR_BODY": ""}
        r1 = run_hook(STOP, json.dumps({"conversation_id": "conv-stale"}), stale_env)
        r2 = run_hook(STOP, json.dumps({"conversation_id": "conv-stale"}), stale_env)
        r3 = run_hook(STOP, json.dumps({"conversation_id": "conv-stale"}), stale_env)
        assert (r1["decision"], r2["decision"], r3["decision"]) == ("continue", "continue", "allow")

        # 3. A filled '## Handoff' section -> allow; the untouched template, an empty one or words elsewhere do not count
        template = (REPO_ROOT / ".github/PULL_REQUEST_TEMPLATE.md").read_text(encoding="utf-8")
        filled = "## Summary\r\nx\r\n## Handoff\r\n- **State:** abc1234 verified\r\n## Visual\r\n"
        for number, (body, expected) in enumerate([
            (filled, "allow"),
            ("## Handoff\nNothing open.", "allow"),
            (template, "continue"),
            ("## Handoff\n\n## Visual\nVerified in Day.", "continue"),
            ("## Summary\nThe Handoff is in chat.", "continue"),
        ]):
            res = run_hook(STOP, json.dumps({"conversationId": f"conv-body-{number}"}), {**stale_env, "MALI_RITAM_TEST_PR_BODY": body})
            assert res["decision"] == expected, f"PR body {number}: expected {expected}, got {res}"

        # 3b. A changed docs/HANDOFF.md no longer counts as a hand-off
        doc_env = {**stale_env, "MALI_RITAM_TEST_CHANGED_FILES": "ios/LittleRhythmApp/Views/HomeView.swift\ndocs/HANDOFF.md\n"}
        assert run_hook(STOP, json.dumps({"conversationId": "conv-doc"}), doc_env)["decision"] == "continue"

        # 3c. Asking GitHub: a branch without a PR nudges, a gh that fails for another reason never blocks the stop
        stub = Path(tmpdir) / "gh"
        live_env = {key: value for key, value in stale_env.items() if key != "MALI_RITAM_TEST_PR_BODY"}
        live_env["PATH"] = f"{tmpdir}:{os.environ['PATH']}"
        for name, script, expected in [
            ("no-pr", "echo 'no pull requests found for branch \"x\"' >&2; exit 1", "continue"),
            ("offline", "echo 'error connecting to api.github.com' >&2; exit 1", "allow"),
            ("written", "printf '## Handoff\\n- **State:** done\\n'", "allow"),
        ]:
            stub.write_text(f"#!/bin/sh\n{script}\n", encoding="utf-8")
            stub.chmod(0o755)
            res = run_hook(STOP, json.dumps({"conversationId": f"conv-gh-{name}"}), live_env)
            assert res["decision"] == expected, f"gh {name}: expected {expected}, got {res}"

        # 3d. The question to GitHub must end before the hook itself is killed
        source = Path(STOP).read_text(encoding="utf-8")
        gh_seconds = int(source.split("GH_TIMEOUT_SECONDS = ", 1)[1].split()[0])
        hook_seconds = json.loads((REPO_ROOT / ".claude/settings.json").read_text(encoding="utf-8"))["hooks"]["Stop"][0]["hooks"][0]["timeout"]
        assert gh_seconds <= hook_seconds - 3, f"gh may take {gh_seconds} s, the hook only has {hook_seconds} s"

        # 4. Error stop -> allow immediately without nudging
        assert run_hook(STOP, json.dumps({"conversationId": "conv-err", "stopReason": "error"}), stale_env)["decision"] == "allow"

        # 5. True LRU order: inserting 105 keys starting with 'z' then a new key '000-newest' keeps '000-newest'
        Path(state_file).write_text(json.dumps({f"z-old-{i:03d}": 1 for i in range(105)}), encoding="utf-8")
        assert run_hook(STOP, json.dumps({"conversationId": "000-newest"}), stale_env)["decision"] == "continue"
        persisted = json.loads(Path(state_file).read_text(encoding="utf-8"))
        assert "000-newest" in persisted and len(persisted) == 100

        # 6. Committed branch diff with clean working tree catches a missing hand-off
        assert run_hook(
            STOP,
            json.dumps({"conversationId": "conv-committed-stale"}),
            {**stale_env, "MALI_RITAM_TEST_CHANGED_FILES": "", "MALI_RITAM_TEST_COMMITTED_FILES": "ios/LittleRhythmApp/Views/FeedbackSheet.swift\n"},
        )["decision"] == "continue"
        assert run_hook(
            STOP,
            json.dumps({"conversationId": "conv-committed-synced"}),
            {**stale_env, "MALI_RITAM_TEST_PR_BODY": filled, "MALI_RITAM_TEST_CHANGED_FILES": "", "MALI_RITAM_TEST_COMMITTED_FILES": "ios/LittleRhythmApp/Views/FeedbackSheet.swift\n"},
        )["decision"] == "allow"

        # 7. Claude Code session_id payload triggers Stop nudge on stale iOS changes
        assert run_hook(STOP, json.dumps({"session_id": "claude-session-1"}), stale_env)["decision"] == "continue"

    return 17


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

    # 1. Apple 5.1.3(ii) CloudKit (allowed in ios/LittleRhythmApp/Sync/ only) / NSUbiquitousKeyValueStore sensor
    assert lint_copy.check_cloudkit_v1_source("import CloudKit\n", "ios/Foo.swift")
    assert lint_copy.check_cloudkit_v1_source("import CloudKit\n", "ios/LittleRhythmWidgets/Widget.swift")
    assert not lint_copy.check_cloudkit_v1_source(
        "import CloudKit\n", "ios/LittleRhythmApp/Sync/ZajednoAdapter.swift"
    )
    assert lint_copy.check_cloudkit_v1_source("let s = NSUbiquitousKeyValueStore.default\n", "ios/Foo.swift")
    assert lint_copy.check_cloudkit_v1_source(
        "let s = NSUbiquitousKeyValueStore.default\n", "ios/LittleRhythmApp/Sync/ZajednoAdapter.swift"
    )
    assert not lint_copy.check_cloudkit_v1_source("// Future v1.1: import CloudKit\nstruct Foo {}\n", "ios/Foo.swift")

    # 2. Anti-hollow-test sensor
    assert any("zero #expect/XCTAssert" in e for e in lint_copy.check_hollow_tests_source("@Test\nfunc hollow() { let x = 1 }\n", "ios/Tests/A.swift")[1])
    assert any("tautological" in e for e in lint_copy.check_hollow_tests_source("@Test\nfunc taut() { #expect(true) }\n", "ios/Tests/A.swift")[1])
    assert any("tautological" in e for e in lint_copy.check_hollow_tests_source("func testTaut() { XCTAssertTrue(true) }\n", "ios/Tests/A.swift")[1])
    assert any("empty catch" in e for e in lint_copy.check_hollow_tests_source("@Test\nfunc s() { do { try f() } catch {}\n#expect(1 == 1) }\n", "ios/Tests/A.swift")[1])
    assert not lint_copy.check_hollow_tests_source("func assertH(_ x: Int) { #expect(x > 0) }\n@Test\nfunc ok() { assertH(2) }\n", "ios/Tests/A.swift")[1]

    # 2b. Backup marks planted through Foundation in test code (lesson 2026-12-11)
    planted = "var vals = URLResourceValues()\nvals.isExcludedFromBackup = true\n"
    for test_path in ("ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/A.swift", "ios/LittleRhythmCore/Tools/CoreTestRunner/main.swift"):
        found = lint_copy.check_foundation_backup_mark_source(planted, test_path)
        assert len(found) == 1 and f"{test_path}:2:" in found[0], found
        for other in ("u.setResourceValues([.isExcludedFromBackupKey: true])\n", "vals.isExcludedFromBackup =\n    true\n",
                      "try nsURL.setResourceValue(true, forKey: .isExcludedFromBackupKey)\n"):
            assert lint_copy.check_foundation_backup_mark_source(other, test_path), other
        for allowed in ("#expect(v.isExcludedFromBackup == true)\n", "/// never `isExcludedFromBackup = true`\n", "v.isExcludedFromBackup = false\n"):
            assert not lint_copy.check_foundation_backup_mark_source(allowed, test_path), allowed
    assert not lint_copy.check_foundation_backup_mark_source(planted, "ios/LittleRhythmApp/State/AppStore.swift"), "app code may exclude its files"

    # 3. Context budget (AGENTS.md <= 100), invariant drift guards & YAML frontmatter trigger guard
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        for name, body, expect_err in [
            ("big.md", "\n".join(f"l{i}" for i in range(101)) + "\n", True),
            ("ok.md", "\n".join(f"l{i}" for i in range(100)) + "\n", False),
        ]:
            p = tmp / name
            p.write_text(body, encoding="utf-8")
            assert bool(docs_drift.validate_agents_budget(p)) is expect_err

        for name, body, expected_sub in [
            ("legacy_care.md", "Private Nega i terapija stays local.\n", "Nega i terapija"),
            ("legacy_excl.md", "Primary DB keeps isExcludedFromBackup = true.\n", "isExcludedFromBackup = true"),
            ("clean_agents.md", "Private Dnevna nega stays local; ADR-032 backup inclusion.\n", ""),
        ]:
            p = tmp / name
            p.write_text(body, encoding="utf-8")
            errs = docs_drift.validate_agents_invariants(p)
            if expected_sub:
                assert any(expected_sub in e for e in errs), f"Expected drift error '{expected_sub}', got {errs}"
            else:
                assert not errs, f"Unexpected invariant drift errors: {errs}"

        bad_cl = tmp / "CHANGELOG.md"
        bad_cl.write_text("## [Unreleased]\n- Hedgehog mascot and a 3-step onboarding.\n", encoding="utf-8")
        assert any("3-step onboarding" in e for e in docs_drift.validate_changelog_unreleased(bad_cl))
        good_cl = tmp / "CHANGELOG_OK.md"
        good_cl.write_text("## [Unreleased]\n- Hedgehog mascot and a 2-step onboarding.\n", encoding="utf-8")
        assert not docs_drift.validate_changelog_unreleased(good_cl)

        for name, fm, expect_err in [
            ("bad.md", "---\ntrigger: alwaysOn\ndescription: bad\n---\nBody\n", True),
            ("camel.md", "---\nalwaysOn: true\ntrigger: always_on\ndescription: bad\n---\nBody\n", True),
            ("glob_no.md", "---\ntrigger: glob\ndescription: missing\n---\nBody\n", True),
            ("glob_ok.md", "---\ntrigger: glob\nglobs: \"ios/**\"\ndescription: ok\n---\nBody\n", False),
        ]:
            p = tmp / name
            p.write_text(fm, encoding="utf-8")
            assert bool(docs_drift.validate_rule_frontmatter(p, tmp)) is expect_err

    # 4. ADR-024 optional category tint contrast sensor (absent skip, valid Day/Night v3, failing pairs)
    def make_theme(extra_day: str = "", extra_night: str = "") -> str:
        return (
            "public struct NurseryPalette {\n"
            "    public static let day = NurseryPalette(\n"
            "        background: Color(hex: 0xF7F4EF),\n"
            "        surface: Color(hex: 0xFCFBF8),\n"
            "        elevatedSurface: Color(hex: 0xEFEAE1),\n"
            "        primaryText: Color(hex: 0x212B2A),\n"
            "        secondaryText: Color(hex: 0x3B4D49),\n"
            "        accent: Color(hex: 0x216052),\n"
            "        warningAccent: Color(hex: 0x9E3B2B),\n"
            "        onAccentText: Color(hex: 0xFFFFFF),\n"
            "        chartDaySleep: Color(hex: 0x216052),\n"
            "        chartNightSleep: Color(hex: 0x3B505C),\n"
            "        chartFeedMarker: Color(hex: 0xA85832),\n"
            "        chartDiaperWet: Color(hex: 0x216052),\n"
            "        chartDiaperDirty: Color(hex: 0xA85832)"
            f"{extra_day}\n"
            "    )\n"
            "    public static let night = NurseryPalette(\n"
            "        background: Color(hex: 0x101413),\n"
            "        surface: Color(hex: 0x161B1A),\n"
            "        elevatedSurface: Color(hex: 0x1D2422),\n"
            "        primaryText: Color(hex: 0xE4E6E1),\n"
            "        secondaryText: Color(hex: 0xA3AEA7),\n"
            "        accent: Color(hex: 0x98D1BA),\n"
            "        warningAccent: Color(hex: 0xE08A79),\n"
            "        onAccentText: Color(hex: 0x101413),\n"
            "        chartDaySleep: Color(hex: 0x98D1BA),\n"
            "        chartNightSleep: Color(hex: 0x8BA9BC),\n"
            "        chartFeedMarker: Color(hex: 0xE29E78),\n"
            "        chartDiaperWet: Color(hex: 0x98D1BA),\n"
            "        chartDiaperDirty: Color(hex: 0xE29E78)"
            f"{extra_night}\n"
            "    )\n"
            "}\n"
        )

    with tempfile.TemporaryDirectory() as tmpdir:
        ios_tmp = Path(tmpdir) / "ios"
        design_dir = ios_tmp / "LittleRhythmApp/Design"
        design_dir.mkdir(parents=True)
        theme_file = design_dir / "NurseryTheme.swift"

        # 4a. Absent tint tokens -> skips tint checks silently and passes (36 base pairs)
        theme_file.write_text(make_theme(), encoding="utf-8")
        v_absent: list[str] = []
        checked_absent = lint_copy.check_palette_contrast(ios_tmp, v_absent)
        assert not v_absent and checked_absent == 36, f"Expected 36 clean pairs when tints absent, got {checked_absent}, {v_absent}"

        # 4b. Valid ADR-024 Day + Night v3 tint tokens -> checks all 54 pairs and passes
        valid_day = (
            ",\n        tintFeed: Color(hex: 0xF2E7E0),\n        tintFeedInk: Color(hex: 0x944926),"
            "\n        tintDiaper: Color(hex: 0xE2ECE7),\n        tintDiaperInk: Color(hex: 0x216052),"
            "\n        tintSleep: Color(hex: 0xE4E9EE),\n        tintSleepInk: Color(hex: 0x3B505C)"
        )
        valid_night = (
            ",\n        tintFeed: Color(hex: 0x2E2B25),\n        tintFeedInk: Color(hex: 0xE29E78),"
            "\n        tintDiaper: Color(hex: 0x26312D),\n        tintDiaperInk: Color(hex: 0x98D1BA),"
            "\n        tintSleep: Color(hex: 0x232B30),\n        tintSleepInk: Color(hex: 0x8BA9BC)"
        )
        theme_file.write_text(make_theme(valid_day, valid_night), encoding="utf-8")
        v_valid: list[str] = []
        checked_valid = lint_copy.check_palette_contrast(ios_tmp, v_valid)
        assert not v_valid and checked_valid == 54, f"Expected 54 clean pairs with valid tints, got {checked_valid}, {v_valid}"

        # 4c. Failing tint pairs (low primaryText/tintFeed, low tintFeedInk/tintFeed & surface) -> fails clearly
        bad_day = ",\n        tintFeed: Color(hex: 0x303030),\n        tintFeedInk: Color(hex: 0xD8D4CE)"
        theme_file.write_text(make_theme(bad_day, ""), encoding="utf-8")
        v_bad: list[str] = []
        lint_copy.check_palette_contrast(ios_tmp, v_bad)
        assert any("primaryText on tintFeed" in e for e in v_bad), f"Missing primaryText/tintFeed failure: {v_bad}"
        assert any("tintFeedInk on surface" in e for e in v_bad), f"Missing tintFeedInk/surface failure: {v_bad}"

        bad_ink_on_tint = ",\n        tintDiaper: Color(hex: 0xE2ECE7),\n        tintDiaperInk: Color(hex: 0xBFD1C8)"
        theme_file.write_text(make_theme(bad_ink_on_tint, ""), encoding="utf-8")
        v_bad_ink: list[str] = []
        lint_copy.check_palette_contrast(ios_tmp, v_bad_ink)
        assert any("tintDiaperInk on tintDiaper" in e for e in v_bad_ink), f"Missing tintDiaperInk/tintDiaper failure: {v_bad_ink}"

        # 4d. Incomplete tint pair (tintSleep without tintSleepInk) -> fails clearly
        half_pair = ",\n        tintSleep: Color(hex: 0xE4E9EE)"
        theme_file.write_text(make_theme(half_pair, ""), encoding="utf-8")
        v_half: list[str] = []
        lint_copy.check_palette_contrast(ios_tmp, v_half)
        assert any("incomplete category tint pair" in e for e in v_half), f"Missing incomplete tint pair failure: {v_half}"

        # 4e. ADR-031 retired #216052 botanical green in UI sources -> fails clearly; clean source passes
        theme_file.write_text(make_theme(), encoding="utf-8")
        v_retired: list[str] = []
        lint_copy.check_retired_ui_colors(ios_tmp, v_retired)
        assert any("retired #216052" in e for e in v_retired), f"Missing retired #216052 failure: {v_retired}"
        theme_file.write_text(make_theme().replace("0x216052", "0x5A3D6B"), encoding="utf-8")
        v_clean: list[str] = []
        lint_copy.check_retired_ui_colors(ios_tmp, v_clean)
        assert not v_clean, f"Unexpected retired-color failure on clean source: {v_clean}"

    # 5. .agents/hooks.json cross-platform command sensor (prevents shebang-dependent './' on Windows)
    hooks_data = json.loads((REPO_ROOT / ".agents/hooks.json").read_text(encoding="utf-8"))
    assert hooks_data, "Missing or empty .agents/hooks.json"
    for hook_name, hook_cfg in hooks_data.items():
        for ev in ("PreToolUse", "Stop"):
            for entry in hook_cfg.get(ev, []):
                for h in entry.get("hooks", []):
                    cmd = h.get("command", "")
                    assert not cmd.startswith("./"), f"Non-portable './' in {hook_name} command: {cmd}"
                    assert "python" in cmd, f"Missing portable python runner in {hook_name} command: {cmd}"

    # 6. Claude Code hook config (.claude/settings.json + CLAUDE.md) sensor
    claude_md = REPO_ROOT / "CLAUDE.md"
    assert claude_md.exists() and "AGENTS.md" in claude_md.read_text(encoding="utf-8"), "CLAUDE.md must reference AGENTS.md"
    claude_settings = json.loads((REPO_ROOT / ".claude/settings.json").read_text(encoding="utf-8"))
    claude_hooks = claude_settings.get("hooks", {})
    for ev, expected_script in (("PreToolUse", "scripts/hooks/guard-paths.py"), ("Stop", "scripts/hooks/stop-handoff.py")):
        entries = claude_hooks.get(ev, [])
        assert entries, f"Missing {ev} entries in .claude/settings.json"
        cmds = [h.get("command", "") for entry in entries for h in entry.get("hooks", [])]
        assert any(expected_script in cmd for cmd in cmds), f"Missing {expected_script} in .claude/settings.json {ev}"
        for cmd in cmds:
            assert not cmd.startswith("./"), f"Non-portable './' in .claude/settings.json {ev} command: {cmd}"
            assert "python" in cmd, f"Missing portable python runner in .claude/settings.json {ev} command: {cmd}"

    return 27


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
