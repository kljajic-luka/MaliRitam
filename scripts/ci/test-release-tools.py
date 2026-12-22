#!/usr/bin/env python3
"""Deterministic verification tests for release traceability, release.sh, and Codemagic PR comments."""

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
CODEMAGIC_YML = REPO_ROOT / "codemagic.yaml"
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


IOS_CI_YML = REPO_ROOT / ".github/workflows/ios-ci.yml"
SIM_RECORDING_YML = REPO_ROOT / ".github/workflows/simulator-recording.yml"
MAIN_WATCH_YML = REPO_ROOT / ".github/workflows/main-watch.yml"
UI_PROOF_YML = REPO_ROOT / ".github/workflows/ui-proof.yml"
MAC_GATE_SH = REPO_ROOT / "scripts/ci/mac_gate.sh"


def test_xcode_pin_parity() -> None:
    """ADR-035 / ADR-038: every gate compiles with exactly the Xcode that ships to TestFlight."""
    xcode_app_re = re.compile(r"^\s+XCODE_APP:\s*/Applications/Xcode_([0-9.]+)\.app\s*$", re.M)
    pins: dict[str, set[str]] = {}
    for path in (WORKFLOW_PATH, IOS_CI_YML, SIM_RECORDING_YML):
        text = path.read_text(encoding="utf-8")
        found = set(xcode_app_re.findall(text))
        assert found, f"{path.name} must pin XCODE_APP=/Applications/Xcode_<version>.app"
        dev_dirs = set(re.findall(r"DEVELOPER_DIR:\s*/Applications/Xcode_([0-9.]+)\.app/Contents/Developer", text))
        assert dev_dirs == found, f"{path.name}: DEVELOPER_DIR {sorted(dev_dirs)} != XCODE_APP {sorted(found)}"
        assert "runs-on: xcode-27" in text, f"{path.name}: the release Xcode lives on GitHub's xcode-27 image"
        pins[path.name] = found
    # The self-hosted Mac has no fixed Xcode path: the workflows pin the version and mac_gate.sh enforces it.
    for path in (IOS_CI_YML, MAIN_WATCH_YML, UI_PROOF_YML):
        mac_pins = set(re.findall(r'^\s+XCODE_PIN:\s*"([0-9.]+)"\s*$', path.read_text(encoding="utf-8"), re.M))
        assert mac_pins, f"{path.name} must pin XCODE_PIN to a quoted Xcode version"
        pins[f"{path.name} (Mac runner)"] = mac_pins
    codemagic = CODEMAGIC_YML.read_text(encoding="utf-8")
    pinned = set(re.findall(r'^\s+xcode:\s*"([0-9.]+)"\s*$', codemagic, re.M))
    assert pinned, "codemagic.yaml must pin a quoted Xcode version for ios-pr-check / ios-screenshots"
    pins["codemagic.yaml"] = pinned
    versions = set().union(*pins.values())
    assert len(versions) == 1, f"Xcode pins drifted across CI (ADR-035): {pins}"


def test_mac_gate_contract() -> None:
    """Fast lane plan D1: the required macOS check runs on the self-hosted Mac and can never pass by being skipped."""
    text = IOS_CI_YML.read_text(encoding="utf-8")
    job = text.split("  mac-gate:\n", 1)[1].split("\n  ios-pr-verification:\n", 1)[0]
    assert '    name: "Mac gate"\n' in job, "The required check context must stay exactly 'Mac gate'"
    assert "\n    if:" not in job, "Mac gate must have no job-level `if`: a skipped required check passes"
    runs_on = re.search(r"^    runs-on: (.+)$", job, re.M)
    assert runs_on, "Mac gate must declare runs-on"
    for needle in ("ios_changed == 'true'", "head.repo.full_name == github.repository", '"self-hosted"', '"maliritam"', "'ubuntu-slim'"):
        assert needle in runs_on.group(1), f"Mac gate runs-on must keep: {needle}"
    assert "./scripts/ci/mac_gate.sh" in job, "Mac gate must run scripts/ci/mac_gate.sh"
    assert 'if [[ "$IOS_CHANGED" == "true" ]]; then' in job and "exit 1" in job, (
        "An iOS change that lands off the Mac (a fork) must fail, not pass"
    )
    gate = MAC_GATE_SH.read_text(encoding="utf-8")
    for needle in (
        '"$XCODE_ACTUAL" != "$XCODE_PIN"',
        "swift test --package-path ios/LittleRhythmCore --parallel",
        "./scripts/gen-xcodeproj.sh",
        "build_simulator Debug",
        "./ios/scripts/audit_copy_and_release.sh",
    ):
        assert needle in gate, f"mac_gate.sh must keep: {needle}"
    codemagic = CODEMAGIC_YML.read_text(encoding="utf-8")
    assert not re.search(r"^\s+triggering:", codemagic, re.M), (
        "Codemagic stays manual-only; the per-PR macOS gate is 'Mac gate'"
    )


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


def _clean_git_env() -> dict[str, str]:
    return {k: v for k, v in os.environ.items() if k not in ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR")}


def _init_temp_release_repo(root: Path) -> None:
    (root / "ios").mkdir(parents=True)
    (root / "scripts").mkdir(parents=True)
    shutil.copy2(RELEASE_SH, root / "scripts/release.sh")
    os.chmod(root / "scripts/release.sh", 0o755)
    for name in ("check-docs-drift.py", "changelog.py"):
        shutil.copy2(REPO_ROOT / "scripts" / name, root / "scripts" / name)

    (root / "scripts/check.sh").write_text("#!/usr/bin/env bash\nexit 0\n", encoding="utf-8")
    os.chmod(root / "scripts/check.sh", 0o755)

    (root / "ios/project.yml").write_text('name: LittleRhythm\nsettings:\n  base:\n    MARKETING_VERSION: "1.0.0"\n', encoding="utf-8")
    (root / "ios/CHANGELOG.md").write_text(
        "# Changelog\n\n## [Unreleased]\n\n### Added\n- Calm bedside note.\n\n## [2.0.0] - 2026-11-22\n- Initial release.\n",
        encoding="utf-8",
    )

    (root / "ios/changelog.d").mkdir()
    (root / "ios/changelog.d/README.md").write_text("How to add an entry.\n", encoding="utf-8")
    (root / "ios/changelog.d/night-peek.md").write_text("### Fixed\n- Night peek stays dim.\n\n### Added\n- Second note.\n", encoding="utf-8")
    (root / "ios/changelog.d/a-first.md").write_text("### Changed\n- Pads are taller.\n", encoding="utf-8")

    env = _clean_git_env()
    subprocess.run(["git", "init", "-q"], cwd=root, env=env, check=True)
    subprocess.run(["git", "config", "user.name", "Test User"], cwd=root, env=env, check=True)
    subprocess.run(["git", "config", "user.email", "test@example.com"], cwd=root, env=env, check=True)
    subprocess.run(["git", "add", "."], cwd=root, env=env, check=True)
    subprocess.run(["git", "commit", "-q", "-m", "init"], cwd=root, env=env, check=True)


def test_release_sh_flow() -> None:
    env = _clean_git_env()
    with tempfile.TemporaryDirectory() as tmpdir:
        repo = Path(tmpdir)
        _init_temp_release_repo(repo)
        rel = str(repo / "scripts/release.sh")

        # 1. Tagging before cutting [Unreleased] must fail cleanly
        uncut = subprocess.run([rel, "v1.0.0-beta.1"], cwd=repo, env=env, text=True, capture_output=True)
        assert uncut.returncode != 0, "release.sh should reject tagging when ## [1.0.0-beta.1] is missing from CHANGELOG.md"
        assert "CHANGELOG" in uncut.stderr or "cut-changelog" in uncut.stderr, (
            f"Expected actionable changelog error, got: {uncut.stderr}"
        )

        # 1b. A broken fragment stops the cut and nothing is written or deleted
        broken = repo / "ios/changelog.d/night-peek.md"
        good_text, before = broken.read_text(encoding="utf-8"), (repo / "ios/CHANGELOG.md").read_text(encoding="utf-8")
        broken.write_text("Night peek stays dim.\n", encoding="utf-8")
        subprocess.run(["git", "commit", "-qam", "broken"], cwd=repo, env=env, check=True)
        refused = subprocess.run([rel, "--cut-changelog", "v1.0.0-beta.1"], cwd=repo, env=env, text=True, capture_output=True)
        assert refused.returncode != 0 and "night-peek.md line 1" in refused.stderr, f"A broken fragment must stop the cut: {refused}"
        assert (repo / "ios/CHANGELOG.md").read_text(encoding="utf-8") == before and (repo / "ios/changelog.d/a-first.md").exists()
        broken.write_text(good_text, encoding="utf-8")
        dirty = subprocess.run([rel, "--cut-changelog", "v1.0.0-beta.1"], cwd=repo, env=env, text=True, capture_output=True)
        assert dirty.returncode != 0 and "uncommitted" in dirty.stderr, "An uncommitted fragment must stop the cut"
        subprocess.run(["git", "commit", "-qam", "fixed"], cwd=repo, env=env, check=True)

        # 2. --cut-changelog cuts [Unreleased] into dated beta section while keeping ## [Unreleased]
        cut = subprocess.run([rel, "--cut-changelog", "v1.0.0-beta.1"], cwd=repo, env=env, text=True, capture_output=True)
        assert cut.returncode == 0, f"--cut-changelog failed: {cut.stdout}\n{cut.stderr}"
        changelog = (repo / "ios/CHANGELOG.md").read_text(encoding="utf-8")
        today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
        assert "## [Unreleased]" in changelog, "Cut changelog must preserve '## [Unreleased]'"
        assert f"## [1.0.0-beta.1] - {today}" in changelog, f"Expected dated beta section, got:\n{changelog}"
        assert changelog.index("## [Unreleased]") < changelog.index(f"## [1.0.0-beta.1] - {today}"), (
            "## [Unreleased] must remain above the cut release section"
        )
        released = changelog.split(f"## [1.0.0-beta.1] - {today}", 1)[1].split("## [2.0.0]", 1)
        assert released[0] == (
            "\n\n### Added\n\n- Calm bedside note.\n- Second note.\n\n### Changed\n\n- Pads are taller.\n\n"
            "### Fixed\n\n- Night peek stays dim.\n\n"
        ), f"Every fragment must land in its section, once: {released[0]!r}"
        assert released[1] == " - 2026-11-22\n- Initial release.\n", "Released sections must stay untouched"
        assert sorted(p.name for p in (repo / "ios/changelog.d").iterdir()) == ["README.md"], "Folded fragments must be deleted"

        # 3. Second --cut-changelog on empty [Unreleased] / existing version must fail
        cut2 = subprocess.run([rel, "--cut-changelog", "v1.0.0-beta.1"], cwd=repo, env=env, text=True, capture_output=True)
        assert cut2.returncode != 0, "Duplicate --cut-changelog should fail"

        # 4. Commit cut changelog, then release.sh creates annotated tag
        subprocess.run(["git", "add", "-A", "ios"], cwd=repo, env=env, check=True)
        subprocess.run(["git", "commit", "-q", "-m", "chore: cut 1.0.0-beta.1 changelog"], cwd=repo, env=env, check=True)
        late = repo / "ios/changelog.d/late.md"
        late.write_text("### Added\n- Late.\n", encoding="utf-8")
        subprocess.run(["git", "add", "-A"], cwd=repo, env=env, check=True)
        subprocess.run(["git", "commit", "-q", "-m", "late entry"], cwd=repo, env=env, check=True)
        early = subprocess.run([rel, "v1.0.0-beta.1"], cwd=repo, env=env, text=True, capture_output=True)
        assert early.returncode != 0 and "late.md" in early.stderr, f"A tag must not ship entries the cut did not see: {early}"
        subprocess.run(["git", "checkout", "-q", "HEAD~1"], cwd=repo, env=env, check=True)
        tagged = subprocess.run([rel, "v1.0.0-beta.1"], cwd=repo, env=env, text=True, capture_output=True)
        assert tagged.returncode == 0, f"release.sh tagging failed: {tagged.stdout}\n{tagged.stderr}"
        obj_type = subprocess.check_output(["git", "cat-file", "-t", "v1.0.0-beta.1"], cwd=repo, env=env, text=True).strip()
        assert obj_type == "tag", f"Expected annotated tag object, got {obj_type}"


def test_check_sh_empty_swift_bash32() -> None:
    """macOS Bash 3.2 set -u must not fail with CHANGED_SWIFT[@]: unbound variable on clean main."""
    env = _clean_git_env()
    check_sh_src = REPO_ROOT / "scripts/check.sh"
    with tempfile.TemporaryDirectory() as tmpdir:
        repo = Path(tmpdir) / "repo"
        bin_dir = Path(tmpdir) / "bin"
        bin_dir.mkdir(parents=True)
        swift_stub = bin_dir / "swift"
        swift_stub.write_text("#!/usr/bin/env bash\nexit 0\n", encoding="utf-8")
        os.chmod(swift_stub, 0o755)

        (repo / "ios/LittleRhythmCore").mkdir(parents=True)
        (repo / "scripts/hooks").mkdir(parents=True)
        (repo / "scripts/ci").mkdir(parents=True)
        shutil.copy2(check_sh_src, repo / "scripts/check.sh")
        os.chmod(repo / "scripts/check.sh", 0o755)
        shutil.copy2(RELEASE_SH, repo / "scripts/release.sh")
        os.chmod(repo / "scripts/release.sh", 0o755)
        (repo / ".gitignore").write_text("/.build/\n", encoding="utf-8")
        (repo / ".swift-format").write_text("{}\n", encoding="utf-8")
        (repo / "ios/project.yml").write_text(
            'name: LittleRhythm\nsettings:\n  base:\n    MARKETING_VERSION: "1.0.0"\n',
            encoding="utf-8",
        )
        (repo / "ios/CHANGELOG.md").write_text(
            "# Changelog\n\n## [Unreleased]\n\n## [1.0.0-beta.1] - 2026-12-07\n### Added\n- Ready.\n",
            encoding="utf-8",
        )
        for stub_rel in (
            "scripts/lint-copy.py",
            "scripts/check-docs-drift.py",
            "scripts/hooks/test-hooks.py",
            "scripts/ci/test-release-tools.py",
            "scripts/ci/test-fast-lane.py",
            "scripts/ci/test-lanes.py",
            "scripts/ci/test-ui-proof.py",
            "scripts/ci/test-flow-metrics.py",
            "scripts/ci/risk_tier.py",
            "scripts/check-site.py",
        ):
            stub = repo / stub_rel
            stub.write_text("#!/usr/bin/env python3\nimport sys\nsys.exit(0)\n", encoding="utf-8")
            os.chmod(stub, 0o755)

        subprocess.run(["git", "init", "-q"], cwd=repo, env=env, check=True)
        subprocess.run(["git", "config", "user.name", "Test User"], cwd=repo, env=env, check=True)
        subprocess.run(["git", "config", "user.email", "test@example.com"], cwd=repo, env=env, check=True)
        subprocess.run(["git", "add", "."], cwd=repo, env=env, check=True)
        subprocess.run(["git", "commit", "-q", "-m", "init"], cwd=repo, env=env, check=True)

        bash_bin = "/bin/bash" if Path("/bin/bash").exists() else "bash"
        run_env = {**env, "PATH": f"{bin_dir}:{env.get('PATH', '')}"}
        for args in ([], ["--quiet"], ["--base", "HEAD"]):
            res = subprocess.run(
                [bash_bin, str(repo / "scripts/check.sh"), *args],
                cwd=repo,
                env=run_env,
                text=True,
                capture_output=True,
            )
            assert res.returncode == 0, f"check.sh {args} failed with empty CHANGED_SWIFT:\n{res.stdout}\n{res.stderr}"

        rel_res = subprocess.run(
            [bash_bin, str(repo / "scripts/release.sh"), "v1.0.0-beta.1"],
            cwd=repo,
            env=run_env,
            text=True,
            capture_output=True,
        )
        assert rel_res.returncode == 0, f"release.sh failed with empty CHANGED_SWIFT:\n{rel_res.stdout}\n{rel_res.stderr}"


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


def test_codemagic_marker_contract() -> None:
    text = CODEMAGIC_YML.read_text(encoding="utf-8")
    ios_pr = text.split("  ios-pr-check:\n", 1)[1].split("  # Manual-only simulator", 1)[0]

    # Step 1 must clear stale FAILED/PASSED markers before running checks.
    step1 = ios_pr.split("      - name: Detect PR scope", 1)[1].split("      - name: Generate Xcode project", 1)[0]
    assert 'rm -f "${LR_CI_LOG_DIR}/FAILED" "${LR_CI_LOG_DIR}/PASSED"' in step1, (
        "Step 1 of ios-pr-check must clear stale FAILED/PASSED markers"
    )

    # Final step must write PASSED after audit_copy_and_release.sh and must not early-exit on fast-pass.
    last_step = ios_pr.split("      - name: Run Release build, CLI contract & copy/privacy audit", 1)[1].split(
        "    artifacts:", 1
    )[0]
    audit_pos = last_step.find("./ios/scripts/audit_copy_and_release.sh")
    passed_pos = last_step.find('> "${LR_CI_LOG_DIR}/PASSED"')
    assert audit_pos != -1 and passed_pos != -1, (
        "Final step of ios-pr-check must run audit_copy_and_release.sh and write ${LR_CI_LOG_DIR}/PASSED"
    )
    assert passed_pos > audit_pos, "PASSED marker must be written strictly after audit_copy_and_release.sh"
    assert "exit 0" not in last_step[:passed_pos], (
        "Final step must not early-exit before writing ${LR_CI_LOG_DIR}/PASSED (docs/site fast-pass needs PASSED too)"
    )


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

        # Case 2: Pre-step failure (no qa-artifacts/ci-logs dir, neither FAILED nor PASSED) -> "did not finish"
        # Reproduces PR #128 "Failed to merge with remote" at Fetching app sources.
        calls_log.unlink(missing_ok=True)
        empty_build_dir = tmp / "pre-step-failure-build"
        empty_build_dir.mkdir()
        env_pre = {**env1, "CM_BUILD_DIR": str(empty_build_dir)}
        res_pre = subprocess.run([str(CM_COMMENT_SH)], env=env_pre, check=True, text=True, capture_output=True)
        calls_pre = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls_pre) == 2, f"Expected GET PR lookup + POST incomplete comment, got: {calls_pre}"
        body_pre = calls_pre[1]["payload"]["body"]
        assert "\n" not in body_pre, f"Incomplete comment must be strictly 1 line, got: {body_pre!r}"
        assert "did not finish" in body_pre.lower(), f"Expected 'did not finish' wording, got: {body_pre!r}"
        assert "passed" not in body_pre.lower(), f"Pre-step failure must never say 'passed': {body_pre!r}"
        assert "1234567" in body_pre and "https://codemagic.io/app/123/build/456" in body_pre, body_pre
        assert "PR incomplete comment (#321)" in res_pre.stdout, res_pre.stdout

        # Case 3: Both FAILED and PASSED present -> FAILED always takes precedence
        calls_log.unlink(missing_ok=True)
        (log_dir / "FAILED").write_text(f"Audit Release\n{step_log}\n1\n", encoding="utf-8")
        (log_dir / "PASSED").write_text("1234567890abcdef\n", encoding="utf-8")
        subprocess.run([str(CM_COMMENT_SH)], env=env1, check=True, capture_output=True)
        calls_both = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls_both) == 2
        body_both = calls_both[1]["payload"]["body"]
        assert "Audit Release" in body_both and "failed" in body_both.lower(), body_both
        assert "ios-pr-check` passed" not in body_both.lower(), body_both

        # Case 4: Stale PASSED marker (mismatched commit SHA) -> "did not finish"
        calls_log.unlink(missing_ok=True)
        (log_dir / "FAILED").unlink()
        (log_dir / "PASSED").write_text("deadbeef00000000\n", encoding="utf-8")
        subprocess.run([str(CM_COMMENT_SH)], env=env1, check=True, capture_output=True)
        calls_stale = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls_stale) == 2
        body_stale = calls_stale[1]["payload"]["body"]
        assert "\n" not in body_stale
        assert "did not finish" in body_stale.lower() and "passed" not in body_stale.lower(), body_stale

        # Case 4b: Empty (0-byte) PASSED marker -> "did not finish"
        calls_log.unlink(missing_ok=True)
        (log_dir / "PASSED").write_text("", encoding="utf-8")
        subprocess.run([str(CM_COMMENT_SH)], env=env1, check=True, capture_output=True)
        calls_empty = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls_empty) == 2
        body_empty = calls_empty[1]["payload"]["body"]
        assert "did not finish" in body_empty.lower() and "passed" not in body_empty.lower(), body_empty

        # Case 4c: Generic "passed" marker when CM_COMMIT is set -> rejected as stale ("did not finish")
        calls_log.unlink(missing_ok=True)
        (log_dir / "PASSED").write_text("passed\n", encoding="utf-8")
        subprocess.run([str(CM_COMMENT_SH)], env=env1, check=True, capture_output=True)
        calls_generic = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls_generic) == 2
        body_generic = calls_generic[1]["payload"]["body"]
        assert "did not finish" in body_generic.lower() and "passed" not in body_generic.lower(), body_generic

        # Case 5: Valid PASSED + fast-pass (SKIP_IOS_CHECK=1) with CM_PULL_REQUEST_NUMBER empty -> 1-line pass comment
        calls_log.unlink(missing_ok=True)
        (log_dir / "PASSED").write_text("1234567890abcdef\n", encoding="utf-8")
        env2 = {**env1, "LR_PR_SCOPE_FILE": str(scope_file)}
        subprocess.run([str(CM_COMMENT_SH)], env=env2, check=True, capture_output=True)
        calls2 = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls2) == 2, f"Expected GET PR lookup + POST 1-line success comment, got: {calls2}"
        assert calls2[1]["method"] == "POST" and "/issues/321/comments" in calls2[1]["url"]
        body2 = calls2[1]["payload"]["body"]
        assert "\n" not in body2, f"Success comment must be strictly 1 line, got: {body2!r}"
        assert "passed" in body2.lower() and "fast-pass" in body2.lower() and "1234567" in body2, body2

        # Case 6: Valid PASSED + full run with explicit CM_PULL_REQUEST_NUMBER -> direct POST without GET
        calls_log.unlink(missing_ok=True)
        env3 = {**base_env, "CM_PULL_REQUEST_NUMBER": "88", "CM_BRANCH": "ci/s7-test"}
        subprocess.run([str(CM_COMMENT_SH)], env=env3, check=True, capture_output=True)
        calls3 = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls3) == 1 and calls3[0]["method"] == "POST" and "/issues/88/comments" in calls3[0]["url"]
        body3 = calls3[0]["payload"]["body"]
        assert "\n" not in body3 and "passed" in body3.lower() and "fast-pass" not in body3.lower(), body3

        # Case 7: Valid generic PASSED ("passed") with empty CM_COMMIT -> 1-line pass comment
        calls_log.unlink(missing_ok=True)
        (log_dir / "PASSED").write_text("passed\n", encoding="utf-8")
        env_nocommit = {**base_env, "CM_PULL_REQUEST_NUMBER": "88", "CM_COMMIT": ""}
        subprocess.run([str(CM_COMMENT_SH)], env=env_nocommit, check=True, capture_output=True)
        calls_nocommit = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls_nocommit) == 1
        assert "passed" in calls_nocommit[0]["payload"]["body"].lower(), calls_nocommit[0]

        # Case 8: Missing token -> quiet exit 0, zero API calls
        calls_log.unlink(missing_ok=True)
        env4 = {**base_env, "LR_GITHUB_TOKEN": "", "CM_PULL_REQUEST_NUMBER": "88"}
        subprocess.run([str(CM_COMMENT_SH)], env=env4, check=True, capture_output=True)
        assert not calls_log.exists(), "Should make zero API calls when LR_GITHUB_TOKEN is empty"

        # Case 9: No open PR found for CM_BRANCH -> quiet exit 0, zero POST calls
        _setup_curl_stub(bin_dir, calls_log, "[]")
        calls_log.unlink(missing_ok=True)
        subprocess.run([str(CM_COMMENT_SH)], env=env1, check=True, capture_output=True)
        calls5 = [json.loads(line) for line in calls_log.read_text(encoding="utf-8").splitlines()]
        assert len(calls5) == 1 and calls5[0]["method"] == "GET", f"Expected only GET when no PR found, got: {calls5}"


FRAME_STRIPS_PY = REPO_ROOT / "scripts/ci/frame_strips.py"
MASCOT_MEMORY_PY = REPO_ROOT / "scripts/ci/check_mascot_memory.py"


def test_screenshots_recording_contract() -> None:
    """Audit v2: every ios-screenshots journey is recorded and turned into frame strips."""
    text = CODEMAGIC_YML.read_text(encoding="utf-8")
    shots = text.split("  ios-screenshots:\n", 1)[1].split("  # Manual-only probe", 1)[0]
    assert "triggering:" not in shots, "ios-screenshots must stay manual-only (ADR-035)"
    journeys = re.findall(r"^\s+run_journey (\S+) (\S+) ", shots, re.M)
    names = [name for name, _ in journeys]
    assert len(names) >= 9 and len(set(names)) == len(names), f"Expected >= 9 uniquely named journeys, got {names}"
    assert ("07-ax5-sr-day", "accessibility-extra-extra-extra-large") in journeys, "AX5 sr Day journey missing"
    assert ("08-ax5-en-night", "accessibility-extra-extra-extra-large") in journeys, "AX5 en Night journey missing"
    assert ("09-mascot-memory", "large") in journeys, "Mascot memory journey (09-mascot-memory) missing"
    assert "../scripts/ci/check_mascot_memory.py" in shots, "check_mascot_memory.py gate must run in ios-screenshots"
    assert "--budget-mb 12.0" in shots, "Mascot memory gate must enforce <= 12.0 MB budget (spec §7)"
    assert 'recordVideo --codec=h264 --force "$video"' in shots, "Each journey must start its own screen recording"
    assert "xcodebuild build-for-testing" in shots and "xcodebuild test-without-building" in shots, (
        "Build once, then run each journey with test-without-building"
    )
    assert "../scripts/ci/frame_strips.py --out qa-artifacts/strips" in shots, "Frame strips must run on the recordings"
    for glob in ("ios/qa-artifacts/motion/*.mp4", "ios/qa-artifacts/strips/*.png", "ios/qa-artifacts/logs/*.tsv"):
        assert f"- {glob}" in shots, f"Missing artifact glob {glob}"

    if not shutil.which("ffmpeg") or not shutil.which("ffprobe"):
        print("SKIP [frame strips run]: ffmpeg not installed in this environment.")
        return
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        video = work / "journey.mp4"
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "testsrc2=size=390x844:rate=30:duration=4",
             "-pix_fmt", "yuv420p", str(video)],
            check=True,
        )
        out = work / "strips"
        subprocess.run(["python3", str(FRAME_STRIPS_PY), "--out", str(out), str(video), str(work / "missing.mp4")],
                       check=True, capture_output=True)
        index = json.loads((out / "strips.json").read_text(encoding="utf-8"))
        assert len(index) == 1 and index[0]["video"] == "journey.mp4", index
        assert (out / "journey-overview.png").stat().st_size > 0, "Overview strip not written"
        assert len(index[0]["overview_times_s"]) == 12, index[0]


def test_mascot_memory_checker() -> None:
    """Audit v2 row 8: check_mascot_memory.py enforces animated - reduce_motion <= 12.0 MB."""
    assert MASCOT_MEMORY_PY.is_file(), f"Missing {MASCOT_MEMORY_PY}"
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)

        # Case 1: xcresulttool JSON within 12 MB budget (prefers physical_peak over physical, converts kB -> MB)
        metrics_ok = tmp / "metrics_ok.json"
        report_ok = tmp / "report_ok.json"
        metrics_ok.write_text(
            json.dumps([
                {
                    "testIdentifier": "MascotMemoryUITests/testHomeAnimatedMascotMemory()",
                    "testRuns": [{
                        "metrics": [
                            {
                                "displayName": "Memory Peak Physical",
                                "identifier": "com.apple.dt.XCTMetric_Memory.physical_peak",
                                "measurements": [58368.0, 59904.0, 58880.0],  # peak = 58.5 MB
                                "unitOfMeasurement": "kB",
                            },
                            {
                                "displayName": "Memory Physical",
                                "identifier": "com.apple.dt.XCTMetric_Memory.physical",
                                "measurements": [45056.0, 46080.0, 45568.0],
                                "unitOfMeasurement": "kB",
                            },
                        ],
                    }],
                },
                {
                    "testIdentifier": "MascotMemoryUITests/testHomeReduceMotionBaselineMemory()",
                    "testRuns": [{
                        "metrics": [
                            {
                                "displayName": "Memory Peak Physical",
                                "identifier": "com.apple.dt.XCTMetric_Memory.physical_peak",
                                "measurements": [49152.0, 50176.0, 49664.0],  # peak = 49.0 MB
                                "unitOfMeasurement": "kB",
                            },
                        ],
                    }],
                },
            ]),
            encoding="utf-8",
        )
        res_ok = subprocess.run(
            ["python3", str(MASCOT_MEMORY_PY), "--metrics-json", str(metrics_ok),
             "--budget-mb", "12.0", "--report", str(report_ok)],
            text=True, capture_output=True,
        )
        assert res_ok.returncode == 0, f"Expected pass for 9.5 MB delta, got {res_ok.returncode}: {res_ok.stdout}\n{res_ok.stderr}"
        rep_ok = json.loads(report_ok.read_text(encoding="utf-8"))
        assert rep_ok["passed"] is True and rep_ok["source"] == "xcresulttool", rep_ok
        assert abs(rep_ok["animated_peak_mb"] - 58.5) < 0.01, rep_ok
        assert abs(rep_ok["reduce_motion_peak_mb"] - 49.0) < 0.01, rep_ok
        assert abs(rep_ok["delta_mb"] - 9.5) < 0.01, rep_ok

        # Case 2: xcresulttool JSON exceeding 12 MB budget -> exit 1
        metrics_fail = tmp / "metrics_fail.json"
        report_fail = tmp / "report_fail.json"
        metrics_fail.write_text(
            json.dumps([
                {
                    "testIdentifier": "MascotMemoryUITests/testHomeAnimatedMascotMemory()",
                    "testRuns": [{
                        "metrics": [{
                            "displayName": "Memory Peak Physical",
                            "identifier": "com.apple.dt.XCTMetric_Memory.physical_peak",
                            "measurements": [64.5, 65.0],
                            "unitOfMeasurement": "MB",
                        }],
                    }],
                },
                {
                    "testIdentifier": "MascotMemoryUITests/testHomeReduceMotionBaselineMemory()",
                    "testRuns": [{
                        "metrics": [{
                            "displayName": "Memory Peak Physical",
                            "identifier": "com.apple.dt.XCTMetric_Memory.physical_peak",
                            "measurements": [50.0, 49.5],
                            "unitOfMeasurement": "MB",
                        }],
                    }],
                },
            ]),
            encoding="utf-8",
        )
        res_fail = subprocess.run(
            ["python3", str(MASCOT_MEMORY_PY), "--metrics-json", str(metrics_fail),
             "--budget-mb", "12.0", "--report", str(report_fail)],
            text=True, capture_output=True,
        )
        assert res_fail.returncode == 1, f"Expected exit 1 for 15.0 MB delta, got {res_fail.returncode}: {res_fail.stderr}"
        rep_fail = json.loads(report_fail.read_text(encoding="utf-8"))
        assert rep_fail["passed"] is False and abs(rep_fail["delta_mb"] - 15.0) < 0.01, rep_fail

        # Case 3: xcodebuild log fallback when metrics JSON is empty
        empty_json = tmp / "empty.json"
        empty_json.write_text("", encoding="utf-8")
        xcode_log = tmp / "xcodebuild-09-mascot-memory.log"
        xcode_log.write_text(
            "Test Case '-[LittleRhythmUITests.MascotMemoryUITests testHomeAnimatedMascotMemory]' "
            "measured [Memory Peak Physical, kB] average: 54272.000, relative standard deviation: 0.1%, "
            "values: [54272.000, 55296.000, 54784.000], performanceMetricID:com.apple.dt.XCTMetric_Memory.physical_peak\n"
            "Test Case '-[LittleRhythmUITests.MascotMemoryUITests testHomeReduceMotionBaselineMemory]' "
            "measured [Memory Peak Physical, kB] average: 47104.000, relative standard deviation: 0.1%, "
            "values: [47104.000, 48128.000, 47616.000], performanceMetricID:com.apple.dt.XCTMetric_Memory.physical_peak\n",
            encoding="utf-8",
        )
        report_log = tmp / "report_log.json"
        res_log = subprocess.run(
            ["python3", str(MASCOT_MEMORY_PY), "--metrics-json", str(empty_json),
             "--log", str(xcode_log), "--budget-mb", "12.0", "--report", str(report_log)],
            text=True, capture_output=True,
        )
        assert res_log.returncode == 0, f"Expected log fallback pass for 7.0 MB delta: {res_log.stderr}"
        rep_log = json.loads(report_log.read_text(encoding="utf-8"))
        assert rep_log["passed"] is True and rep_log["source"] == "xcodebuild-log", rep_log
        assert abs(rep_log["delta_mb"] - 7.0) < 0.01, rep_log

        # Case 4: Missing measurements -> fail-closed exit 2 (never silently pass)
        res_missing = subprocess.run(
            ["python3", str(MASCOT_MEMORY_PY), "--metrics-json", str(empty_json), "--budget-mb", "12.0"],
            text=True, capture_output=True,
        )
        assert res_missing.returncode == 2, f"Expected exit 2 when metrics are missing, got {res_missing.returncode}"


def main() -> int:
    test_workflow_contract()
    test_xcode_pin_parity()
    test_mac_gate_contract()
    test_docs_contract()
    test_release_sh_flow()
    test_check_sh_empty_swift_bash32()
    test_codemagic_marker_contract()
    test_screenshots_recording_contract()
    test_mascot_memory_checker()
    test_cm_pr_comment_script()
    print("PASS [test-release-tools]: workflow traceability, release.sh, docs, codemagic markers, screenshot recordings, mascot memory gate, and cm_pr_failure_comment.sh verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
