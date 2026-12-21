#!/usr/bin/env python3
"""Changelog fragments: one small file per PR in ios/changelog.d/, folded into ios/CHANGELOG.md at a release.

  changelog.py preview           what the next release section will say (nothing is written)
  changelog.py cut VERSION DATE  move [Unreleased] and every fragment into `## [VERSION] - DATE`, delete the fragments

Agents call `cut` through `scripts/release.sh --cut-changelog`. `scripts/check-docs-drift.py` uses `fragment_errors`.
Nothing is written unless every fragment is valid, so a bad fragment can never be dropped from a release.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[1]
CHANGELOG = "ios/CHANGELOG.md"
FRAGMENTS = "ios/changelog.d"
SECTIONS = ("Added", "Changed", "Deprecated", "Removed", "Fixed", "Security")
NAME_RE = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*\.md")
MARKER = "## [Unreleased]"


def fragment_paths(root: Path) -> list[Path]:
    folder = root / FRAGMENTS
    return sorted(path for path in folder.iterdir() if path.name not in ("README.md", ".DS_Store")) if folder.is_dir() else []


def parse_sections(text: str, where: str) -> tuple[dict[str, list[str]], list[str]]:
    """({section: [bullet lines]}, errors). The same rule for a fragment and for the [Unreleased] body."""
    sections: dict[str, list[str]] = {}
    errors: list[str] = []
    current = None
    for number, line in enumerate(text.splitlines(), 1):
        heading = re.fullmatch(r"### (\w+)\s*", line)
        if not line.strip():
            continue
        if heading and heading.group(1) in SECTIONS:
            current = heading.group(1)
            sections.setdefault(current, [])
        elif re.match(r"- \S", line) and current:
            sections[current].append(line.rstrip())
        else:
            errors.append(
                f"{where} line {number}: expected '### {'|'.join(SECTIONS)}' or, below one, a one-line '- entry', got {line[:60]!r}"
            )
    errors += [f"{where}: '### {name}' has no entry" for name, bullets in sections.items() if not bullets]
    return sections, errors


def fragment_errors(root: Path) -> list[str]:
    errors: list[str] = []
    for path in fragment_paths(root):
        where = f"{FRAGMENTS}/{path.name}"
        if not path.is_file() or not NAME_RE.fullmatch(path.name):
            errors.append(f"{where}: name it after the branch, in lower case with dashes, ending in .md")
            continue
        sections, problems = parse_sections(path.read_text(encoding="utf-8"), where)
        errors += problems
        if not sections and not problems:
            errors.append(f"{where} is empty")
    return errors


def split_changelog(text: str) -> tuple[str, str, str]:
    """(everything before [Unreleased], its body, the released sections)."""
    marker = re.search(rf"^{re.escape(MARKER)}", text, re.M)
    if not marker:
        raise ValueError(f"{CHANGELOG} is missing '{MARKER}'.")
    before, after = text[: marker.start()], text[marker.end() :]
    released = re.search(r"^## \[", after, re.M)
    end = released.start() if released else len(after)
    return before, after[:end], after[end:]


def folded_unreleased(root: Path) -> str:
    """The [Unreleased] body with every fragment added, grouped by section in Keep a Changelog order."""
    errors = fragment_errors(root)
    body = split_changelog((root / CHANGELOG).read_text(encoding="utf-8"))[1]
    merged, problems = parse_sections(body, f"{CHANGELOG} [Unreleased]")
    errors += problems
    if errors:
        raise ValueError("\n".join(errors))
    for path in fragment_paths(root):
        for name, bullets in parse_sections(path.read_text(encoding="utf-8"), path.name)[0].items():
            merged.setdefault(name, []).extend(bullets)
    return "\n\n".join(f"### {name}\n\n" + "\n".join(merged[name]) for name in SECTIONS if name in merged)


def new_unreleased_lines(before: str, now: str) -> list[str]:
    """Entries typed into [Unreleased]. A cut empties it, and reverting a cut only brings back lines the file had."""
    known = set(before.splitlines())
    return [line for line in split_changelog(now)[1].splitlines() if line.startswith("- ") and line not in known]


def cut(root: Path, version: str, date: str) -> int:
    """Write the release section and delete the fragments. Returns how many fragments were folded."""
    path = root / CHANGELOG
    text = path.read_text(encoding="utf-8")
    if re.search(rf"^## \[{re.escape(version)}\]", text, re.M):
        raise ValueError(f"{CHANGELOG} already contains '## [{version}]'.")
    before, _, released = split_changelog(text)
    body = folded_unreleased(root)
    if not body:
        raise ValueError(f"nothing to cut: '{MARKER}' is empty and {FRAGMENTS}/ holds no entry.")
    path.write_text(f"{before}{MARKER}\n\n## [{version}] - {date}\n\n{body}\n" + (f"\n{released}" if released else ""), encoding="utf-8")
    fragments = fragment_paths(root)
    for fragment in fragments:
        fragment.unlink()
    return len(fragments)


def main(argv: list[str]) -> int:
    try:
        if argv == ["preview"]:
            print(folded_unreleased(REPO_ROOT) or "Nothing unreleased.")
        elif len(argv) == 3 and argv[0] == "cut":
            print(f"Folded {cut(REPO_ROOT, argv[1], argv[2])} changelog fragment(s) into '## [{argv[1]}]'.")
        else:
            print(__doc__, file=sys.stderr)
            return 2
    except ValueError as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
