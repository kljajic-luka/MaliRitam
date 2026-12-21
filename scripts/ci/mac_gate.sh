#!/usr/bin/env bash
# Mac gate: the macOS half of the merge permit (Fast lane plan D1). The required "Mac gate" check in
# .github/workflows/ios-ci.yml runs exactly this script on the self-hosted Mac runner, and an agent on a
# Mac can run it before pushing to see the same result.
#
# Usage:
#   scripts/ci/mac_gate.sh [--base <sha>]   # --base scopes SwiftLint to the Swift files changed since <sha>
#   scripts/ci/mac_gate.sh --quick          # the main watch: guardrails, core tests and one Debug build
# Env:
#   MAC_GATE_ROOT           checkout to verify (default: the one this script is in; the main watch points it
#                           at the commit before a red merge)
#   MAC_GATE_FAILED_FILE    when set, the names of the failed steps are written there, one per line
#   XCODE_PIN               required Xcode version (the workflow passes the pinned release Xcode; unset = no pin check)
#   MAC_GATE_DERIVED_DATA   DerivedData folder for the simulator builds (the workflow passes a per-job temp
#                           folder so every CI build is clean; unset = Xcode's default, incremental per checkout)
#
# Every step runs even when an earlier one fails, so one run shows every result. The script exits 1 at
# the end if any step failed. Only a wrong Xcode stops the run at once (nothing after it would be valid).
set -uo pipefail

REPO_ROOT="${MAC_GATE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "$REPO_ROOT" || exit 2

BASE_SHA=""
QUICK=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --base)
      BASE_SHA="${2:-}"
      shift 2
      ;;
    --quick)
      QUICK=1
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

[[ "$(uname -s)" == "Darwin" ]] || { echo "BLOCKED (needs Mac/device): the Mac gate runs on macOS only." >&2; exit 2; }
export PATH="/opt/homebrew/bin:$PATH"
export HOMEBREW_NO_AUTO_UPDATE=1

STEP_NAMES=()
STEP_RESULTS=()
STEP_SECONDS=()
FAILED=0

run_step() { # run_step "<name>" <function>
  local name="$1" fn="$2" started=$SECONDS code
  [[ -n "${GITHUB_ACTIONS:-}" ]] && echo "::group::$name" || echo "==> $name"
  ( set -euo pipefail; "$fn" )
  code=$?
  [[ -n "${GITHUB_ACTIONS:-}" ]] && echo "::endgroup::"
  STEP_NAMES+=("$name")
  STEP_SECONDS+=("$((SECONDS - started))")
  if [[ "$code" -eq 0 ]]; then
    STEP_RESULTS+=("pass")
  else
    STEP_RESULTS+=("FAIL")
    FAILED=1
    [[ -n "${MAC_GATE_FAILED_FILE:-}" ]] && echo "$name" >> "$MAC_GATE_FAILED_FILE"
    [[ -n "${GITHUB_ACTIONS:-}" ]] && echo "::error::Mac gate step failed: $name (exit $code)"
  fi
}

report() {
  local i total=0 verdict="PASS"
  [[ "$FAILED" -eq 0 ]] || verdict="FAIL"
  {
    printf '### Mac gate: %s (Xcode %s)\n\n' "$verdict" "${XCODE_ACTUAL:-unknown}"
    printf '| Step | Result | Seconds |\n|---|---|---|\n'
    for i in "${!STEP_NAMES[@]}"; do
      printf '| %s | %s | %s |\n' "${STEP_NAMES[$i]}" "${STEP_RESULTS[$i]}" "${STEP_SECONDS[$i]}"
      total=$((total + STEP_SECONDS[i]))
    done
    printf '| **Total** | **%s** | **%s** |\n' "$verdict" "$total"
  } | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
}

step_xcode_pin() {
  xcodebuild -version
  swift --version
  if [[ -n "${XCODE_PIN:-}" && "$XCODE_ACTUAL" != "$XCODE_PIN" ]]; then
    echo "ERROR: this Mac runs Xcode $XCODE_ACTUAL but CI pins $XCODE_PIN (ADR-035, ADR-038)." >&2
    echo "Move the pin everywhere in one CI PR, or install Xcode $XCODE_PIN; never build the gate on another Xcode." >&2
    return 1
  fi
}

step_tools() {
  # PaperGrain.metal needs the separately downloaded Metal Toolchain.
  if ! xcodebuild -showComponent MetalToolchain 2>/dev/null | grep -q 'Status: installed'; then
    xcodebuild -downloadComponent MetalToolchain
  fi
  command -v xcodegen >/dev/null 2>&1 || brew install xcodegen
  command -v swiftlint >/dev/null 2>&1 || brew install swiftlint
}

step_guardrails() {
  python3 scripts/lint-copy.py
  python3 scripts/check-docs-drift.py
  python3 scripts/hooks/test-hooks.py
  python3 scripts/ci/test-release-tools.py
  if [[ -f scripts/ci/test-fast-lane.py ]]; then python3 scripts/ci/test-fast-lane.py; fi
  python3 scripts/check-site.py
}

step_core_tests() {
  swift test --package-path ios/LittleRhythmCore --parallel
}

step_swiftlint() {
  if [[ -z "$BASE_SHA" ]]; then
    echo "No --base given: diff-scoped SwiftLint skipped."
    return 0
  fi
  local full=() safety=() f
  while IFS= read -r f; do
    [[ -n "$f" && -f "$f" ]] && full+=("${f#ios/}")
  done < <(git diff --name-only --diff-filter=A "$BASE_SHA" HEAD -- 'ios/*.swift' 'ios/**/*.swift')
  while IFS= read -r f; do
    [[ -n "$f" && -f "$f" ]] && safety+=("${f#ios/}")
  done < <(git diff --name-only --diff-filter=MR "$BASE_SHA" HEAD -- 'ios/*.swift' 'ios/**/*.swift')
  if [[ ${#full[@]} -gt 0 ]]; then
    echo "Full strict SwiftLint on ${#full[@]} new file(s)..."
    (cd ios && swiftlint lint --strict --config .swiftlint.yml -- "${full[@]}")
  fi
  if [[ ${#safety[@]} -gt 0 ]]; then
    echo "Safety strict SwiftLint on ${#safety[@]} modified or moved file(s)..."
    (cd ios && swiftlint lint --strict --config .swiftlint-safety.yml -- "${safety[@]}")
  fi
  if [[ ${#full[@]} -eq 0 && ${#safety[@]} -eq 0 ]]; then
    echo "No changed Swift files to lint."
  fi
}

step_generate_project() {
  ./scripts/gen-xcodeproj.sh
}

build_setting() { # build_setting <target> <config> <key>
  xcodebuild -project ios/LittleRhythm.xcodeproj -target "$1" -configuration "$2" -showBuildSettings 2>/dev/null \
    | awk -F' = ' -v k="$3" '$1 ~ ("^[[:space:]]*" k "$") { print $2; exit }'
}

expect_setting() { # expect_setting <target> <config> <key> <expected substring>
  local actual
  actual="$(build_setting "$1" "$2" "$3")"
  echo "  [$1 | $2] $3 = $actual"
  if [[ "$actual" != *"$4"* ]]; then
    echo "FAIL: expected $3 to contain '$4' for $1 ($2), got '$actual'" >&2
    return 1
  fi
}

step_config_isolation() {
  local flags="SWIFT_ACTIVE_COMPILATION_CONDITIONS" release_flags
  expect_setting LittleRhythmApp Debug PRODUCT_BUNDLE_IDENTIFIER "com.kljaja.littlerhythm.dev"
  expect_setting LittleRhythmApp Debug "$flags" "LR_ALLOW_SYNTHETIC_FIXTURES"
  expect_setting LittleRhythmApp BetaSynthetic PRODUCT_BUNDLE_IDENTIFIER "com.kljaja.littlerhythm.beta"
  expect_setting LittleRhythmApp BetaSynthetic "$flags" "LR_BETA_SYNTHETIC"
  expect_setting LittleRhythmApp Release PRODUCT_BUNDLE_IDENTIFIER "com.kljaja.littlerhythm"
  expect_setting LittleRhythmWidgets Release PRODUCT_BUNDLE_IDENTIFIER "com.kljaja.littlerhythm.widgets"
  expect_setting LittleRhythmWidgets Release "$flags" "LR_WIDGET_EXTENSION"
  release_flags="$(build_setting LittleRhythmApp Release "$flags")"
  if grep -qE 'DEBUG|LR_ALLOW_SYNTHETIC_FIXTURES|LR_BETA_SYNTHETIC' <<<"$release_flags"; then
    echo "FAIL: debug or synthetic flags leaked into Release settings: $release_flags" >&2
    return 1
  fi
}

build_simulator() { # build_simulator <config>
  local derived=()
  [[ -n "${MAC_GATE_DERIVED_DATA:-}" ]] && derived=(-derivedDataPath "$MAC_GATE_DERIVED_DATA")
  xcodebuild build \
    -project ios/LittleRhythm.xcodeproj \
    -scheme LittleRhythmApp \
    -configuration "$1" \
    -destination 'generic/platform=iOS Simulator' \
    ${derived[@]+"${derived[@]}"} \
    CODE_SIGNING_ALLOWED=NO \
    -quiet
}

step_build_debug() { build_simulator Debug; }
step_build_beta() { build_simulator BetaSynthetic; }

step_release_audit() {
  ./ios/scripts/audit_copy_and_release.sh
}

[[ -n "${MAC_GATE_FAILED_FILE:-}" ]] && : > "$MAC_GATE_FAILED_FILE"
XCODE_ACTUAL="$(xcodebuild -version 2>/dev/null | awk 'NR == 1 { print $2 }')"
run_step "Pinned Xcode" step_xcode_pin
if [[ "$FAILED" -ne 0 ]]; then
  report
  exit 1
fi
run_step "Metal Toolchain, XcodeGen, SwiftLint" step_tools
if [[ "$QUICK" -eq 1 ]]; then
  run_step "Copy, docs, hooks, release and site guardrails" step_guardrails
  run_step "Core tests (swift test, all modules)" step_core_tests
  run_step "Generate Xcode project" step_generate_project
  run_step "Debug simulator build" step_build_debug
  report
  exit "$FAILED"
fi
run_step "Core tests (swift test, all modules)" step_core_tests
run_step "SwiftLint on the diff" step_swiftlint
run_step "Generate Xcode project" step_generate_project
run_step "3-config build settings isolation" step_config_isolation
run_step "Debug simulator build" step_build_debug
run_step "BetaSynthetic simulator build" step_build_beta
run_step "Copy, CLI contract and Release audit" step_release_audit
report
exit "$FAILED"
