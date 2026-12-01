#!/usr/bin/env bash
# Safe SemVer release preparation & tagging script for Mali Ritam / Little Rhythm.
#
# Modes:
#   ./scripts/release.sh --cut-changelog v1.0.0-beta.1
#       Cuts `ios/CHANGELOG.md` `## [Unreleased]` into `## [1.0.0-beta.1] - YYYY-MM-DD`
#       (keeping `## [Unreleased]` above it per Keep a Changelog / check-docs-drift.py)
#       for commit & merge via a PR to `main`.
#
#   ./scripts/release.sh v1.0.0-beta.1
#       Validates clean git tree, SemVer tag format, ios/project.yml MARKETING_VERSION,
#       presence of `## [1.0.0-beta.1]` in ios/CHANGELOG.md, runs ./scripts/check.sh,
#       and creates an annotated local tag (never auto-pushes).
set -euo pipefail

usage() {
  echo "Usage:" >&2
  echo "  $0 --cut-changelog vX.Y.Z[-prerelease]" >&2
  echo "  $0 vX.Y.Z[-prerelease]" >&2
  exit 2
}

MODE="tag"
if [[ $# -eq 2 && "$1" == "--cut-changelog" ]]; then
  MODE="cut"
  TAG="$2"
elif [[ $# -eq 1 && "$1" != -* ]]; then
  TAG="$1"
else
  usage
fi

if ! [[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
  echo "ERROR: Tag '$TAG' does not match SemVer format vX.Y.Z[-prerelease]." >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

EXPECTED_VER="${TAG#v}"
EXPECTED_BASE="${EXPECTED_VER%%-*}"
PROJECT_VER="$(awk -F'"' '/MARKETING_VERSION:/ {print $2; exit}' ios/project.yml)"
if [[ "$PROJECT_VER" != "$EXPECTED_BASE" ]]; then
  echo "ERROR: ios/project.yml MARKETING_VERSION ($PROJECT_VER) != tag base version ($EXPECTED_BASE)." >&2
  exit 1
fi

if [[ "$MODE" == "cut" ]]; then
  if ! git diff --quiet -- ios/CHANGELOG.md 2>/dev/null; then
    echo "ERROR: ios/CHANGELOG.md has uncommitted edits. Commit or restore it before cutting." >&2
    exit 1
  fi

  TODAY_UTC="$(date -u +%Y-%m-%d)"
  python3 - "$REPO_ROOT/ios/CHANGELOG.md" "$EXPECTED_VER" "$TODAY_UTC" <<'PY'
import re
import sys
from pathlib import Path

changelog_path = Path(sys.argv[1])
version = sys.argv[2]
today = sys.argv[3]
text = changelog_path.read_text(encoding="utf-8")

if "## [Unreleased]" not in text:
    sys.exit("ERROR: ios/CHANGELOG.md is missing '## [Unreleased]'.")
if re.search(rf"^## \[{re.escape(version)}\]", text, re.M):
    sys.exit(f"ERROR: ios/CHANGELOG.md already contains '## [{version}]'.")

marker = "## [Unreleased]"
before, after = text.split(marker, 1)
next_section_match = re.search(r"\n(?=## \[)", after)
if next_section_match:
    unreleased_body = after[: next_section_match.start()].strip("\n")
    rest = after[next_section_match.start() :].lstrip("\n")
else:
    unreleased_body = after.strip("\n")
    rest = ""

if not unreleased_body.strip():
    sys.exit("ERROR: ios/CHANGELOG.md '## [Unreleased]' is empty; nothing to cut.")

updated = (
    before
    + "## [Unreleased]\n\n"
    + f"## [{version}] - {today}\n"
    + unreleased_body
    + ("\n\n" + rest if rest else "\n")
)
changelog_path.write_text(updated, encoding="utf-8")
PY

  if [[ -f scripts/check-docs-drift.py ]]; then
    if [[ -f AGENTS.md ]]; then
      python3 -B scripts/check-docs-drift.py >/dev/null
    else
      python3 -B -c 'import importlib.util, sys; from pathlib import Path
spec = importlib.util.spec_from_file_location("cdd", "scripts/check-docs-drift.py")
mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod)
errs = mod.validate_changelog_unreleased(Path("ios/CHANGELOG.md"))
if errs: sys.exit("\n".join(errs))'
    fi
  fi
  echo "PASS: Cut ios/CHANGELOG.md [Unreleased] -> [${EXPECTED_VER}] - ${TODAY_UTC} (kept ## [Unreleased] heading)."
  echo "Next step: review 'git diff ios/CHANGELOG.md', merge it via PR to 'main', then run '$0 $TAG' on clean 'main'."
  exit 0
fi

if [[ -n "$(git status --porcelain)" ]]; then
  echo "ERROR: Working tree is dirty. Commit or stash changes before tagging." >&2
  exit 1
fi

if ! grep -q '^## \[Unreleased\]' ios/CHANGELOG.md; then
  echo "ERROR: ios/CHANGELOG.md is missing '## [Unreleased]'." >&2
  exit 1
fi

if ! grep -qF "## [${EXPECTED_VER}]" ios/CHANGELOG.md; then
  echo "ERROR: ios/CHANGELOG.md does not contain a cut '## [${EXPECTED_VER}]' section." >&2
  echo "Run '$0 --cut-changelog ${TAG}' on a feature branch and merge to 'main' first." >&2
  exit 1
fi

if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null 2>&1; then
  echo "ERROR: Tag '$TAG' already exists locally." >&2
  exit 1
fi

if git remote get-url origin >/dev/null 2>&1; then
  if git ls-remote --exit-code --tags origin "refs/tags/$TAG" >/dev/null 2>&1; then
    echo "ERROR: Tag '$TAG' already exists on 'origin'." >&2
    exit 1
  fi
fi

echo "==> Running verification gate..."
./scripts/check.sh

if command -v git-cliff >/dev/null 2>&1; then
  echo "==> Previewing release notes (git-cliff --unreleased):"
  git-cliff --unreleased || true
fi

git tag -a "$TAG" -m "Release $TAG"
echo "PASS: Created annotated tag '$TAG' locally."
echo "Next steps:"
echo "  1. Review: git show $TAG"
echo "  2. Push:   git push origin $TAG"
echo "  3. Upload: GitHub Actions -> 'TestFlight Cloud Upload (Mac-Free iPad Pipeline)' (set release_tag=$TAG or select tag '$TAG')."
echo "             After upload succeeds, CI automatically creates & pushes annotated tag 'build/<N>' onto the exact built commit SHA."
