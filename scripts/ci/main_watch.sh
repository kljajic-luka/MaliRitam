#!/usr/bin/env bash
# Main watch: verify `main` after every merge, and open a revert PR when a merge broke it (Fast lane plan
# session 02). It replaces the "branch must be up to date" rule: two PRs can each be green alone and red
# together, and this is where that shows. Runs on the self-hosted Mac from .github/workflows/main-watch.yml.
#
# Usage: scripts/ci/main_watch.sh <before-sha> <after-sha>
# Env:
#   WATCH_BRANCH     branch being watched (default main)
#   WATCH_RUN_URL    link to this run, quoted in the revert PR
#   WATCH_GATE       gate command (default scripts/ci/mac_gate.sh --quick; tests pass a stub)
#
# A revert PR is opened only when the merge is proven to be the cause: the gate fails twice on the merge and
# passes on the commit before it. A flake, a broken Mac or an already red main never blames a merge.
# The script only opens the PR. That PR needs the same checks and permits as any other.
# It pushes and opens the PR with the job's own token (GH_TOKEN), never with the Mac user's login, which the
# runner cannot read. GitHub starts no checks on such a PR, so its body asks for one close and reopen.
set -euo pipefail

BEFORE="${1:?usage: main_watch.sh <before-sha> <after-sha>}"
AFTER="${2:?usage: main_watch.sh <before-sha> <after-sha>}"
WATCH_BRANCH="${WATCH_BRANCH:-main}"
WATCH_RUN_URL="${WATCH_RUN_URL:-(local run)}"
REVERT_TITLE="revert: main is red after"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"
if [[ -n "${WATCH_GATE:-}" ]]; then GATE=("$WATCH_GATE"); else GATE=("$REPO_ROOT/scripts/ci/mac_gate.sh" --quick); fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/main-watch.XXXXXX")"
cleanup() {
  git worktree remove --force "$WORK/before" >/dev/null 2>&1 || true
  git worktree remove --force "$WORK/revert" >/dev/null 2>&1 || true
  rm -rf "$WORK"
}
trap cleanup EXIT
git worktree prune # a killed run can leave its worktrees registered in the runner's checkout

say() { echo "$*" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"; }

run_gate() { # run_gate <checkout> <name>; leaves $WORK/<name>.log and $WORK/<name>.failed
  : > "$WORK/$2.failed"
  # The gate runs repository code, so it never sees the write token.
  env -u GH_TOKEN MAC_GATE_ROOT="$1" MAC_GATE_FAILED_FILE="$WORK/$2.failed" \
    MAC_GATE_DERIVED_DATA="${MAC_GATE_DERIVED_DATA:+$MAC_GATE_DERIVED_DATA-$2}" "${GATE[@]}" 2>&1 | tee "$WORK/$2.log"
}

git cat-file -e "${BEFORE}^{commit}" 2>/dev/null || BEFORE="$(git rev-parse "${AFTER}~1")"
SHORT="$(git rev-parse --short=8 "$AFTER")"
SUBJECT="$(git log -1 --format=%s "$AFTER")"

echo "==> Checking $WATCH_BRANCH at $SHORT: $SUBJECT"
if run_gate "$REPO_ROOT" first; then
  say "Main watch: \`$WATCH_BRANCH\` is green at \`$SHORT\`."
  exit 0
fi

echo "==> Red. Running once more to rule out a flake."
if run_gate "$REPO_ROOT" second; then
  echo "::warning::Main watch: flaky, red then green at $SHORT. Failed first: $(paste -sd ',' "$WORK/first.failed")"
  say "Main watch: \`$WATCH_BRANCH\` is green at \`$SHORT\` on the second try. Flaky: $(paste -sd ',' "$WORK/first.failed")."
  exit 0
fi

echo "==> Red twice. Running the commit before it."
git worktree add --quiet --detach "$WORK/before" "$BEFORE"
if ! run_gate "$WORK/before" before; then
  say "Main watch: RED at \`$SHORT\`, but the commit before it is red too. No revert PR: this merge is not the cause. Failed: $(paste -sd ',' "$WORK/second.failed")."
  exit 1
fi

if [[ "$SUBJECT" == "$REVERT_TITLE"* ]]; then
  say "Main watch: RED at \`$SHORT\`, which is itself a revert. No second revert PR; a person or an agent has to look."
  exit 1
fi

echo "==> $SHORT broke $WATCH_BRANCH. Preparing the revert."
SLUG="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"
BRANCH="revert/$SHORT"
if [[ -n "$(gh pr list --repo "$SLUG" --head "$BRANCH" --state all --json number --jq '.[].number')" ]]; then
  say "Main watch: RED at \`$SHORT\`. A revert PR from \`$BRANCH\` exists already."
  exit 1
fi
git -c credential.helper= -c credential.helper='!gh auth git-credential' fetch --quiet "https://github.com/$SLUG.git" "$WATCH_BRANCH"
git worktree add --quiet -B "$BRANCH" "$WORK/revert" FETCH_HEAD
if [[ "$(git rev-parse FETCH_HEAD)" != "$AFTER" ]] && run_gate "$WORK/revert" tip; then
  say "Main watch: \`$SHORT\` was red, but newer commits on \`$WATCH_BRANCH\` already fixed it. No revert PR."
  exit 0
fi
for commit in $(git rev-list --first-parent "$BEFORE..$AFTER"); do
  if ! git -C "$WORK/revert" revert --no-edit "$commit" >/dev/null; then
    say "Main watch: RED at \`$SHORT\`. The revert conflicts with newer commits on \`$WATCH_BRANCH\`, so no PR was opened."
    exit 1
  fi
done
# No PR exists for this branch (checked above), so a leftover from a run that died before `gh pr create` is replaced.
git -C "$WORK/revert" commit --quiet --amend -m "$REVERT_TITLE $SHORT" -m "Reverts: $SUBJECT" -m "Lane: ops"
if ! git -C "$WORK/revert" -c credential.helper= -c credential.helper='!gh auth git-credential' \
  push --quiet --force "https://github.com/$SLUG.git" "HEAD:refs/heads/$BRANCH"; then
  say "Main watch: RED at \`$SHORT\` ($(paste -sd ',' "$WORK/second.failed")). The revert could not be pushed (the job token may not change .github/workflows). Revert this merge by hand."
  exit 1
fi

{
  echo "\`$WATCH_BRANCH\` went red with \`$AFTER\` (\"$SUBJECT\")."
  echo
  echo "**Cause:** these steps failed twice on that commit and passed on the commit before it (\`$BEFORE\`):"
  echo
  sed 's/^/- /' "$WORK/second.failed"
  echo
  echo "Run: $WATCH_RUN_URL"
  echo
  echo "<details><summary>Last lines of the failing run</summary>"
  echo
  echo '```text'
  grep -E 'error:|FAIL|failed|✘|AssertionError' "$WORK/second.log" | grep -vE '^(✔|◇)' | tail -n 25 | cut -c1-300 || true
  echo '```'
  echo
  echo "</details>"
  echo
  echo "**To start its checks, close and reopen this PR once** (\`gh pr close <N> && gh pr reopen <N>\`): GitHub starts none on a PR that a workflow opened."
  echo
  echo "Merge this to bring \`$WATCH_BRANCH\` back. To fix forward instead, **close this PR first**: while it is open it holds its Swift files (\`Lane overlap\`), so the fix could not merge. Opened by \`scripts/ci/main_watch.sh\`."
} > "$WORK/body.md"
URL="$(gh pr create --repo "$SLUG" --base "$WATCH_BRANCH" --head "$BRANCH" --title "$REVERT_TITLE $SHORT" --body-file "$WORK/body.md")"
say "Main watch: RED at \`$SHORT\` ($(paste -sd ',' "$WORK/second.failed")). Revert PR: $URL"
exit 1
