#!/usr/bin/env bash
# Unified Mali Ritam / Little Rhythm verification gate.
# Runs all deterministic checks supported in the current environment and explicitly
# labels unavailable macOS/Xcode/device checks as BLOCKED (needs Mac/device).
#
# Usage:
#   ./scripts/check.sh            # Fast/diff-scoped strict lint + all available checks (Phase 1-3)
#   ./scripts/check.sh --all      # Enforce strict swift-format & swiftlint across entire ios/ tree (Phase 4)
#   ./scripts/check.sh --base SHA # Compare changed files against specific git ref
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

MODE="changed"
BASE_REF=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --all)
      MODE="all"
      shift
      ;;
    --base)
      BASE_REF="${2:-}"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

echo "==> [1/5] Bilingual copy, PrivacyInfo.xcprivacy, Info.plist & secret hygiene"
python3 scripts/lint-copy.py

echo "==> [2/5] Documentation, governance rules & drift check"
if [[ -n "$BASE_REF" ]]; then
  python3 scripts/check-docs-drift.py --base "$BASE_REF"
else
  python3 scripts/check-docs-drift.py
fi

echo "==> [3/5] Antigravity path-guard hook smoke check"
python3 - <<'PY'
import json, subprocess

for label, payload, expected in [
    ("deny legacy-web", {"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/legacy-web/package.json"}}}, "deny"),
    ("deny .env.local", {"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/.env.local"}}}, "deny"),
    ("allow HomeView", {"toolCall": {"name": "view_file", "args": {"AbsolutePath": "/repo/ios/LittleRhythmApp/Views/HomeView.swift"}}}, "allow"),
]:
    out = subprocess.check_output(["./scripts/hooks/guard-paths.py"], input=json.dumps(payload), text=True)
    got = json.loads(out)["decision"]
    assert got == expected, f"Hook check '{label}' failed: expected {expected}, got {got}"
print("PASS [hooks]: guard-paths.py smoke check (3/3).")
PY

# Determine Swift files to format/lint
CHANGED_SWIFT=()
if [[ "$MODE" == "changed" ]]; then
  DIFF_TARGET="${BASE_REF:-HEAD}"
  while IFS= read -r f; do
    if [[ -n "$f" && -f "$f" ]]; then
      CHANGED_SWIFT+=("$f")
    fi
  done < <(
    {
      git diff --name-only --diff-filter=ACM "$DIFF_TARGET" -- 'ios/*.swift' 'ios/**/*.swift' 2>/dev/null || true
      git ls-files --others --exclude-standard -- 'ios/*.swift' 'ios/**/*.swift' 2>/dev/null || true
    } | sort -u
  )
fi

echo "==> [4/5] Swift format & SwiftLint strict check ($MODE mode)"
STRICT_SWIFT=()
LEGACY_SWIFT=()
if [[ "$MODE" == "changed" ]]; then
  for f in "${CHANGED_SWIFT[@]}"; do
    if [[ "$(wc -l < "$f")" -le 400 ]]; then
      STRICT_SWIFT+=("$f")
    else
      LEGACY_SWIFT+=("$f")
    fi
  done
fi

if command -v swift >/dev/null 2>&1; then
  if [[ "$MODE" == "all" ]]; then
    swift format lint --strict --configuration .swift-format --recursive ios/
  elif [[ ${#STRICT_SWIFT[@]} -gt 0 ]]; then
    swift format lint --strict --configuration .swift-format "${STRICT_SWIFT[@]}"
    echo "PASS [swift-format]: ${#STRICT_SWIFT[@]} new/compact Swift file(s) clean."
  else
    echo "PASS [swift-format]: no new or <=400-line Swift files to check."
  fi
else
  echo "BLOCKED (needs Mac/device): swift toolchain not installed in this environment (swift-format skipped)."
fi

if command -v swiftlint >/dev/null 2>&1; then
  if [[ "$MODE" == "all" ]]; then
    (cd ios && swiftlint lint --strict --config .swiftlint.yml)
  else
    if [[ ${#STRICT_SWIFT[@]} -gt 0 ]]; then
      REL_STRICT=()
      for f in "${STRICT_SWIFT[@]}"; do REL_STRICT+=("${f#ios/}"); done
      (cd ios && swiftlint lint --strict --config .swiftlint.yml -- "${REL_STRICT[@]}")
      echo "PASS [swiftlint-full]: ${#REL_STRICT[@]} new/compact Swift file(s) clean."
    fi
    if [[ ${#LEGACY_SWIFT[@]} -gt 0 ]]; then
      REL_LEGACY=()
      for f in "${LEGACY_SWIFT[@]}"; do REL_LEGACY+=("${f#ios/}"); done
      (cd ios && swiftlint lint --strict --config .swiftlint-safety.yml -- "${REL_LEGACY[@]}")
      echo "PASS [swiftlint-safety]: ${#REL_LEGACY[@]} grandfathered >400-line file(s) safety-clean."
    fi
    if [[ ${#STRICT_SWIFT[@]} -eq 0 && ${#LEGACY_SWIFT[@]} -eq 0 ]]; then
      echo "PASS [swiftlint]: no changed Swift files to check."
    fi
  fi
else
  echo "BLOCKED (needs Mac/device): swiftlint not installed in this environment."
fi

echo "==> [5/5] LittleRhythmCore Swift tests & Release audit"
if [[ "$(uname -s)" == "Darwin" ]] && command -v swift >/dev/null 2>&1; then
  swift test --package-path ios/LittleRhythmCore --parallel
  echo "PASS [swift test]: LittleRhythmCore suite (all 5 modules incl. RhythmBackup) green."
elif command -v swift >/dev/null 2>&1 && [[ -f /usr/include/sqlite3.h ]]; then
  swift test --package-path ios/LittleRhythmCore --parallel
  echo "PASS [swift test]: LittleRhythmCore Linux suite (RhythmDomain, RhythmContent, RhythmSharedBridge, RhythmStorage) green."
  echo "BLOCKED (needs Mac/device): RhythmBackup (CryptoKit/CommonCrypto) and xcodebuild require macOS/Xcode."
else
  echo "BLOCKED (needs Mac/device): swift toolchain (or macOS/Xcode) not installed in this environment; full LittleRhythmCore + xcodebuild run in GitHub Actions."
fi

echo "==> Local verification gate complete."
