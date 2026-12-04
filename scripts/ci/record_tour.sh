#!/usr/bin/env bash
# Records Simulator journeys (screen video + numbered screenshots) for the Product Owner walkthrough.
# macOS only (needs xcrun/simctl/xcodebuild). Synthetic seeded data only; no real family data.
#
# WALKTHROUGH_SCOPE=ritam-tour records the tab tour and both day-two Ritam screenshots.
# The full scope records all tours, plus the Codemagic journeys when INCLUDE_EXISTING=1.
# Output: ios/qa-artifacts/{motion,screenshots,logs}. A red journey never stops the recording of the next one.
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "record_tour.sh needs macOS (Simulator)." >&2
  exit 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")/../../ios"
OUT="qa-artifacts"
RESULTS="${RUNNER_TEMP:-/tmp}/lr-results"
ATTACH="${RUNNER_TEMP:-/tmp}/lr-attachments"
rm -rf "$OUT" "$RESULTS" "$ATTACH"
mkdir -p "$OUT/motion" "$OUT/screenshots" "$OUT/logs" "$RESULTS" "$ATTACH"

pick_simulator() {
  python3 - <<'PY'
import json, re, subprocess
raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"], text=True)
found = []
for runtime, items in json.loads(raw).get("devices", {}).items():
    if "iOS" not in runtime:
        continue
    for d in items:
        if d.get("isAvailable") and "iPhone" in d.get("name", ""):
            nums = [int(x) for x in re.findall(r"\d+", d["name"])]
            plain = not any(w in d["name"] for w in ("SE", "mini", "Plus", "Pro", "Max"))
            found.append((0 if plain else 1, -(nums[0] if nums else 0), runtime, d["udid"]))
found.sort()
print(found[0][3] if found else "")
PY
}

DEST="$(pick_simulator)"
if [[ -z "$DEST" ]]; then
  echo "No iPhone simulator is available on this runner; installed runtimes:" >&2
  xcrun simctl list runtimes >&2 || true
  xcrun simctl list devicetypes >&2 | grep -i "iphone" | tail -5 >&2 || true
  exit 1
fi
echo "Using simulator UDID: $DEST"
xcrun simctl bootstatus "$DEST" -b

# Build once and fail fast: a compile error should cost the build time only, not a recording.
set +e
xcodebuild build-for-testing \
  -project LittleRhythm.xcodeproj \
  -scheme LittleRhythmApp \
  -destination "platform=iOS Simulator,id=$DEST" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  > "$OUT/logs/xcodebuild-build-for-testing.log" 2>&1
BUILD_EXIT=$?
set -e
if [[ "$BUILD_EXIT" -ne 0 ]]; then
  grep -E "error:" "$OUT/logs/xcodebuild-build-for-testing.log" | head -40 >&2 || true
  tail -n 60 "$OUT/logs/xcodebuild-build-for-testing.log" >&2 || true
  exit "$BUILD_EXIT"
fi

RECORD_PID=""
stop_recording() {
  if [[ -n "${RECORD_PID:-}" ]] && kill -0 "$RECORD_PID" 2>/dev/null; then
    kill -INT "$RECORD_PID" 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      kill -0 "$RECORD_PID" 2>/dev/null || break
      sleep 1
    done
    kill -TERM "$RECORD_PID" 2>/dev/null || true
    wait "$RECORD_PID" 2>/dev/null || true
  fi
  RECORD_PID=""
}
trap stop_recording EXIT

EXIT_CODE=0
printf 'journey\tcontent_size\texit\tseconds\n' > "$OUT/logs/journeys.tsv"
# Usage: run_journey <name> <content size> <test id> [<test id> ...]
run_journey() {
  local name="$1" size="$2"
  shift 2
  local only=()
  for test_id in "$@"; do
    only+=("-only-testing:LittleRhythmUITests/$test_id")
  done
  xcrun simctl ui "$DEST" content_size "$size"
  local video="$OUT/motion/${name}.mp4"
  ( trap - INT; exec xcrun simctl io "$DEST" recordVideo --codec=h264 --force "$video" ) \
    > "$RESULTS/record-${name}.log" 2>&1 &
  RECORD_PID=$!
  sleep 2
  local started=$SECONDS
  set +e
  xcodebuild test-without-building \
    -parallel-testing-enabled NO \
    -project LittleRhythm.xcodeproj \
    -scheme LittleRhythmApp \
    -destination "platform=iOS Simulator,id=$DEST" \
    "${only[@]}" \
    -resultBundlePath "$RESULTS/${name}.xcresult" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    > "$OUT/logs/xcodebuild-${name}.log" 2>&1
  local code=$?
  set -e
  sleep 1
  stop_recording
  [[ -s "$video" ]] || echo "WARN: no screen recording for ${name} (non-fatal)." >&2
  printf '%s\t%s\t%s\t%s\n' "$name" "$size" "$code" "$((SECONDS - started))" >> "$OUT/logs/journeys.tsv"
  echo "Journey ${name}: exit ${code} in $((SECONDS - started)) s"
  if [[ "$code" -ne 0 ]]; then
    tail -n 40 "$OUT/logs/xcodebuild-${name}.log" >&2 || true
    [[ "$EXIT_CODE" -eq 0 ]] && EXIT_CODE=$code
  fi
  return 0
}

record_ritam_tour() {
  run_journey 12-tour-ritam-nauka-zapisi large \
    FullAppTourUITests/testTourRitamNaukaZapisi \
    FullAppTourUITests/testTourDayTwoRitam
}

if [[ "${WALKTHROUGH_SCOPE:-full}" == "ritam-tour" ]]; then
  record_ritam_tour
else
  if [[ "${INCLUDE_EXISTING:-0}" == "1" ]]; then
    run_journey 01-screenshot-matrix large LittleRhythmVisualQATests
    run_journey 02-home-motion-tour large MotionTourUITests/testCalmPremiumMotionTourAndTabAccessibilityAudits
    run_journey 03-onboarding-empty-mascot large MotionTourUITests/testOnboardingAndEmptyStateMascotMotionTour
    run_journey 04-reduce-motion large MotionTourUITests/testReduceMotionCalmFallback
    run_journey 05-night-belgrade-0317 large MotionTourUITests/testWowSignatureBelgradeNightTour
    run_journey 06-bedside-flows large LittleRhythmAppUITests/testQuietBedsideNotebookFlowsAndAccessibilityAudits
    run_journey 07-ax5-sr-day accessibility-extra-extra-extra-large R9AccessibilityUITests/testAX5SerbianDay
    run_journey 08-ax5-en-night accessibility-extra-extra-extra-large R9AccessibilityUITests/testAX5EnglishNight
  fi
  run_journey 10-tour-home-capture large FullAppTourUITests/testTourHomeAndCaptureSheets
  run_journey 11-tour-menus-settings large FullAppTourUITests/testTourMenusAndSettings
  record_ritam_tour
  run_journey 13-tour-private-care large FullAppTourUITests/testTourPrivateCareLog
  run_journey 14-tour-onboarding-empty large FullAppTourUITests/testTourOnboardingAndEmptyStates
fi
xcrun simctl ui "$DEST" content_size large

for bundle in "$RESULTS"/*.xcresult; do
  [[ -d "$bundle" ]] || continue
  name="$(basename "$bundle" .xcresult)"
  mkdir -p "$ATTACH/$name"
  xcrun xcresulttool export attachments --path "$bundle" --output-path "$ATTACH/$name" || true
  xcrun xcresulttool get test-results tests --path "$bundle" > "$OUT/logs/test-results-${name}.json" 2>/dev/null || true
done

python3 - "$ATTACH" "$OUT/screenshots" <<'PY'
import json, re, shutil, sys
from pathlib import Path
attach, out_dir = Path(sys.argv[1]), Path(sys.argv[2])
for manifest in sorted(attach.glob("*/manifest.json")):
    journey = manifest.parent.name
    for item in json.loads(manifest.read_text(encoding="utf-8")):
        for att in item.get("attachments", []):
            exp = att.get("exportedFileName", "")
            human = att.get("suggestedHumanReadableName", "")
            src = manifest.parent / exp
            if src.exists() and exp.endswith(".png"):
                name = human.split("_0_")[0] if "_0_" in human else human
                name = re.sub(r"[^A-Za-z0-9._-]+", "-", name.removesuffix(".png")).strip("-") or exp.removesuffix(".png")
                shutil.copy2(src, out_dir / f"{journey}--{name}.png")
PY

cat "$OUT/logs/journeys.tsv"
ls "$OUT/screenshots" | wc -l
exit "$EXIT_CODE"
