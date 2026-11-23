#!/usr/bin/env bash
# Safe SemVer release tag preparation script for Mali Ritam / Little Rhythm.
# Validates clean git tree, SemVer tag format, ios/project.yml MARKETING_VERSION,
# runs ./scripts/check.sh, and creates an annotated local tag (never auto-pushes).
#
# Usage: ./scripts/release.sh v1.0.0-rc.1
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 vX.Y.Z[-prerelease]" >&2
  exit 2
fi

TAG="$1"
if ! [[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
  echo "ERROR: Tag '$TAG' does not match SemVer format vX.Y.Z[-prerelease]." >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

if [[ -n "$(git status --porcelain)" ]]; then
  echo "ERROR: Working tree is dirty. Commit or stash changes before tagging." >&2
  exit 1
fi

EXPECTED_VER="${TAG#v}"
EXPECTED_BASE="${EXPECTED_VER%%-*}"
PROJECT_VER="$(awk -F'"' '/MARKETING_VERSION:/ {print $2; exit}' ios/project.yml)"
if [[ "$PROJECT_VER" != "$EXPECTED_BASE" ]]; then
  echo "ERROR: ios/project.yml MARKETING_VERSION ($PROJECT_VER) != tag base version ($EXPECTED_BASE)." >&2
  exit 1
fi

if git rev-parse "$TAG" >/dev/null 2>&1; then
  echo "ERROR: Tag '$TAG' already exists." >&2
  exit 1
fi

echo "==> Running verification gate..."
./scripts/check.sh

if command -v git-cliff >/dev/null 2>&1; then
  echo "==> Previewing release notes (git-cliff --unreleased):"
  git-cliff --unreleased || true
fi

git tag -a "$TAG" -m "Release $TAG"
echo "PASS: Created annotated tag '$TAG' locally."
echo "Next step: review 'git show $TAG' and push with 'git push origin $TAG' when ready."
