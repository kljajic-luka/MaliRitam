#!/usr/bin/env python3
"""Zero-cost documentation, governance, and quarantine drift checker for Mali Ritam.

Validates:
1. Required living documentation files exist and are non-empty.
2. ios/CHANGELOG.md contains a valid `## [Unreleased]` heading, and every file in ios/changelog.d/ can be folded into it.
3. Relative Markdown links in AGENTS.md, README.md, docs/PROJECT_STATE.md,
   docs/HANDOFF.md, and ios/ARCHITECTURE.md resolve to existing files.
4. AGENTS.md stays strictly under the 200-line context-rot threshold.
5. .agents/rules/*.md remain flat with valid snake_case frontmatter triggers (< 24 KB each).
6. No shared status doc comes back (Fast lane plan D3): docs/HANDOFF.md stays a short pointer without session entries,
   docs/TASK_BOARD.md stays gone, the PR template asks for a hand-off, and no live rule or skill names the old board or
   the old account lanes.
7. Every lesson in docs/LESSONS.md names the check that enforces it (the file and the name still exist), or says why
   there is none.
8. No agent rule or skill repeats a fact that a decision replaced (RETIRED_FACTS).
9. When `--base <sha>` is provided (e.g., in CI):
   - Fails if a PR types an entry into [Unreleased] of ios/CHANGELOG.md (it belongs in a new file in ios/changelog.d/).
   - Fails if any files inside quarantined `legacy-web/` were modified (unless pure rename from pre-quarantine commit).
   - Warns/fails if SQLite schema DDL changed without updating ios/DECISIONS.md or ios/ARCHITECTURE.md.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import changelog  # noqa: E402

LINK_RE = re.compile(r"\[[^\]]+\]\(([^)]+)\)")
VALID_TRIGGERS = {"always_on", "glob", "model_decision", "manual"}


def check_markdown_links(doc_path: Path, repo_root: Path) -> list[str]:
    errors: list[str] = []
    text = doc_path.read_text(encoding="utf-8")
    for match in LINK_RE.finditer(text):
        target = match.group(1).strip()
        if not target or target.startswith(("http://", "https://", "mailto:", "#", "file://")):
            continue
        clean_target = target.split("#", 1)[0].split("?", 1)[0]
        if not clean_target:
            continue
        resolved = (doc_path.parent / clean_target).resolve()
        if not resolved.exists():
            errors.append(
                f"Broken link in {doc_path.relative_to(repo_root)}: '{target}' (expected {resolved.relative_to(repo_root) if resolved.is_relative_to(repo_root) else resolved})"
            )
    return errors


def check_diff_invariants(repo_root: Path, base_sha: str) -> list[str]:
    errors: list[str] = []
    try:
        out = subprocess.check_output(
            # Three dots: what this branch changed since it left the base, never what the base gained since.
            ["git", "diff", "--name-status", f"{base_sha}...HEAD"],
            cwd=repo_root,
            text=True,
        )
    except subprocess.CalledProcessError:
        return errors

    changed_paths: list[str] = []
    for line in out.splitlines():
        if not line.strip():
            continue
        parts = line.split("\t")
        status = parts[0]
        if status.startswith("R"):
            # Pure git-mv rename into legacy-web/ during Phase 0 quarantine is allowed
            src, dst = parts[1], parts[2]
            changed_paths.append(dst)
            if src.startswith("legacy-web/") and dst.startswith("legacy-web/"):
                errors.append(f"Quarantined legacy-web/ file renamed/modified: {src} -> {dst}")
        else:
            path = parts[1]
            changed_paths.append(path)
            if path.startswith("legacy-web/"):
                errors.append(f"Quarantined legacy-web/ file modified: {path}")

    # Check if SQLite schema version/DDL changed without architecture/ADR update
    sqlite_files = [
        p
        for p in changed_paths
        if p.startswith("ios/LittleRhythmCore/Sources/RhythmStorage/SQLiteEventStore")
        and p.endswith(".swift")
    ]
    if sqlite_files:
        diff_text = subprocess.check_output(
            ["git", "diff", f"{base_sha}...HEAD", "--", *sqlite_files],
            cwd=repo_root,
            text=True,
        )
        schema_touch = re.search(
            r"^\+.*(?:currentSchemaVersion|CREATE TABLE|ALTER TABLE|PRAGMA user_version)",
            diff_text,
            re.MULTILINE,
        )
        if schema_touch and not (
            "ios/DECISIONS.md" in changed_paths or "ios/ARCHITECTURE.md" in changed_paths
        ):
            errors.append(
                "SQLite schema/migration changed in RhythmStorage/SQLiteEventStore*.swift without updating ios/DECISIONS.md or ios/ARCHITECTURE.md"
            )

    if changelog.CHANGELOG in changed_paths and (repo_root / changelog.CHANGELOG).exists():
        fork_point = subprocess.check_output(["git", "merge-base", base_sha, "HEAD"], cwd=repo_root, text=True).strip()
        before = subprocess.run(
            ["git", "show", f"{fork_point}:{changelog.CHANGELOG}"], cwd=repo_root, capture_output=True, text=True, check=False
        ).stdout
        typed = changelog.new_unreleased_lines(before, (repo_root / changelog.CHANGELOG).read_text(encoding="utf-8"))
        if typed:
            errors.append(
                f"{changelog.CHANGELOG} [Unreleased] was edited by hand ({typed[0][:60]!r}). Put the entry in a new file in "
                f"{changelog.FRAGMENTS}/ (see its README.md); `scripts/release.sh --cut-changelog` folds it in. "
                "Correcting a released section is fine."
            )

    return errors


AGENTS_MAX_LINES = 100
HANDOFF_MAX_LINES = 30
# A session log: a list item or heading that starts with a date, in any of the shapes the old file used.
HANDOFF_ENTRY_RE = re.compile(r"^\s*(?:[-*]|\d+\.|#+)\s*[*`_]*20\d\d-\d\d-\d\d", re.M)
RETIRED_TERMS_RE = re.compile(r"TASK_BOARD|\bAccounts? [ABC]\b|\bAccount: ?[ABC]\b|\b[Aa]ccount_lane\b")
LIVE_RULE_GLOBS = (
    "AGENTS.md", "CLAUDE.md", "README.md", ".github/*.md", ".agents/rules/*.md", ".agents/skills/**/*.md",
    "docs/HANDOFF.md", "docs/PROJECT_STATE.md", "docs/pilot/*.md", "design/README.md", "design/mascot/README.md",
    "ios/ARCHITECTURE.md", "ios/GITHUB_STANDARD.md", "ios/GLAVNI_KOMPAS.md", "ios/docs/README.md",
)
CAMEL_TRIGGER_RE = re.compile(r"^(?:alwaysOn|triggerMode|globsPattern)\s*:", re.M)


def validate_agents_budget(agents_path: Path, max_lines: int = AGENTS_MAX_LINES) -> list[str]:
    if not agents_path.exists():
        return []
    line_count = len(agents_path.read_text(encoding="utf-8").splitlines())
    if line_count > max_lines:
        return [f"{agents_path.name} is {line_count} lines (must stay <= {max_lines} lines)"]
    return []


def validate_agents_invariants(agents_path: Path) -> list[str]:
    """Prevent reintroduction of fixed governance drift in AGENTS.md."""
    if not agents_path.exists():
        return []
    text = agents_path.read_text(encoding="utf-8")
    errors: list[str] = []
    if "Nega i terapija" in text:
        errors.append(
            f"{agents_path.name} still references legacy 'Nega i terapija' copy (use 'Dnevna nega' with internal enum unchanged)"
        )
    if "isExcludedFromBackup = true" in text:
        errors.append(
            f"{agents_path.name} still states primary DB 'isExcludedFromBackup = true' (superseded by ADR-032 device backup inclusion)"
        )
    return errors


LESSON_RE = re.compile(r"- 20\d\d-\d\d-\d\d: .+ → .+ \[check: (?:`([^`:]+)::([^`]+)`(?:, [^\]]+)?|none, [^\]]+)\]")


def validate_lessons(repo_root: Path) -> list[str]:
    """A lesson only helps when something stops the mistake, so each one says what does."""
    errors: list[str] = []
    text = re.sub(r"<!--.*?-->", lambda m: "\n" * m.group(0).count("\n"), (repo_root / "docs/LESSONS.md").read_text(encoding="utf-8"), flags=re.S)
    started = False
    for number, line in enumerate(text.splitlines(), 1):
        started = started or line.startswith("- ")
        if not line.strip() or not (started or re.match(r"\s*[-*+] ", line)):
            continue  # the heading and the intro above the first lesson
        lesson = LESSON_RE.fullmatch(line)
        if not lesson:
            errors.append(
                f"docs/LESSONS.md:{number} must read `- YYYY-MM-DD: <mistake> → <rule> [check: `path::name`]`, "
                "or end with `[check: none, <why>]` (see .agents/skills/correct/SKILL.md)"
            )
        elif lesson.group(1):
            path = repo_root / lesson.group(1)
            if not path.is_file() or not re.search(rf"\b{re.escape(lesson.group(2))}\b", path.read_text(encoding="utf-8")):
                errors.append(f"docs/LESSONS.md:{number} names a check that is gone: {lesson.group(1)}::{lesson.group(2)}")
    return errors


# What a rule file still said after a decision changed it, and what holds now.
RETIRED_FACTS = {
    "Nega i terapija": "the section is called `Dnevna nega`",
    "isExcludedFromBackup = true": "the primary database is in device backup since ADR-032",
}


def validate_retired_facts(repo_root: Path) -> list[str]:
    return [
        f"{path.relative_to(repo_root)} still says '{fact}': {now}"
        for path in sorted((repo_root / ".agents").rglob("*.md"))
        for fact, now in RETIRED_FACTS.items()
        if fact in path.read_text(encoding="utf-8")
    ]


def validate_changelog_unreleased(changelog_path: Path) -> list[str]:
    if not changelog_path.exists():
        return []
    cl_text = changelog_path.read_text(encoding="utf-8")
    if "## [Unreleased]" not in cl_text:
        return ["ios/CHANGELOG.md is missing a '## [Unreleased]' heading"]
    unreleased_body = cl_text.split("## [Unreleased]", 1)[1].split("\n## [", 1)[0]
    if "3-step onboarding" in unreleased_body:
        return ["ios/CHANGELOG.md [Unreleased] still mentions '3-step onboarding' (onboarding is 2-step per PR #78)"]
    return []


def validate_no_shared_status_docs(repo_root: Path) -> list[str]:
    """Status that several PRs would have to edit lives in GitHub: the PR body, its labels and the PR list."""
    errors: list[str] = []
    if (repo_root / "docs/TASK_BOARD.md").exists():
        errors.append("docs/TASK_BOARD.md is back: the board is the open PR list with the labels lane:ui, lane:core, lane:ops")
    handoff = (repo_root / "docs/HANDOFF.md").read_text(encoding="utf-8")
    if len(handoff.splitlines()) > HANDOFF_MAX_LINES or HANDOFF_ENTRY_RE.search(handoff):
        errors.append(
            f"docs/HANDOFF.md is a pointer (<= {HANDOFF_MAX_LINES} lines, no dated entries): "
            "write the hand-off in the '## Handoff' section of the PR body"
        )
    if "](plans/" not in handoff:
        errors.append("docs/HANDOFF.md must link the active plan in docs/plans/")
    if not re.search(r"^## Handoff\b", (repo_root / ".github/PULL_REQUEST_TEMPLATE.md").read_text(encoding="utf-8"), re.M):
        errors.append(".github/PULL_REQUEST_TEMPLATE.md must keep its '## Handoff' section")
    for path in sorted({path for pattern in LIVE_RULE_GLOBS for path in repo_root.glob(pattern)}):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            term = RETIRED_TERMS_RE.search(line)
            if term:
                errors.append(f"{path.relative_to(repo_root)}:{number} still says '{term.group(0)}' (use lanes ui, core, ops)")
    return errors


def validate_rule_frontmatter(rule: Path, repo_root: Path) -> list[str]:
    errors: list[str] = []
    rel = rule.relative_to(repo_root) if rule.is_relative_to(repo_root) else rule
    raw = rule.read_bytes()
    if len(raw) >= 24_000:
        errors.append(f"{rel} exceeds Antigravity 24KB per-file limit ({len(raw)} bytes)")
    text = raw.decode("utf-8")
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        errors.append(f"{rel} is missing YAML frontmatter")
        return errors
    fm = m.group(1)
    if CAMEL_TRIGGER_RE.search(fm):
        errors.append(f"{rel} uses forbidden camelCase frontmatter key (use snake_case 'trigger:' / 'globs:')")
    tm = re.search(r"^trigger:\s*(\S+)\s*$", fm, re.M)
    dm = re.search(r"^description:\s*.+$", fm, re.M)
    if not tm or tm.group(1) not in VALID_TRIGGERS:
        errors.append(f"{rel} has invalid trigger (must be one of {sorted(VALID_TRIGGERS)})")
    elif tm.group(1) == "glob" and not re.search(r"^globs:\s*.+$", fm, re.M):
        errors.append(f"{rel} has trigger: glob without a non-empty 'globs:' field")
    if not dm:
        errors.append(f"{rel} is missing frontmatter description")
    return errors


def validate_skill_frontmatter(skill_md: Path, repo_root: Path) -> list[str]:
    errors: list[str] = []
    rel = skill_md.relative_to(repo_root) if skill_md.is_relative_to(repo_root) else skill_md
    text = skill_md.read_text(encoding="utf-8")
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        return [f"{rel} is missing YAML frontmatter"]
    fm = m.group(1)
    if not re.search(r"^name:\s*[a-z0-9][a-z0-9._-]*\s*$", fm, re.M):
        errors.append(f"{rel} is missing a valid frontmatter 'name:'")
    if not re.search(r"^description:\s*.+$", fm, re.M):
        errors.append(f"{rel} is missing a frontmatter 'description:'")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description="Check Mali Ritam documentation & governance drift.")
    parser.add_argument("--base", help="Optional git base SHA/ref for PR diff checks.")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[1]
    errors: list[str] = []

    required_docs = [
        "AGENTS.md",
        "CLAUDE.md",
        "README.md",
        "docs/PROJECT_STATE.md",
        "docs/HANDOFF.md",
        "docs/FOUNDER_DECISIONS.md",
        "docs/AUDIT_BASELINE.md",
        "docs/TECH_DEBT.md",
        "docs/LESSONS.md",
        "ios/GLAVNI_KOMPAS.md",
        "ios/ARCHITECTURE.md",
        "ios/DECISIONS.md",
        "ios/CHANGELOG.md",
        "ios/changelog.d/README.md",
        ".github/PULL_REQUEST_TEMPLATE.md",
    ]
    for rel in required_docs:
        p = repo_root / rel
        if not p.exists() or p.stat().st_size == 0:
            errors.append(f"Missing or empty required doc: {rel}")

    # AGENTS.md line cap (<= 100 lines) & invariant drift checks
    agents_path = repo_root / "AGENTS.md"
    errors.extend(validate_agents_budget(agents_path))
    errors.extend(validate_agents_invariants(agents_path))

    # Keep a Changelog Unreleased heading & drift check
    errors.extend(validate_changelog_unreleased(repo_root / "ios/CHANGELOG.md"))
    errors.extend(changelog.fragment_errors(repo_root))

    # Three lanes at once: no shared status doc (Fast lane plan D3)
    errors.extend(validate_no_shared_status_docs(repo_root))

    # Lessons name their check, and rules carry no replaced facts
    if (repo_root / "docs/LESSONS.md").exists():
        errors.extend(validate_lessons(repo_root))
    errors.extend(validate_retired_facts(repo_root))

    # Relative markdown link validation
    for rel in [
        "AGENTS.md",
        "README.md",
        "docs/PROJECT_STATE.md",
        "docs/HANDOFF.md",
        "docs/FOUNDER_DECISIONS.md",
        "ios/ARCHITECTURE.md",
        "ios/GLAVNI_KOMPAS.md",
        "ios/changelog.d/README.md",
        "design/README.md",
        "design/mascot/README.md",
        ".agents/skills/premium-ui/SKILL.md",
        ".agents/skills/brainstorm/SKILL.md",
        ".agents/skills/brainstorm/references/mali-ritam-overrides.md",
        ".agents/skills/brainstorm/references/builder-check-prompt.md",
    ]:
        p = repo_root / rel
        if p.exists():
            errors.extend(check_markdown_links(p, repo_root))

    # Antigravity flat .agents/rules/*.md validation
    rules_dir = repo_root / ".agents/rules"
    if not rules_dir.exists():
        errors.append("Missing .agents/rules directory")
    else:
        for child in rules_dir.iterdir():
            if child.is_dir():
                errors.append(f"Nested directory inside .agents/rules/ is ignored by Antigravity: {child.name}")
        for rule in sorted(rules_dir.glob("*.md")):
            errors.extend(validate_rule_frontmatter(rule, repo_root))

    # .agents/skills/*/SKILL.md frontmatter validation
    skills_dir = repo_root / ".agents/skills"
    if skills_dir.exists():
        for skill_md in sorted(skills_dir.glob("*/SKILL.md")):
            errors.extend(validate_skill_frontmatter(skill_md, repo_root))

    # .agents/hooks.json & .claude/settings.json validation
    hooks_path = repo_root / ".agents/hooks.json"
    if hooks_path.exists():
        try:
            json.loads(hooks_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            errors.append(f".agents/hooks.json invalid JSON: {exc}")
    else:
        errors.append("Missing .agents/hooks.json")

    claude_settings_path = repo_root / ".claude/settings.json"
    if claude_settings_path.exists():
        try:
            json.loads(claude_settings_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            errors.append(f".claude/settings.json invalid JSON: {exc}")
    else:
        errors.append("Missing .claude/settings.json")

    if args.base and args.base != "0000000000000000000000000000000000000000":
        errors.extend(check_diff_invariants(repo_root, args.base))

    if errors:
        for e in errors:
            print(f"DRIFT ERROR: {e}", file=sys.stderr)
        print(f"FAIL [check-docs-drift]: {len(errors)} drift issue(s) found.", file=sys.stderr)
        return 1

    print("PASS [check-docs-drift]: docs, links, CHANGELOG [Unreleased] & fragments, no shared status docs, lessons name their check, AGENTS.md <=100 & invariants, rules, skills & hooks valid.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
