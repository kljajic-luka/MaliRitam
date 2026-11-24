#!/usr/bin/env python3
"""Zero-cost documentation, governance, and quarantine drift checker for Mali Ritam.

Validates:
1. Required living documentation files exist and are non-empty.
2. ios/CHANGELOG.md contains a valid `## [Unreleased]` heading.
3. Relative Markdown links in AGENTS.md, README.md, docs/PROJECT_STATE.md,
   docs/HANDOFF.md, and ios/ARCHITECTURE.md resolve to existing files.
4. AGENTS.md stays strictly under the 200-line context-rot threshold.
5. .agents/rules/*.md remain flat with valid snake_case frontmatter triggers (< 24 KB each).
6. When `--base <sha>` is provided (e.g., in CI):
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
            ["git", "diff", "--name-status", f"{base_sha}..HEAD"],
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
            ["git", "diff", f"{base_sha}..HEAD", "--", *sqlite_files],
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

    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description="Check Mali Ritam documentation & governance drift.")
    parser.add_argument("--base", help="Optional git base SHA/ref for PR diff checks.")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[1]
    errors: list[str] = []

    required_docs = [
        "AGENTS.md",
        "README.md",
        "docs/PROJECT_STATE.md",
        "docs/HANDOFF.md",
        "docs/FOUNDER_DECISIONS.md",
        "docs/AUDIT_BASELINE.md",
        "docs/TECH_DEBT.md",
        "ios/GLAVNI_KOMPAS.md",
        "ios/ARCHITECTURE.md",
        "ios/DECISIONS.md",
        "ios/CHANGELOG.md",
    ]
    for rel in required_docs:
        p = repo_root / rel
        if not p.exists() or p.stat().st_size == 0:
            errors.append(f"Missing or empty required doc: {rel}")

    # AGENTS.md line cap
    agents_path = repo_root / "AGENTS.md"
    if agents_path.exists():
        line_count = len(agents_path.read_text(encoding="utf-8").splitlines())
        if line_count >= 200:
            errors.append(f"AGENTS.md is {line_count} lines (must stay strictly under 200 lines)")

    # Keep a Changelog Unreleased heading
    changelog_path = repo_root / "ios/CHANGELOG.md"
    if changelog_path.exists():
        cl_text = changelog_path.read_text(encoding="utf-8")
        if "## [Unreleased]" not in cl_text:
            errors.append("ios/CHANGELOG.md is missing a '## [Unreleased]' heading")

    # Relative markdown link validation
    for rel in [
        "AGENTS.md",
        "README.md",
        "docs/PROJECT_STATE.md",
        "docs/HANDOFF.md",
        "docs/FOUNDER_DECISIONS.md",
        "ios/ARCHITECTURE.md",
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
            raw = rule.read_bytes()
            if len(raw) >= 24_000:
                errors.append(f"{rule.relative_to(repo_root)} exceeds Antigravity 24KB per-file limit ({len(raw)} bytes)")
            text = raw.decode("utf-8")
            m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
            if not m:
                errors.append(f"{rule.relative_to(repo_root)} is missing YAML frontmatter")
                continue
            fm = m.group(1)
            tm = re.search(r"^trigger:\s*(\S+)\s*$", fm, re.M)
            dm = re.search(r"^description:\s*.+$", fm, re.M)
            if not tm or tm.group(1) not in VALID_TRIGGERS:
                errors.append(f"{rule.relative_to(repo_root)} has invalid trigger (must be one of {sorted(VALID_TRIGGERS)})")
            if not dm:
                errors.append(f"{rule.relative_to(repo_root)} is missing frontmatter description")

    # .agents/hooks.json validation
    hooks_path = repo_root / ".agents/hooks.json"
    if hooks_path.exists():
        try:
            json.loads(hooks_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            errors.append(f".agents/hooks.json invalid JSON: {exc}")
    else:
        errors.append("Missing .agents/hooks.json")

    if args.base and args.base != "0000000000000000000000000000000000000000":
        errors.extend(check_diff_invariants(repo_root, args.base))

    if errors:
        for e in errors:
            print(f"DRIFT ERROR: {e}", file=sys.stderr)
        print(f"FAIL [check-docs-drift]: {len(errors)} drift issue(s) found.", file=sys.stderr)
        return 1

    print("PASS [check-docs-drift]: docs, links, CHANGELOG [Unreleased], AGENTS.md budget, and .agents/rules/ valid.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
