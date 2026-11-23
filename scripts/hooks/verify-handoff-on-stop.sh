#!/usr/bin/env bash
# Antigravity Stop hook: warns if iOS source/config files changed in the working tree
# while docs/HANDOFF.md has not been refreshed for 3-account continuity.
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$REPO_ROOT"

CHANGED_FILES="$(git status --porcelain -uall 2>/dev/null | awk '{print $NF}')"

if [[ -z "$CHANGED_FILES" ]]; then
  exit 0
fi

IOS_SENSITIVE_CHANGED="$(echo "$CHANGED_FILES" | grep -E '^ios/.*(\.swift$|project\.yml$|Package\.swift$|Info\.plist$|PrivacyInfo\.xcprivacy$)' || true)"
HANDOFF_CHANGED="$(echo "$CHANGED_FILES" | grep -E '^docs/HANDOFF\.md$' || true)"

if [[ -n "$IOS_SENSITIVE_CHANGED" && -z "$HANDOFF_CHANGED" ]]; then
  echo "WARNING [handoff-drift-check]: iOS code or compliance files changed, but docs/HANDOFF.md was not updated." >&2
  echo "Run /session-handoff before ending your session or rotating Google AI Pro accounts." >&2
  exit 1
fi

exit 0
