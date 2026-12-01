#!/usr/bin/env bash
# Codemagic publishing step: resolves the open PR (via CM_PULL_REQUEST_NUMBER or CM_BRANCH)
# and posts one of three honest statuses so any agent can follow Codemagic from GitHub alone:
#   1. qa-artifacts/ci-logs/FAILED exists       -> detailed step failure log
#   2. qa-artifacts/ci-logs/PASSED is valid     -> 1-line pass summary
#   3. neither (e.g. pre-step fetch/merge fail) -> 1-line "did not finish" notice
# Never fails the build; skips quietly when there is no open PR or no LR_GITHUB_TOKEN
# (fine-grained token: this repo only, Pull requests + Issues read/write; stored in group `github`).
set -uo pipefail
REPO="kljajic-luka/MaliRitam"
OWNER="${REPO%%/*}"
DIR="${CM_BUILD_DIR:-$PWD}/qa-artifacts/ci-logs"

if [[ -z "${LR_GITHUB_TOKEN:-}" ]]; then
  echo "LR_GITHUB_TOKEN is not set; skipping the PR comment."
  exit 0
fi

PR="$(printf '%s' "${CM_PULL_REQUEST_NUMBER:-}" | tr -d '[:space:]')"
if [[ -z "$PR" && -n "${CM_BRANCH:-}" ]]; then
  HEAD_QUERY="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(f"{sys.argv[1]}:{sys.argv[2]}", safe=""))' "$OWNER" "$CM_BRANCH")"
  PR_JSON="$(curl -sS \
    -H "Authorization: Bearer ${LR_GITHUB_TOKEN}" \
    -H "Accept: application/vnd.github+json" \
    -H "X-GitHub-Api-Version: 2022-11-28" \
    "https://api.github.com/repos/${REPO}/pulls?state=open&head=${HEAD_QUERY}&per_page=5" || echo "[]")"
  PR="$(python3 -c 'import json, sys
try:
    items = json.loads(sys.stdin.read() or "[]")
    print(items[0]["number"] if isinstance(items, list) and items and isinstance(items[0], dict) and "number" in items[0] else "")
except Exception:
    print("")' <<<"$PR_JSON")"
fi

if [[ -z "$PR" ]]; then
  echo "Not an open pull request build; skipping the PR comment."
  exit 0
fi

PASSED_OK="0"
if [[ ! -f "$DIR/FAILED" && -s "$DIR/PASSED" ]]; then
  PASSED_MARKER="$(sed -n 1p "$DIR/PASSED" | tr -d '[:space:]')"
  if [[ -n "${CM_COMMIT:-}" ]]; then
    if [[ "$PASSED_MARKER" == "${CM_COMMIT}" ]]; then
      PASSED_OK="1"
    fi
  elif [[ "$PASSED_MARKER" == "passed" ]]; then
    PASSED_OK="1"
  fi
fi

BODY_FILE="$(mktemp)"
if [[ -f "$DIR/FAILED" ]]; then
  STEP="$(sed -n 1p "$DIR/FAILED")"
  LOG="$(sed -n 2p "$DIR/FAILED")"
  RC="$(sed -n 3p "$DIR/FAILED")"
  python3 - "$STEP" "$LOG" "$RC" "${CM_COMMIT:-}" "${CM_BUILD_URL:-}" > "$BODY_FILE" <<'PY'
import json, re, sys
step, log_path, rc, commit, build_url = sys.argv[1:6]
try:
    lines = open(log_path, encoding="utf-8", errors="replace").read().splitlines()
except OSError:
    lines = []
pattern = re.compile(r"error:|\[FAIL\]|The following build commands failed|FAILED|Test .* failed|✘")
hits = [l for l in lines if pattern.search(l)][:40]
tail = lines[-80:]
def block(rows):
    text = "\n".join(r[:400] for r in rows) or "(empty)"
    return "```text\n" + text.replace("```", "'''") + "\n```"
body = (
    f"**Codemagic `ios-pr-check` failed** at step **{step}** (exit {rc})"
    + (f" on `{commit[:7]}`" if commit else "") + ".\n\n"
    + "**Error lines:**\n" + block(hits) + "\n\n"
    + "<details><summary>Last 80 log lines</summary>\n\n" + block(tail) + "\n</details>\n\n"
    + (f"[Full build on Codemagic]({build_url})\n\n" if build_url.startswith("https://") else "")
    + "_Posted automatically by `scripts/ci/cm_pr_failure_comment.sh`. Fix the root cause and push; Codemagic re-runs on its own._"
)
print(json.dumps({"body": body[:60000]}))
PY
  KIND="failure"
elif [[ "$PASSED_OK" == "1" ]]; then
  SKIP_IOS_CHECK="0"
  SCOPE_FILE="${LR_PR_SCOPE_FILE:-/tmp/lr_pr_scope.env}"
  if [[ -f "$SCOPE_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$SCOPE_FILE" || true
  fi
  python3 - "${CM_COMMIT:-}" "${CM_BUILD_URL:-}" "${SKIP_IOS_CHECK:-0}" > "$BODY_FILE" <<'PY'
import json, sys
commit, build_url, skip_ios = sys.argv[1:4]
scope = " (docs/site-only fast-pass)" if skip_ios == "1" else ""
sha = f" on `{commit[:7]}`" if commit else ""
link = f" ([build]({build_url}))" if build_url.startswith("https://") else ""
body = f"**Codemagic `ios-pr-check` passed**{scope}{sha}{link} — _scripts/ci/cm_pr_failure_comment.sh_."
print(json.dumps({"body": body}))
PY
  KIND="success"
else
  python3 - "${CM_COMMIT:-}" "${CM_BUILD_URL:-}" > "$BODY_FILE" <<'PY'
import json, sys
commit, build_url = sys.argv[1:3]
sha = f" on `{commit[:7]}`" if commit else ""
link = f" ([build]({build_url}))" if build_url.startswith("https://") else ""
body = (
    f"**Codemagic `ios-pr-check` did not finish**{sha}{link} "
    "(stopped before completing all steps — check the GitHub check run or Codemagic build, e.g. source fetch/merge failure) "
    "— _scripts/ci/cm_pr_failure_comment.sh_."
)
print(json.dumps({"body": body}))
PY
  KIND="incomplete"
fi

STATUS="$(curl -sS -o /dev/null -w '%{http_code}' -X POST \
  -H "Authorization: Bearer ${LR_GITHUB_TOKEN}" \
  -H "Accept: application/vnd.github+json" \
  -H "X-GitHub-Api-Version: 2022-11-28" \
  --data @"$BODY_FILE" \
  "https://api.github.com/repos/${REPO}/issues/${PR}/comments" || echo "000")"
rm -f "$BODY_FILE"
echo "PR ${KIND} comment (#${PR}): HTTP ${STATUS}"
exit 0
