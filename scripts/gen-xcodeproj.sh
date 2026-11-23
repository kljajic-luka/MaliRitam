#!/usr/bin/env bash
# Regenerate ios/LittleRhythm.xcodeproj from ios/project.yml using XcodeGen.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ "$REPO_ROOT" == *"/Library/Mobile Documents/"* || "$REPO_ROOT" == *"/Desktop/"* || "$REPO_ROOT" == *"/Documents/"* ]]; then
  echo "WARNING: Repository path ($REPO_ROOT) may be inside an iCloud-synced folder." >&2
  echo "Clone to a local non-iCloud path (e.g. ~/Code/mali-ritam) to avoid codesign FinderInfo errors." >&2
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "ERROR: xcodegen is not installed. Install via 'brew install xcodegen' on macOS." >&2
  exit 1
fi

echo "==> Generating Xcode project from ios/project.yml..."
xcodegen generate --spec "$REPO_ROOT/ios/project.yml" --project "$REPO_ROOT/ios"
echo "PASS: Generated ios/LittleRhythm.xcodeproj cleanly."
