# shellcheck shell=bash
# Source at the top of a Codemagic `ios-pr-check` script step (after `set -euo pipefail`):
#   source scripts/ci/cm_step_log.sh "Build Debug iOS Simulator (unsigned)"
# Tees the step's output to qa-artifacts/ci-logs/ and, if the step exits non-zero,
# records it in qa-artifacts/ci-logs/FAILED so scripts/ci/cm_pr_failure_comment.sh
# can post the errors to the pull request. Contains no secrets and never prints any.
LR_CI_LOG_DIR="${CM_BUILD_DIR:-$PWD}/qa-artifacts/ci-logs"
mkdir -p "$LR_CI_LOG_DIR"
LR_CI_STEP_NAME="$1"
LR_CI_STEP_LOG="$LR_CI_LOG_DIR/$(date +%s)-$(printf '%s' "$1" | tr -c 'A-Za-z0-9' '-' | cut -c1-60).log"
exec > >(tee -a "$LR_CI_STEP_LOG") 2>&1
lr_ci_on_exit() {
  local rc=$?
  if [[ $rc -ne 0 ]]; then
    printf '%s\n%s\n%s\n' "$LR_CI_STEP_NAME" "$LR_CI_STEP_LOG" "$rc" > "$LR_CI_LOG_DIR/FAILED"
  fi
}
trap lr_ci_on_exit EXIT
