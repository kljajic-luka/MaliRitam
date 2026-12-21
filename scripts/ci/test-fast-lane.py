#!/usr/bin/env python3
"""Tests for the autonomous merge permit: risk_tier.py, .github/risk-tiers.yml, main_watch.sh and their workflows."""

from __future__ import annotations

import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import risk_tier  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parents[2]
MAIN_WATCH_SH = REPO_ROOT / "scripts/ci/main_watch.sh"
RISK_YML = REPO_ROOT / ".github/workflows/risk-tier.yml"
WATCH_YML = REPO_ROOT / ".github/workflows/main-watch.yml"
CORE = "ios/LittleRhythmCore"
APP = "ios/LittleRhythmApp"
HEAD = "a" * 40
OLD = "b" * 40

# Every row of plan section 3, one line per path kind it names.
PLAN_ROWS = {
    "T0": [
        "docs/HANDOFF.md",
        "docs/design/sketch.png",
        "README.md",
        "ios/CHANGELOG.md",
        "site/index.html",
        "design/mascot/README.md",
    ],
    "T1": [
        f"{CORE}/Tests/LittleRhythmCoreTests/MascotLifeTests.swift",
        "ios/LittleRhythmUITests/FullAppTourUITests.swift",
        f"{APP}/Views/HomeView.swift",
        f"{APP}/Views/Home/HomeHeroCard.swift",
        f"{APP}/Design/Typography.swift",
        f"{APP}/Design/L10n+Feedback.swift",
        f"{APP}/Resources/Localizable.xcstrings",
        f"{APP}/Resources/Assets.xcassets/Mascot/Contents.json",
    ],
    "T2": [
        f"{CORE}/Sources/RhythmDomain/RhythmEngine.swift",
        f"{CORE}/Sources/RhythmContent/ScienceCatalog.swift",
        f"{CORE}/Sources/RhythmSharedBridge/LiveActivityPhase.swift",
        f"{APP}/State/AppStore.swift",
        f"{APP}/Intents/LedgerWidgetIntents.swift",
        f"{APP}/LiveActivity/SleepLiveActivityController.swift",
        "ios/LittleRhythmWidgets/LatestLedgerWidget.swift",
    ],
    "T3": [
        f"{CORE}/Sources/RhythmStorage/SQLiteEventStore.swift",
        f"{CORE}/Sources/RhythmStorage/SQLiteEventStore+Migrations.swift",
        f"{CORE}/Sources/RhythmBackup/BackupCrypto.swift",
        f"{APP}/Sync/ZajednoSyncCoordinator.swift",
        "ios/PrivacyInfo.xcprivacy",
        f"{APP}/Info.plist",
        "ios/LittleRhythmWidgets/Info.plist",
        "ios/Config/Release.xcconfig",
        "ios/project.yml",
        ".github/workflows/ios-ci.yml",
        ".github/PULL_REQUEST_TEMPLATE.md",
        "scripts/ci/mac_gate.sh",
        "scripts/hooks/guard-paths.py",
        "scripts/check.sh",
        "AGENTS.md",
        ".agents/rules/post-implementation-gate.md",
        ".github/risk-tiers.yml",
    ],
}

# Stop rule of session 02: storage, backup and privacy stay T3 even inside a folder with a lower tier.
SENSITIVE_IN_LOWER_FOLDERS = [
    f"{APP}/Views/BackupImportSheets.swift",
    f"{APP}/Views/Components/RootPrivacyShieldOverlay.swift",
    f"{APP}/State/AppStore+IntentSpool.swift",
    f"{APP}/State/AppStore+ZajednoSync.swift",
    f"{APP}/State/DatabaseLocator.swift",
    f"{APP}/Diagnostics/DiagnosticsManager.swift",
    f"{APP}/LittleRhythmApp.entitlements",
    f"{CORE}/Sources/RhythmDomain/EventRepository.swift",
    f"{CORE}/Sources/RhythmDomain/ZajednoAllowListMapper.swift",
    f"{CORE}/Sources/RhythmContent/CSVExporter.swift",
    f"{CORE}/Sources/RhythmSharedBridge/WidgetProjectionStore.swift",
    f"{CORE}/Tests/LittleRhythmCoreTests/SQLiteMigrationTests.swift",
    f"{CORE}/Tests/LittleRhythmCoreTests/Fixtures/FrozenV2BackupFixture.swift",
    "ios/PRIVACY_AND_APP_STORE_PACK.md",
    "site/privacy/index.html",
]


def test_plan_rows() -> None:
    policy = risk_tier.load_policy()
    for tier, paths in PLAN_ROWS.items():
        for path in paths:
            got, reason = risk_tier.classify_path(path, policy)
            assert got == tier, f"{path}: expected {tier}, got {got} ({reason})"
    for path in SENSITIVE_IN_LOWER_FOLDERS:
        got, reason = risk_tier.classify_path(path, policy)
        assert got == "T3", f"{path} must be T3, got {got} ({reason})"


def test_real_tree_keeps_sensitive_files_in_t3() -> None:
    """Runs over the files that exist today, so a new storage, backup or privacy file cannot slip below T3."""
    policy = risk_tier.load_policy()
    sensitive = re.compile(
        r"RhythmStorage/|RhythmBackup/|/Sync/|sqlite|migration|backup|privacy|spool|\.entitlements$|Info\.plist$|/Config/", re.I
    )
    tracked = subprocess.run(["git", "ls-files", "ios"], cwd=REPO_ROOT, check=True, capture_output=True, text=True).stdout
    low = [
        path
        for path in tracked.splitlines()
        if sensitive.search(path) and ".xcassets/" not in path and risk_tier.classify_path(path, policy)[0] != "T3"
    ]
    assert not low, f"Storage, backup or privacy paths below T3: {low}"


def test_mixed_and_unknown_diffs() -> None:
    policy = risk_tier.load_policy()
    doc, view, domain, store = (PLAN_ROWS[tier][0] for tier in ("T0", "T1", "T2", "T3"))
    for paths, expected in (
        ([doc], "T0"),
        ([doc, view], "T1"),
        ([doc, view, domain], "T2"),
        ([doc, view, domain, store], "T3"),
        ([store, doc], "T3"),
        ([doc, "brand-new-folder/file.txt"], "T3"),
        (["ios/LittleRhythmWatch/WatchApp.swift"], "T3"),
        (["docsX/readme.txt"], "T3"),
        ([], "T3"),
    ):
        got, _ = risk_tier.classify(paths, policy)
        assert got == expected, f"{paths}: expected {expected}, got {got}"


def test_policy_fails_closed() -> None:
    good = (REPO_ROOT / ".github/risk-tiers.yml").read_text(encoding="utf-8")
    assert risk_tier.parse_policy(good)["t3_needs_po_approval"] in (True, False)
    for broken in (
        "",
        good.replace("t3_needs_po_approval: ", "t3_needs_approval: "),
        good.replace("T3:\n", "T4:\n"),
        good + "\nextra: value\n",
        good.replace('  - "docs/**"', "  - docs/**"),
        good + '\nT0:\n  - "ios/**"\n',
    ):
        try:
            risk_tier.parse_policy(broken)
        except risk_tier.PolicyError:
            continue
        raise AssertionError(f"A broken policy was accepted: {broken[-60:]!r}")


def _comment(body: str, order: int = 1, who: str = "OWNER") -> dict:
    return {"id": order, "created_at": f"2026-12-21T10:00:{order:02d}Z", "author_association": who, "body": body}


def test_permits() -> None:
    policy = {"t3_needs_po_approval": True}
    open_switch = {"t3_needs_po_approval": False}
    approve = _comment(f"Reviewer verdict: APPROVE {HEAD}\n\nEvidence")
    notes = _comment(f"Reviewer verdict: APPROVE WITH MINOR NOTES {HEAD}\r\n\r\nEvidence")
    stale = _comment(f"Reviewer verdict: APPROVE {OLD}")
    reject_later = _comment(f"Reviewer verdict: REQUEST CHANGES {HEAD}", order=2)
    approved = {risk_tier.APPROVED_LABEL}
    cases = [
        ("T0 needs nothing", ("T0", set(), [], policy, 0), 0),
        ("T1 needs nothing here", ("T1", set(), [], policy, 0), 0),
        ("T2 without a verdict", ("T2", set(), [], policy, 0), 1),
        ("T2 with a verdict", ("T2", set(), [approve], policy, 0), 0),
        ("T2 with minor notes", ("T2", set(), [notes], policy, 0), 0),
        ("T2 with a stale verdict", ("T2", set(), [stale], policy, 0), 1),
        ("T2 short SHA", ("T2", set(), [_comment(f"Reviewer verdict: APPROVE {HEAD[:8]}")], policy, 0), 1),
        ("T2 quoted verdict", ("T2", set(), [_comment(f"> Reviewer verdict: APPROVE {HEAD}")], policy, 0), 1),
        ("T2 verdict by a stranger", ("T2", set(), [_comment(approve["body"], who="NONE")], policy, 0), 1),
        ("T2 changes requested later", ("T2", set(), [reject_later, approve], policy, 0), 1),
        ("T2 ignores po-approved", ("T2", approved, [], policy, 0), 1),
        ("T3 with nothing", ("T3", set(), [], policy, 0), 2),
        ("T3 with only the label", ("T3", approved, [], policy, 0), 1),
        ("T3 with only the verdict", ("T3", set(), [approve], policy, 0), 1),
        ("T3 with both", ("T3", approved, [approve], policy, 0), 0),
        ("T3 with the switch off", ("T3", set(), [approve], open_switch, 0), 0),
        ("Swift at the budget", ("T1", set(), [], policy, 450), 0),
        ("Swift above the budget", ("T1", set(), [], policy, 451), 1),
        ("Swift above with the label", ("T1", {risk_tier.SIZE_LABEL}, [], policy, 451), 0),
    ]
    for name, (tier, labels, comments, rules, net), expected in cases:
        problems = risk_tier.missing_permits(tier, labels, comments, HEAD, rules, net)
        assert len(problems) == expected, f"{name}: expected {expected} problem(s), got {problems}"
    assert OLD in risk_tier.missing_permits("T2", set(), [stale], HEAD, policy, 0)[0], "A stale verdict must be named"


def test_net_swift_lines() -> None:
    def entry(name: str, added: int, deleted: int, status: str = "modified") -> dict:
        return {"filename": name, "status": status, "additions": added, "deletions": deleted}

    files = [
        entry("ios/A.swift", 300, 100),
        entry("ios/B.swift", 251, 0, "added"),
        entry("ios/Gone.swift", 0, 900, "removed"),
        entry("docs/long.md", 5000, 0),
        entry("legacy-web/x.swift", 70, 0),
    ]
    assert risk_tier.net_swift_lines(files) == 451
    assert risk_tier.net_swift_lines([entry("ios/A.swift", 1, 50)]) == 0


def _env(**extra: str) -> dict[str, str]:
    return {**{k: v for k, v in os.environ.items() if not k.startswith(("GIT_", "GITHUB_"))}, **extra}


def _sh(repo: Path, *args: str, env: dict[str, str] | None = None) -> str:
    return subprocess.run(args, cwd=repo, env=env or _env(), check=True, capture_output=True, text=True).stdout.strip()


def _commit(repo: Path, name: str, text: str, subject: str) -> str:
    (repo / name).parent.mkdir(parents=True, exist_ok=True)
    (repo / name).write_text(text, encoding="utf-8")
    _sh(repo, "git", "add", "-A")
    _sh(repo, "git", "-c", "user.name=T", "-c", "user.email=t@example.com", "commit", "-q", "-m", subject)
    return _sh(repo, "git", "rev-parse", "HEAD")


def test_budget_command() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        repo = Path(tmp)
        _sh(repo, "git", "init", "-q", "-b", "main")
        (repo / "scripts/ci").mkdir(parents=True)
        (repo / "scripts/ci/risk_tier.py").write_bytes((REPO_ROOT / "scripts/ci/risk_tier.py").read_bytes())
        base = _commit(repo, "ios/A.swift", "let a = 1\n", "base")
        _commit(repo, "ios/B.swift", "let b = 1\n" * 400, "work")
        stub = repo / "bin"
        stub.mkdir()
        (stub / "gh").write_text("#!/bin/sh\nexit 1\n", encoding="utf-8")
        (stub / "gh").chmod(0o755)
        env = _env(PATH=f"{stub}:{os.environ['PATH']}")
        run = lambda **more: subprocess.run(  # noqa: E731
            [sys.executable, "scripts/ci/risk_tier.py", "budget", "--base", base],
            cwd=repo, env={**env, **more}, capture_output=True, text=True,
        )
        assert run().returncode == 0, run().stderr
        (repo / "ios/New.swift").write_text("let c = 1\n" * 51, encoding="utf-8")
        over = run()
        assert over.returncode == 1 and "451" in over.stderr, f"451 net lines must fail: {over}"
        assert run(SIZE_EXCEPTION="1").returncode == 0
        (stub / "gh").write_text('#!/bin/sh\necho \'{"labels":[{"name":"size-exception"}]}\'\n', encoding="utf-8")
        assert run().returncode == 0, "The PR label must excuse the size"


GH_STUB = """#!/bin/sh
echo "$@" >> "$GH_LOG"
case "$1 $2" in
  "repo view") echo "owner/repo" ;;
  "pr list") cat "$GH_EXISTING" ;;
  "pr create")
    while [ $# -gt 0 ]; do [ "$1" = "--body-file" ] && cp "$2" "$GH_BODY"; shift; done
    echo "https://github.com/owner/repo/pull/999" ;;
esac
"""
# The stub gate is red when the checkout holds BROKEN, and red once per file in FLAKES.
GATE_STUB = """#!/bin/sh
if [ -f "$FLAKE_FILE" ]; then rm "$FLAKE_FILE"; echo "Core tests" >> "$MAC_GATE_FAILED_FILE"; exit 1; fi
if [ -f "$MAC_GATE_ROOT/BROKEN" ]; then
  echo "error: testBottle failed"; echo "Core tests" >> "$MAC_GATE_FAILED_FILE"; exit 1
fi
exit 0
"""


def test_main_watch() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        origin, repo, stub = root / "origin.git", root / "repo", root / "bin"
        _sh(root, "git", "init", "-q", "--bare", "-b", "main", str(origin))
        _sh(root, "git", "init", "-q", "-b", "main", str(repo))
        (repo / "scripts/ci").mkdir(parents=True)
        (repo / "scripts/ci/main_watch.sh").write_bytes(MAIN_WATCH_SH.read_bytes())
        (repo / "scripts/ci/main_watch.sh").chmod(0o755)
        stub.mkdir()
        for name, text in (("gh", GH_STUB), ("gate", GATE_STUB)):
            (stub / name).write_text(text, encoding="utf-8")
            (stub / name).chmod(0o755)
        existing, log, body, flake = root / "existing", root / "gh.log", root / "body.md", root / "flake"
        existing.write_text("", encoding="utf-8")
        env = _env(
            PATH=f"{stub}:{os.environ['PATH']}", WATCH_GATE=str(stub / "gate"), WATCH_RUN_URL="https://example.test/run/1",
            GH_LOG=str(log), GH_EXISTING=str(existing), GH_BODY=str(body), FLAKE_FILE=str(flake),
            GIT_AUTHOR_NAME="T", GIT_AUTHOR_EMAIL="t@example.com", GIT_COMMITTER_NAME="T", GIT_COMMITTER_EMAIL="t@example.com",
            GIT_CONFIG_COUNT="1", GIT_CONFIG_KEY_0=f"url.{origin}.insteadOf", GIT_CONFIG_VALUE_0="https://github.com/owner/repo.git",
        )

        def watch(before: str, after: str) -> tuple[int, str, str]:
            log.write_text("", encoding="utf-8")
            _sh(repo, "git", "checkout", "-q", after)
            done = subprocess.run(["bash", "scripts/ci/main_watch.sh", before, after], cwd=repo, env=env, capture_output=True, text=True)
            return done.returncode, done.stdout + done.stderr, log.read_text(encoding="utf-8")

        green = _commit(repo, "a.txt", "1\n", "feat: one (#1)")
        green2 = _commit(repo, "b.txt", "1\n", "feat: two (#2)")
        red = _commit(repo, "BROKEN", "x\n", "feat: breaks main (#3)")
        red2 = _commit(repo, "c.txt", "1\n", "docs: after the break (#4)")
        _sh(repo, "git", "push", "-q", str(origin), "main")

        code, out, calls = watch(green, green2)
        assert code == 0 and calls == "", f"A green merge must stay quiet: {out}"
        assert watch("0" * 40, green2)[0] == 0, "A missing before SHA falls back to the parent"

        flake.write_text("", encoding="utf-8")
        code, out, calls = watch(green, green2)
        assert code == 0 and "flaky" in out and "pr create" not in calls, f"A flake must not blame a merge: {out}"

        code, out, calls = watch(red, red2)
        assert code == 1 and "pr create" not in calls and "not the cause" in out, f"An already red main blames nobody: {out}"

        code, out, calls = watch(green2, red)
        assert code == 1 and "pr create" in calls and "/pull/999" in out, f"A breaking merge needs a revert PR: {out}"
        text = body.read_text(encoding="utf-8")
        for needle in (red, green2, "Core tests", "testBottle failed", "feat: breaks main (#3)", "https://example.test/run/1"):
            assert needle in text, f"The revert PR must name the cause, missing {needle!r}: {text}"
        branch = f"revert/{_sh(repo, 'git', 'rev-parse', '--short=8', red)}"
        files = _sh(origin, "git", "ls-tree", "--name-only", branch).splitlines()
        assert "BROKEN" not in files and "c.txt" in files, f"The branch must undo only the bad merge: {files}"

        existing.write_text("999\n", encoding="utf-8")
        code, out, calls = watch(green2, red)
        assert code == 1 and "pr create" not in calls, f"One revert PR per red merge: {out}"

        existing.write_text("", encoding="utf-8")
        _sh(repo, "git", "checkout", "-q", green2)
        bad_revert = _commit(repo, "BROKEN", "y\n", "revert: main is red after 1234abcd (#5)")
        code, out, calls = watch(green2, bad_revert)
        assert code == 1 and "pr create" not in calls, f"A red revert must not start a revert loop: {out}"


def test_workflow_contracts() -> None:
    risk = RISK_YML.read_text(encoding="utf-8")
    assert '    name: "Risk tier"\n' in risk, "The required check context must stay exactly 'Risk tier'"
    assert "\n    if:" not in risk, "Risk tier must have no job-level `if`: a skipped required check passes"
    assert "ref: ${{ github.event.repository.default_branch }}" in risk, "The policy must come from the default branch"
    for event in ("synchronize", "labeled", "unlabeled"):
        assert event in risk, f"Risk tier must run again on '{event}'"
    watch = WATCH_YML.read_text(encoding="utf-8")
    assert 'branches: ["main"]' in watch and "runs-on: [self-hosted, macOS, maliritam]" in watch
    assert "pull_request" not in watch, "Main watch holds the Mac user's gh login: it must never run for a PR"
    assert "concurrency:" not in watch, "Every merge is checked on its own, so none may be cancelled"


def main() -> int:
    test_plan_rows()
    test_real_tree_keeps_sensitive_files_in_t3()
    test_mixed_and_unknown_diffs()
    test_policy_fails_closed()
    test_permits()
    test_net_swift_lines()
    test_budget_command()
    test_main_watch()
    test_workflow_contracts()
    print("PASS [test-fast-lane]: risk tiers, permits, stale verdicts, Swift budget and main watch verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
