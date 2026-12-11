#!/usr/bin/env bash
# Unified Mali Ritam / Little Rhythm verification gate.
# Runs all deterministic checks supported in the current environment and explicitly
# labels unavailable macOS/Xcode/device checks as BLOCKED (needs Mac/device).
#
# Usage:
#   ./scripts/check.sh            # Fast/diff-scoped strict lint + all available checks (Phase 1-3)
#   ./scripts/check.sh --quiet    # 1-line summary on pass; last 25 lines on fail (full log in .build/check/)
#   ./scripts/check.sh --all      # Enforce strict swift-format & swiftlint across entire ios/ tree (Phase 4)
#   ./scripts/check.sh --base SHA # Compare changed files against specific git ref
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

if ! command -v swift >/dev/null 2>&1 && [[ -x "$HOME/.local/swift-6.3.2/usr/bin/swift" ]]; then
  export PATH="$HOME/.local/swift-6.3.2/usr/bin:$PATH"
fi
if ! command -v swiftlint >/dev/null 2>&1 && [[ -x "$HOME/.local/bin/swiftlint" ]]; then
  export PATH="$HOME/.local/bin:$PATH"
fi
if [[ "$(uname -s)" == "Linux" ]] && command -v swift >/dev/null 2>&1; then
  SWIFT_LIB_DIR="$(cd "$(dirname "$(command -v swift)")/../lib" 2>/dev/null && pwd || true)"
  if [[ -n "$SWIFT_LIB_DIR" && -f "$SWIFT_LIB_DIR/libsourcekitdInProc.so" ]]; then
    export LD_LIBRARY_PATH="${SWIFT_LIB_DIR}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  fi
fi

MODE="changed"
BASE_REF=""
QUIET=0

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
    --quiet|-q)
      QUIET=1
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

run_all_checks() {
  echo "==> [1/7] Bilingual copy, PrivacyInfo.xcprivacy, Info.plist & secret hygiene"
  python3 scripts/lint-copy.py

  echo "==> [2/7] Documentation, governance rules & drift check"
  if [[ -n "$BASE_REF" ]]; then
    python3 scripts/check-docs-drift.py --base "$BASE_REF"
  else
    python3 scripts/check-docs-drift.py
  fi

  echo "==> [3/7] Antigravity PreToolUse & Stop hook test suite"
  python3 scripts/hooks/test-hooks.py

  echo "==> [4/7] Release traceability & Codemagic PR comment tests"
  python3 scripts/ci/test-release-tools.py

  echo "==> [5/7] Static site routes, security headers, copy & legal parity"
  python3 scripts/check-site.py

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

  if [[ "$MODE" == "changed" && ${#CHANGED_SWIFT[@]} -gt 0 ]]; then
    NET_SWIFT_LOC="$(python3 - "$DIFF_TARGET" "${CHANGED_SWIFT[@]}" <<'PY'
import subprocess, sys
from pathlib import Path
base, files, added, deleted, tracked = sys.argv[1], sys.argv[2:], 0, 0, set()
out = subprocess.run(["git", "diff", "--numstat", base, "--", *files], capture_output=True, text=True, check=False).stdout
for a, d, p in (ln.split("\t")[:3] for ln in out.splitlines() if len(ln.split("\t")) >= 3):
    if a.isdigit() and d.isdigit():
        added += int(a); deleted += int(d); tracked.add(p)
added += sum(len(Path(f).read_text("utf-8", errors="ignore").splitlines()) for f in files if f not in tracked and Path(f).is_file())
print(max(0, added - deleted))
PY
)"
    if [[ "$NET_SWIFT_LOC" -gt 450 ]]; then
      echo "WARN [loc-budget]: net changed Swift LOC is ${NET_SWIFT_LOC} (> 450 PR budget); consider splitting this PR." >&2
    fi
  fi

  echo "==> [6/7] Swift format & SwiftLint strict check ($MODE mode)"
  STRICT_SWIFT=()
  LEGACY_SWIFT=()
  if [[ "$MODE" == "changed" && ${#CHANGED_SWIFT[@]} -gt 0 ]]; then
    for f in "${CHANGED_SWIFT[@]+"${CHANGED_SWIFT[@]}"}"; do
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

  echo "==> [7/7] LittleRhythmCore Swift tests & Release audit"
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
}

if [[ "$QUIET" -eq 1 ]]; then
  LOG_DIR=".build/check"
  mkdir -p "$LOG_DIR"
  STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
  LOG_FILE="$LOG_DIR/check-$STAMP.log"
  LATEST_LOG="$LOG_DIR/latest.log"

  set +e
  ( set -euo pipefail; run_all_checks ) >"$LOG_FILE" 2>&1
  STATUS=$?
  set -e
  cp "$LOG_FILE" "$LATEST_LOG"

  if [[ "$STATUS" -eq 0 ]]; then
    BLOCKED_COUNT="$(grep -c '^BLOCKED (needs Mac/device):' "$LOG_FILE" || true)"
    if [[ "$BLOCKED_COUNT" -gt 0 ]]; then
      echo "PASS [check.sh]: all available local checks green ($BLOCKED_COUNT check(s) BLOCKED (needs Mac/device); log: $LATEST_LOG)."
    else
      echo "PASS [check.sh]: all local checks green (log: $LATEST_LOG)."
    fi
    exit 0
  else
    echo "FAIL [check.sh]: verification failed (last 25 lines; full log: $LATEST_LOG):" >&2
    tail -n 25 "$LOG_FILE" >&2
    exit "$STATUS"
  fi
else
  run_all_checks
fi
