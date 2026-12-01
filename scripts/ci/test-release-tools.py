#!/usr/bin/env python3
"""Deterministic verification tests for S7 release traceability, release.sh, and Codemagic PR comments."""

from __future__ import annotations

import json
import os
import re
import shutil
import stat
import subprocess
import tempfile
from datetime import datetime, timezone
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
WORKFLOW_PATH = REPO_ROOT / ".github/workflows/testflight-upload.yml"
RELEASE_SH = REPO_ROOT / "scripts/release.sh"
CM_COMMENT_SH = REPO_ROOT / "scripts/ci/cm_pr_failure_comment.sh"
RUNBOOK_MD = REPO_ROOT / "ios/QA_DEVICE_RUNBOOK.md"
GITHUB_STANDARD_MD = REPO_ROOT / "ios/GITHUB_STANDARD.md"


def test_workflow_contract() -> None:
    text = WORKFLOW_PATH.read_text(encoding="utf-8")

    # Top-level permissions must remain least-privilege contents: read
    assert re.search(r"^permissions:\n\s+contents:\s*read\b", text, re.M), (
        "Top-level workflow permissions must remain 'contents: read'"
    )
    # Job-level permissions must grant contents: write strictly to archive-and-upload
    assert re.search(r"^\s{2}archive-and-upload:\n(?:.*\n)*?\s{4}permissions:\n\s{6}contents:\s*write\b", text, re.M), (
        "Job 'archive-and-upload' must set job-level 'permissions: contents: write'"
    )
    # Manual workflow_dispatch only (no push trigger)
    on_block = text.split("\npermissions:", 1)[0]
    assert "\n  push:" not in on_block and "\n  pull_request:" not in on_block, (
        "testflight-upload.yml must remain manual workflow_dispatch-only (ADR-035)"
    )
    assert re.search(r"^\s+release_tag:\s*$", text, re.M), (
        "workflow_dispatch inputs must include 'release_tag' for v* tag builds"
    )
    # App Manager least privilege (D5)
    assert "Admin App Store Connect API Key" not in text, "Stale 'Admin' API key wording still in workflow"
    assert "App Manager App Store Connect API Key" in text, "Expected 'App Manager' API key wording in workflow"
    # Annotated build/<N> tag traceability & collision check
    assert 'refs/tags/build/${BUILD_NUM}' in text and 'TAG_NAME="build/${BUILD_NUMBER}"' in text, (
        "Missing build/<N> tag collision check or TAG_NAME"
    )
    assert 'refs/tags/${TAG_NAME}' in text and 'git tag -a "$TAG_NAME" "$BUILT_SHA"' in text, (
        "Missing annotated build/<N> tag creation/push on BUILT_SHA"
    )
    assert "if: success()" in text, "build/<N> tag creation/push must only run on upload success()"
    assert "BUILT_SHA" in text and "BUILD_TAG" in text, "Step summary must record BUILT_SHA and BUILD_TAG"

    # Validate embedded python3 heredocs compile cleanly
    import ast, textwrap
    for match in re.finditer(r"<<'PY'\n(.*?)\n\s+PY\b", text, re.S):
        ast.parse(textwrap.dedent(match.group(1)))


def test_docs_contract() -> None:
    runbook = RUNBOOK_MD.read_text(encoding="utf-8")
    sec_13 = runbook.split("### 1.3", 1)[1].split("### 1.4", 1)[0]
    assert "App Manager" in sec_13, "QA_DEVICE_RUNBOOK.md §1.3 must specify App Manager API key"
    assert "Admin API Key" not in sec_13 and "Access: **`Admin`**" not in sec_13, (
        "QA_DEVICE_RUNBOOK.md §1.3 still instructs creating an Admin key"
    )
    assert "revoke" in sec_13.lower(), "QA_DEVICE_RUNBOOK.md §1.3 should remind founder to revoke older Admin key"

    std = GITHUB_STANDARD_MD.read_text(encoding="utf-8")
    assert "v1.0.0-beta.N" in std and "build/<N>" in std, (
        "ios/GITHUB_STANDARD.md must document v1.0.0-beta.N -> TestFlight -> build/<N>"
    )
    assert "--cut-changelog" in std and "[Unreleased]" in std, (
        "ios/GITHUB_STANDARD.md must document cutting [Unreleased] via release.sh"
    )


def _init_temp_release_repo(root: Path) -> None:
    (root / "ios").mkdir(parents=True)
    (root / "scripts").mkdir(parents=True)
    shutil.copy2(RELEASE_SH, root / "scripts/release.sh")
    os.chmod(root / "scripts/release.sh", 0o755)
    shutil.copy2(REPO_ROOT / "scripts/check-docs-drift.py", root / "scripts/check-docs-drift.py")

    (root / "scripts/check.sh").write_text("#!/usr/bin/env bash\nexit 0\n", encoding="utf-8")
    os.chmod(root / "scripts/check.sh", 0o755)

    (root / "ios/project.yml").write_text('name: LittleRhythm\nsettings:\n  base:\n    MARKETING_VERSION: "1.0.0"\n', encoding="utf-8")
    (root / "ios/CHANGELOG.md").write_text(
        "# Changelog\n\n## [Unreleased]\n\n### Added\n- Calm bedside note.\n\n## [2.0.0] - 2026-11-22\n- Initial release.\n",
        encoding="utf-8",
    )

    subprocess.run(["git", "init", "-q"], cwd=root, check=True)
    subprocess.run(["git", "config", "user.name", "Test User"], cwd=root, check=True)
    subprocess.run(["git", "config", "user.email", "test@example.com"], cwd=root, check=True)
    subprocess.run(["git", "add", "."], cwd=root, check=True)
    subprocess.run(["git", "commit", "-q", "-m", "init"], cwd=root, check=True)


def test_release_sh_flow() -> None:
    with tempfile.TemporaryDirectory() as tmpdir:
        repo = Path(tmpdir)
        _init_temp_release_repo(repo)
        rel = str(repo / "scripts/release.sh")

        # 1. Tagging before cutting [Unreleased] must fail cleanly
        uncut = subprocess.run([rel, "v1.0.0-beta.1"], cwd=repo, text=True, capture_output=True)
        assert uncut.returncode != 0, "release.sh should reject tagging when ## [1.0.0-beta.1] is missing from CHANGELOG.md"
        assert "CHANGELOG" in uncut.stderr or "cut-changelog" in uncut.stderr, (
            f"Expected actionable changelog error, got: {uncut.stderr}"
        )

        # 2. --cut-changelog cuts [Unreleased] into dated beta section while keeping ## [Unreleased]
        cut = subprocess.run([rel, "--cut-changelog", "v1.0.0-beta.1"], cwd=repo, text=True, capture_output=True)
        assert cut.returncode == 0, f"--cut-changelog failed: {cut.stdout}\n{cut.stderr}"
        changelog = (repo / "ios/CHANGELOG.md").read_text(encoding="utf-8")
        today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
        assert "## [Unreleased]" in changelog, "Cut changelog must preserve '## [Unreleased]'"
        assert f"## [1.0.0-beta.1] - {today}" in changelog, f"Expected dated beta section, got:\n{changelog}"
        assert changelog.index("## [Unreleased]") < changelog.index(f"## [1.0.0-beta.1] - {today}"), (
            "## [Unreleased] must remain above the cut release section"
        )
        assert "- Calm bedside note." in changelog.split(f"## [1.0.0-beta.1] - {today}", 1)[1]

        # 3. Second --cut-changelog on empty [Unreleased] / existing version must fail
        cut2 = subprocess.run([rel, "--cut-changelog", "v1.0.0-beta.1"], cwd=repo, text=True, capture_output=True)
        assert cut2.returncode != 0, "Duplicate --cut-changelog should fail"

        # 4. Commit cut changelog, then release.sh creates annotated tag
        subprocess.run(["git", "add", "ios/CHANGELOG.md"], cwd=repo, check=True)
        subprocess.run(["git", "commit", "-q", "-m", "chore: cut 1.0.0-beta.1 changelog"], cwd=repo, check=True)
        tagged = subprocess.run([rel, "v1.0.0-beta.1"], cwd=repo, text=True, capture_output=True)
        assert tagged.returncode == 0, f"release.sh tagging failed: {tagged.stdout}\n{tagged.stderr}"
        obj_type = subprocess.check_output(["git", "cat-file", "-t", "v1.0.0-beta.1"], cwd=repo, text=True).strip()
        assert obj_type == "tag", f"Expected annotated tag object, got {obj_type}"


def _setup_curl_stub(bin_dir: Path, calls_log: Path, open_prs_json: str) -> None:
    curl_path = bin_dir / "curl"
    curl_path.write_text(
        f"""#!/usr/bin/env python3
import json, os, sys
from pathlib import Path

args = sys.argv[1:]
url = args[-1]
method = "GET"
data_file = None
write_out = None
for i, a in enumerate(args):
    if a == "-X" and i + 1 < len(args):
        method = args[i + 1]
    elif a == "-w" and i + 1 < len(args):
        write_out = args[i + 1]
    elif a.startswith("--data"):
        if "=" in a:
            data_file = a.split("=", 1)[1].lstrip("@")
        elif i + 1 < len(args):
            data_file = args[i + 1].lstrip("@")

payload = None
if data_file and Path(data_file).exists():
    payload = json.loads(Path(data_file).read_text(encoding="utf-8"))

with open({str(calls_log)!r}, "a", encoding="utf-8") as fh:
    fh.write(json.dumps({{"method": method, "url": url, "payload": payload}}) + "\\n")

if method == "GET" and "/pulls?" in url:
    sys.stdout.write({open_prs_json!r})
elif write_out == "%{{http_code}}":
    sys.stdout.write("201")
""",
        encoding="utf-8",
    )
    os.chmod(curl_path, os.stat(curl_path).st_mode | stat.S_IXUSR)


def test_cm_pr_comment_script() -> None:
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        bin_dir = tmp / "bin"
        bin_dir.mkdir()
        calls_log = tmp / "curl_calls.jsonl"
        _setup_curl_stub(bin_dir, calls_log, json.dumps([{"number": 321, "head": {"ref": "ci/s7-test"}}]))

        build_dir = tmp / "build"
        log_dir = build_dir / "qa-artifacts/ci-logs"
        log_dir.mkdir(parents=True)
        step_log = log_dir / "step.log"
        step_log.write_text("Compiling Foo.swift\nerror: missing symbol\n", encoding="utf-8")
        scope_file = tmp / "scope.env"
        scope_file.write_text("SKIP_IOS_CHECK=1\n", encoding="utf-8")

        base_env = os.environ.copy()
        base_env["PATH"] = f"{bin_dir}:{base_env['PATH']}"
        base_env["CM_BUILD_DIR"] = str(build_dir)
        base_env["CM_COMMIT"] = "1234567890abcdef"
        base_env["CM_BUILD_URL"] = "https://codemagic.io/app/123/build/456"
        base_env["LR_GITHUB_TOKEN"] = "tok_test"
        base_env["LR_PR_SCOPE_FILE"] = str(tmp / "nonexistent-scope.env")

        # Case 1: Failure with CM_PULL_REQUEST_NUMBER empty -> lookup by CM_BRANCH
        calls_log.unlink(missing_ok=True)
        (log_dir / "FAILED").write_text(f"Build Debug\n{step_log}\n65\n", encoding="utf-8")
        env1 = {**base_env, "CM_PULL_REQUEST_NUMBER": "", "CM_BRANCH": "ci/s7-test"}
        subprocess.run([str(CM_COMMENT_SH)], env=env1, check=True, capture_output=True)
        calls1 = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls1) == 2, f"Expected GET PR lookup + POST comment, got: {calls1}"
        assert calls1[0]["method"] == "GET" and "head=kljajic-luka%3Aci%2Fs7-test" in calls1[0]["url"], calls1[0]
        assert calls1[1]["method"] == "POST" and "/issues/321/comments" in calls1[1]["url"], calls1[1]
        assert "Build Debug" in calls1[1]["payload"]["body"] and "error: missing symbol" in calls1[1]["payload"]["body"]

        # Case 2: Success (!FAILED) with CM_PULL_REQUEST_NUMBER empty -> lookup by CM_BRANCH + 1-line comment
        calls_log.unlink(missing_ok=True)
        (log_dir / "FAILED").unlink()
        env2 = {**env1, "LR_PR_SCOPE_FILE": str(scope_file)}
        subprocess.run([str(CM_COMMENT_SH)], env=env2, check=True, capture_output=True)
        calls2 = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls2) == 2, f"Expected GET PR lookup + POST 1-line success comment, got: {calls2}"
        assert calls2[1]["method"] == "POST" and "/issues/321/comments" in calls2[1]["url"]
        body2 = calls2[1]["payload"]["body"]
        assert "\n" not in body2, f"Success comment must be strictly 1 line, got: {body2!r}"
        assert "passed" in body2.lower() and "fast-pass" in body2.lower() and "1234567" in body2, body2

        # Case 3: Success with explicit CM_PULL_REQUEST_NUMBER -> direct POST without GET
        calls_log.unlink(missing_ok=True)
        env3 = {**base_env, "CM_PULL_REQUEST_NUMBER": "88", "CM_BRANCH": "ci/s7-test"}
        subprocess.run([str(CM_COMMENT_SH)], env=env3, check=True, capture_output=True)
        calls3 = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls3) == 1 and calls3[0]["method"] == "POST" and "/issues/88/comments" in calls3[0]["url"]
        assert "\n" not in calls3[0]["payload"]["body"]

        # Case 4: Missing token -> quiet exit 0, zero API calls
        calls_log.unlink(missing_ok=True)
        env4 = {**base_env, "LR_GITHUB_TOKEN": "", "CM_PULL_REQUEST_NUMBER": "88"}
        subprocess.run([str(CM_COMMENT_SH)], env=env4, check=True, capture_output=True)
        assert not calls_log.exists(), "Should make zero API calls when LR_GITHUB_TOKEN is empty"

        # Case 5: No open PR found for CM_BRANCH -> quiet exit 0, zero POST calls
        _setup_curl_stub(bin_dir, calls_log, "[]")
        calls_log.unlink(missing_ok=True)
        subprocess.run([str(CM_COMMENT_SH)], env=env1, check=True, capture_output=True)
        calls5 = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls5) == 1 and calls5[0]["method"] == "GET", f"Expected only GET when no PR found, got: {calls5}"


def main() -> int:
    test_workflow_contract()
    test_docs_contract()
    test_release_sh_flow()
    test_cm_pr_comment_script()
    print("PASS [test-release-tools]: workflow traceability, release.sh, docs, and cm_pr_failure_comment.sh verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
