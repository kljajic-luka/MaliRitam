#!/usr/bin/env bash
# Codemagic publishing step: if an `ios-pr-check` script step failed, post one PR comment
# with the step name and the error lines + log tail, so any agent can fix the failure from
# GitHub alone (no Codemagic access needed). Never fails the build; skips quietly when there
# is no failure, no PR, or no LR_GITHUB_TOKEN (fine-grained token: this repo only,
# Pull requests + Issues read/write; stored as a secure Codemagic variable in group `github`).
set -uo pipefail
REPO="kljajic-luka/MaliRitam"
DIR="${CM_BUILD_DIR:-$PWD}/qa-artifacts/ci-logs"
if [[ ! -f "$DIR/FAILED" ]]; then echo "No failed step recorded; nothing to post."; exit 0; fi
PR="${CM_PULL_REQUEST_NUMBER:-}"
if [[ -z "$PR" ]]; then echo "Not a pull request build; skipping the PR comment."; exit 0; fi
if [[ -z "${LR_GITHUB_TOKEN:-}" ]]; then echo "LR_GITHUB_TOKEN is not set; skipping the PR comment."; exit 0; fi

STEP="$(sed -n 1p "$DIR/FAILED")"
LOG="$(sed -n 2p "$DIR/FAILED")"
RC="$(sed -n 3p "$DIR/FAILED")"
BODY_FILE="$(mktemp)"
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
STATUS="$(curl -sS -o /dev/null -w '%{http_code}' -X POST \
  -H "Authorization: Bearer ${LR_GITHUB_TOKEN}" \
  -H "Accept: application/vnd.github+json" \
  -H "X-GitHub-Api-Version: 2022-11-28" \
  --data @"$BODY_FILE" \
  "https://api.github.com/repos/${REPO}/issues/${PR}/comments" || echo "000")"
rm -f "$BODY_FILE"
echo "PR failure comment: HTTP ${STATUS}"
exit 0
