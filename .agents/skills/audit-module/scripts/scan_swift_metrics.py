#!/usr/bin/env python3
"""Read-only structural scanner for Mali Ritam iOS Swift files.

Reports:
- Files exceeding 300 lines (soft cap) and 400 lines (hard cap)
- print(/debugPrint(/dump( calls in production sources
- Force unwraps (try!, as!, UUID(...)!)
- import SQLite3 locations
- Inline // swiftlint:disable directives
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

PRINT_RE = re.compile(r"\b(?:print|debugPrint|dump|_printChanges)\s*\(")
FORCE_RE = re.compile(r"\b(?:try!|as!)|\)\s*!(?!=)")
SQLITE_RE = re.compile(r"^\s*import\s+SQLite3\b", re.MULTILINE)
DISABLE_RE = re.compile(r"swiftlint:disable")


def main() -> int:
    repo_root = Path(__file__).resolve().parents[4]
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else (repo_root / "ios")
    if not target.is_absolute():
        target = repo_root / target

    swift_files = sorted(target.rglob("*.swift"))
    over_400: list[tuple[int, str]] = []
    between_301_400: list[tuple[int, str]] = []
    prints: list[str] = []
    forces: list[str] = []
    sqlite_imports: list[str] = []
    disables: list[str] = []
    total_loc = 0

    for path in swift_files:
        rel = str(path.relative_to(repo_root))
        lines = path.read_text(encoding="utf-8").splitlines()
        count = len(lines)
        total_loc += count

        if count > 400:
            over_400.append((count, rel))
        elif count > 300:
            between_301_400.append((count, rel))

        is_prod = "/Tests/" not in rel and "/Tools/" not in rel and "UITests" not in rel
        text = "\n".join(lines)
        if SQLITE_RE.search(text):
            sqlite_imports.append(rel)

        for idx, line in enumerate(lines, start=1):
            stripped = line.strip()
            if stripped.startswith("//"):
                if DISABLE_RE.search(stripped):
                    disables.append(f"{rel}:{idx}")
                continue
            if is_prod and PRINT_RE.search(line):
                prints.append(f"{rel}:{idx}: {stripped[:80]}")
            if is_prod and FORCE_RE.search(line):
                forces.append(f"{rel}:{idx}: {stripped[:80]}")

    over_400.sort(reverse=True)
    between_301_400.sort(reverse=True)

    print(f"Scanned {len(swift_files)} Swift files ({total_loc} total lines) under {target.relative_to(repo_root)}")
    print(f"\n>400 lines (hard cap, {len(over_400)} files):")
    for count, rel in over_400:
        print(f"  {count:5d}  {rel}")

    print(f"\n301-400 lines (soft cap, {len(between_301_400)} files):")
    for count, rel in between_301_400:
        print(f"  {count:5d}  {rel}")

    print(f"\nimport SQLite3 ({len(sqlite_imports)} files):")
    for rel in sqlite_imports:
        print(f"  {rel}")

    print(f"\nProduction print/debugPrint/dump calls ({len(prints)}):")
    for hit in prints:
        print(f"  {hit}")

    print(f"\nProduction force-unwrap / try! / as! hits ({len(forces)}):")
    for hit in forces:
        print(f"  {hit}")

    print(f"\nswiftlint:disable directives ({len(disables)}):")
    for hit in disables:
        print(f"  {hit}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
