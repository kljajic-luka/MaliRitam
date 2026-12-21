#!/usr/bin/env bash
# UI proof: open the app on a 375 pt Simulator of its own, run the UI tests that cover a view change, and collect the
# screenshots. The "UI proof" job runs exactly this script, and an agent on a Mac runs it before pushing.
#
# Usage:
#   scripts/ci/ui_proof.sh run [--base REF | --all | --plan FILE] [--no-build]   # tests + ui-proof.html; exit 1 when it is no proof
#   scripts/ci/ui_proof.sh launch [SCENARIO] [CLOCK]               # open the app with synthetic data, keep it open
#   scripts/ci/ui_proof.sh doctor                                  # why will it not start
#   scripts/ci/ui_proof.sh cleanup                                 # delete this name's Simulator and folder
# Env:
#   UI_PROOF_NAME   names the Simulator and the folder. Default: this checkout's folder name. Two agents in one
#                   checkout (a reviewer, a subagent) must each set their own.
#   UI_PROOF_OUT    the folder (default: $TMPDIR/ui-proof-<name>). It holds the build, the results and the page.
#   XCODE_PIN       required Xcode version (the workflow sets it; unset = no check)
#
# One proof at a time on a Mac, on purpose: this one has 16 GB, and with two or three Simulators at work the app opened
# five times slower, so a hold was taken for a tap and tests failed for no reason in the code. A second run waits.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"
export PATH="/opt/homebrew/bin:$PATH"
[[ "$(uname -s)" == "Darwin" ]] || { echo "BLOCKED (needs Mac/device): the UI proof runs on macOS only." >&2; exit 2; }

NAME="$(tr -c 'A-Za-z0-9._\n-' '-' <<<"${UI_PROOF_NAME:-$(basename "$REPO_ROOT")}")"
OUT="${UI_PROOF_OUT:-${TMPDIR:-/tmp}/ui-proof-$NAME}"
SIM_NAME="UI proof $NAME"
DEVICE_TYPE="com.apple.CoreSimulator.SimDeviceType.iPhone-13-mini" # the 375 pt iPhone that iOS 27 still runs on
STANDARD_SIZE="large"
LOCK="$HOME/Library/Caches/mali-ritam-ui-proof.lock"
LOCK_WAIT_SECONDS=1500
AX5_SIZE="accessibility-extra-extra-extra-large"

find_simulator() {
  xcrun simctl list devices -j | python3 -c '
import json, sys
found = [d for items in json.load(sys.stdin)["devices"].values() for d in items if d["name"] == sys.argv[1]]
print(next((d["udid"] for d in found if str(d.get("isAvailable", False)) == sys.argv[2]), ""))' "$SIM_NAME" "${1:-True}"
}

boot_simulator() { # sets UDID; the Simulator is made once and kept, because a first boot is slow and heavy
  local dead
  dead="$(find_simulator False)" # its iOS runtime is gone, for example after an Xcode update
  [[ -z "$dead" ]] || xcrun simctl delete "$dead"
  UDID="$(find_simulator)"
  if [[ -z "$UDID" ]]; then
    UDID="$(xcrun simctl create "$SIM_NAME" "$DEVICE_TYPE")"
    echo "Made Simulator '$SIM_NAME' ($UDID)."
  fi
  xcrun simctl bootstatus "$UDID" -b >/dev/null
}

take_turn() { # held on file descriptor 9 until this script ends, however it ends
  exec 9>"$LOCK"
  lockf -s -t 0 9 && return 0
  echo "Another UI proof runs on this Mac. Waiting for it, up to $((LOCK_WAIT_SECONDS / 60)) minutes..."
  lockf -s -t "$LOCK_WAIT_SECONDS" 9 || { echo "ERROR: the other UI proof is still running. Try again later." >&2; exit 1; }
}

machine_state() {
  echo "load $(sysctl -n vm.loadavg | awk '{ print $2 }'), swap $(sysctl -n vm.swapusage | awk '{ print $6 }')"
}

make_out() { # the marker says this script made the folder, so it may delete what is inside
  if [[ -d "$OUT" && ! -f "$OUT/.ui-proof" ]]; then
    echo "ERROR: $OUT exists and this script did not make it. Set UI_PROOF_OUT to a new folder." >&2
    exit 2
  fi
  mkdir -p "$OUT"
  touch "$OUT/.ui-proof"
}

build_app() {
  make_out
  local actual
  actual="$(xcodebuild -version | awk 'NR == 1 { print $2 }')"
  if [[ -n "${XCODE_PIN:-}" && "$actual" != "$XCODE_PIN" ]]; then
    echo "ERROR: this Mac runs Xcode $actual but CI pins $XCODE_PIN (ADR-038)." >&2
    exit 1
  fi
  ./scripts/gen-xcodeproj.sh >/dev/null
  echo "Building the app and its UI tests..."
  if ! xcodebuild build-for-testing -project ios/LittleRhythm.xcodeproj -scheme LittleRhythmApp \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath "$OUT/DerivedData" ONLY_ACTIVE_ARCH=YES \
    CODE_SIGNING_ALLOWED=NO -quiet >"$OUT/build.log" 2>&1; then
    grep -E "error:" "$OUT/build.log" | head -20 >&2 || tail -40 "$OUT/build.log" >&2
    echo "ERROR: the build failed. Full log: $OUT/build.log" >&2
    exit 1
  fi
}

wait_for_calm() { # up to 5 minutes; other sessions build on this Mac too, and a slow app fails tests by itself
  local limit=$((2 * $(sysctl -n hw.ncpu))) tries=0
  while [[ "$(sysctl -n vm.loadavg | awk '{ print int($2) }')" -ge "$limit" && "$tries" -lt 30 ]]; do
    [[ "$tries" -gt 0 ]] || echo "The Mac is busy ($(machine_state)). Waiting for a calm moment..."
    sleep 10
    tries=$((tries + 1))
  done
}

run_tests() { # run_tests <result name> <xcodebuild test selection...>
  local name="$1" xctestrun
  shift
  xctestrun="$(ls "$OUT"/DerivedData/Build/Products/*.xctestrun | head -1)"
  rm -rf "$OUT/results/$name.xcresult" # xcodebuild refuses a folder that a killed run left behind
  xcodebuild test-without-building -xctestrun "$xctestrun" -destination "platform=iOS Simulator,id=$UDID" \
    -parallel-testing-enabled NO "$@" -resultBundlePath "$OUT/results/$name.xcresult" \
    >"$OUT/results/$name.log" 2>&1 9>&-
}

run_journey() { # run_journey <standard|ax5> <content size>
  local journey="$1" size="$2" select=() again=() line started=$SECONDS code=0
  while IFS= read -r line; do
    select+=("$line")
  done < <(python3 - "$OUT/results/plan.json" "$journey" <<'PY'
import json, sys
plan, journey = json.load(open(sys.argv[1])), sys.argv[2]
for flag, tests in (("only", plan[journey]), ("skip", plan["skip"] if journey == "standard" else [])):
    for test in tests:
        print(f"-{flag}-testing:LittleRhythmUITests/{test}")
PY
  )
  xcrun simctl ui "$UDID" content_size "$size"
  wait_for_calm
  run_tests "$journey" "${select[@]}" || code=$?
  echo "$code" >"$OUT/results/$journey.exit"
  echo "Run '$journey': exit $code in $((SECONDS - started)) s ($(machine_state))"
  [[ "$code" -ne 0 ]] || return 0
  # One second try for a few failed tests, never a silent one: the page and the PR comment name them.
  while IFS= read -r line; do
    again+=("-only-testing:LittleRhythmUITests/$line")
  done < <(python3 scripts/ci/ui_proof.py retry --results "$OUT/results" --journey "$journey")
  if [[ ${#again[@]} -gt 0 ]]; then
    wait_for_calm
    code=0
    run_tests "$journey-retry" "${again[@]}" || code=$?
    echo "Second try of ${#again[@]} failed test(s) in '$journey': exit $code ($(machine_state))"
  fi
}

cmd_run() {
  local plan_args=() plan_file="" build=1
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --base) plan_args+=(--base "$2"); shift 2 ;;
      --all) plan_args+=(--all); shift ;;
      --plan) plan_file="$2"; shift 2 ;;
      --no-build) build=0; shift ;;
      *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
  done
  make_out
  take_turn # before anything is deleted: the other run may use this same folder
  rm -rf "$OUT/results" "$OUT/proof"
  mkdir -p "$OUT/results" "$OUT/proof"
  if [[ -n "$plan_file" ]]; then
    cp "$plan_file" "$OUT/results/plan.json"
  else
    python3 scripts/ci/ui_proof.py plan ${plan_args[@]+"${plan_args[@]}"} >"$OUT/results/plan.json"
  fi
  if ! grep -q '"needed": true' "$OUT/results/plan.json"; then
    echo "PASS [ui-proof]: no view or design file changed, nothing to prove. Use --all to run everything."
    return 0
  fi
  [[ "$build" -eq 0 ]] || build_app
  caffeinate -i -w $$ 9>&- & # the Mac stays awake until this script ends
  # Booted only while it works, so it holds no memory between runs.
  trap '[[ -z "${UDID:-}" ]] || xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true' EXIT
  trap 'exit 130' INT TERM
  boot_simulator
  run_journey standard "$STANDARD_SIZE"
  run_journey ax5 "$AX5_SIZE"
  xcrun simctl ui "$UDID" content_size "$STANDARD_SIZE"
  python3 scripts/ci/ui_proof.py collect --results "$OUT/results" --out "$OUT/proof" --sha "${UI_PROOF_SHA:-$(git rev-parse HEAD)}"
}

cmd_launch() {
  local scenario="${1:-home-populated-light}" clock="${2:-2026-11-27T13:20:00Z}" app
  build_app
  boot_simulator
  app="$OUT/DerivedData/Build/Products/Debug-iphonesimulator/LittleRhythmApp.app"
  xcrun simctl install "$UDID" "$app"
  xcrun simctl launch --terminate-running-process "$UDID" "$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")" \
    -UITestResetLocalData -UITestSeedScenario "$scenario" -UITestClockISO "$clock" -UITestTimeZone Europe/Belgrade
  echo "Open on Simulator $UDID with '$scenario' at $clock."
  echo "Still:     xcrun simctl io $UDID screenshot $OUT/still.png"
  echo "Text size: xcrun simctl ui $UDID content_size $AX5_SIZE   (back: $STANDARD_SIZE)"
}

cmd_doctor() {
  xcodebuild -version | head -1
  echo "Metal Toolchain: $(xcodebuild -showComponent MetalToolchain 2>/dev/null | awk -F': ' '/Status/ { print $2 }')"
  echo "XcodeGen: $(command -v xcodegen || echo 'MISSING: brew install xcodegen')"
  echo "iOS runtimes: $(xcrun simctl list runtimes | grep -c '^iOS' || true)"
  UDID="$(find_simulator)"
  echo "Simulator '$SIM_NAME': ${UDID:-not made yet}"
  echo "Booted Simulators (each takes about 2 GB of memory):"
  xcrun simctl list devices booted | grep Booted || echo "  none"
  sysctl vm.swapusage
  echo "Free disk: $(df -h "$HOME" | awk 'NR == 2 { print $4 }')"
  [[ ! -f "$OUT/build.log" ]] || { echo "Last build errors ($OUT/build.log):"; grep -E 'error:' "$OUT/build.log" | head -5 || echo "  none"; }
}

cmd_cleanup() {
  UDID="$(find_simulator)"
  if [[ -n "$UDID" ]]; then
    xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
    xcrun simctl delete "$UDID"
    echo "Deleted Simulator '$SIM_NAME'."
  fi
  if [[ -f "$OUT/.ui-proof" ]]; then
    rm -rf "$OUT"
    echo "Deleted $OUT."
  elif [[ -d "$OUT" ]]; then
    echo "Kept $OUT: this script did not make that folder."
  fi
}

COMMAND="${1:-}"
[[ $# -eq 0 ]] || shift
case "$COMMAND" in
  run | launch | doctor | cleanup) "cmd_$COMMAND" "$@" ;;
  *) sed -n '2,19p' "${BASH_SOURCE[0]}" >&2; exit 2 ;;
esac
