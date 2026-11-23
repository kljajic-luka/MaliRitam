#!/usr/bin/env python3
"""Antigravity PreToolUse guard protecting secrets, quarantined legacy-web/, git safety,
and sensitive project/compliance configuration files.

Decisions:
- deny: secret/signing files, quarantined legacy-web/ access across ALL tools (including search/list),
        and destructive shell/git operations (force-push, --no-verify, git reset --hard, rm -rf).
- ask:  plain `git push` and edits to project.yml, Package.swift, PrivacyInfo.xcprivacy,
        Info.plist, or .agents/hooks.json.
- allow: everything else (fails open on malformed input with a stderr note so the IDE never deadlocks).
"""

from __future__ import annotations

import json
import re
import sys
from typing import Any

BLOCKED_PATH_PATTERN = re.compile(
    r"(?:^|[/\\\"'\s,=:])(?:"
    r"\.env(?:\b|\.)|"
    r"[^\s/\\\"']+\.(?:p8|p12|cer|mobileprovision|mrbak)\b|"
    r"(?:[^\s/\\\"']*/)?Local\.xcconfig\b|"
    r"(?:[^\s/\\\"']*/)?legacy-web(?:/|$|[\s\"'])"
    r")"
)

DESTRUCTIVE_CMD_PATTERNS: list[tuple[re.Pattern[str], str]] = [
    (
        re.compile(r"\bgit\s+push\b[^\n]*(?:--force(?:-with-lease)?|\s-f(?:\s|$))"),
        "Blocked by Mali Ritam policy: force-push is forbidden.",
    ),
    (
        re.compile(r"\bgit\b[^\n]*--no-verify\b"),
        "Blocked by Mali Ritam policy: --no-verify bypasses verification hooks.",
    ),
    (
        re.compile(r"\bgit\s+reset\s+--hard\b"),
        "Blocked by Mali Ritam policy: git reset --hard can destroy uncheckpointed work.",
    ),
    (
        re.compile(
            r"(?:^|[;&|]\s*)rm\s+(?:-[a-zA-Z]*r[a-zA-Z]*f|-[a-zA-Z]*f[a-zA-Z]*r|--recursive\s+--force|--force\s+--recursive)\b"
        ),
        "Blocked by Mali Ritam policy: recursive force delete (rm -rf) is forbidden.",
    ),
]

PLAIN_GIT_PUSH_PATTERN = re.compile(r"\bgit\s+push\b")

SENSITIVE_CONFIG_EDIT_PATTERN = re.compile(
    r"(?:^|/)(?:ios/project\.yml|project\.yml|Package\.swift|PrivacyInfo\.xcprivacy|Info\.plist|\.agents/hooks\.json)$"
)

WRITE_TOOLS = {
    "write_to_file",
    "replace_file_content",
    "multi_replace_file_content",
    "edit_file",
    "create_file",
}

SHELL_TOOLS = {"run_command", "bash", "shell"}

PATH_OR_SEARCH_KEYS = {
    "absolutepath",
    "targetfile",
    "file_path",
    "filepath",
    "path",
    "paths",
    "searchpath",
    "searchdirectory",
    "directorypath",
    "directory",
    "dir",
    "cwd",
    "imagepaths",
}

SHELL_CMD_KEYS = {"commandline", "command", "cmd", "cwd"}


def collect_inspected_strings(tool_name: str, args: dict[str, Any]) -> list[str]:
    values: list[str] = []
    if tool_name in SHELL_TOOLS:
        for key, val in args.items():
            if key.lower() in SHELL_CMD_KEYS and isinstance(val, str):
                values.append(val)
        return values

    for key, val in args.items():
        if key.lower() in PATH_OR_SEARCH_KEYS:
            if isinstance(val, str):
                values.append(val)
            elif isinstance(val, list):
                values.extend(str(item) for item in val)

    return values


def emit(decision: str, reason: str | None = None) -> int:
    payload: dict[str, str] = {"decision": decision}
    if reason:
        payload["reason"] = reason
    print(json.dumps(payload))
    return 0


def main() -> int:
    raw = sys.stdin.read().strip()
    if not raw:
        return emit("allow")

    try:
        payload = json.loads(raw)
    except json.JSONDecodeError as exc:
        print(f"WARN [guard-paths.py]: malformed JSON payload ({exc}); failing open.", file=sys.stderr)
        return emit("allow")

    tool_call = payload.get("toolCall") if isinstance(payload, dict) else None
    if isinstance(tool_call, dict):
        tool_name = str(tool_call.get("name", "")).lower()
        args = tool_call.get("args", {})
    elif isinstance(payload, dict):
        tool_name = str(payload.get("tool_name", "")).lower()
        args = payload.get("tool_input", {})
    else:
        tool_name = ""
        args = {}

    if not isinstance(args, dict):
        args = {}

    inspected = collect_inspected_strings(tool_name, args)

    # 1. Hard deny: secrets, signing assets, and quarantined legacy-web/ across all tools.
    for text in inspected:
        if BLOCKED_PATH_PATTERN.search(text):
            return emit(
                "deny",
                (
                    "Blocked by Mali Ritam policy: secret/signing files "
                    "(.env*, *.p8, *.p12, *.cer, *.mobileprovision, *.mrbak, Local.xcconfig) "
                    "and quarantined legacy-web/ paths cannot be accessed during iOS tasks."
                ),
            )

    # 2. Shell command guardrails: deny destructive ops, ask before plain git push.
    if tool_name in SHELL_TOOLS:
        cmd_text = "\n".join(
            val for key, val in args.items() if key.lower() in {"commandline", "command", "cmd"} and isinstance(val, str)
        )
        for pattern, reason in DESTRUCTIVE_CMD_PATTERNS:
            if pattern.search(cmd_text):
                return emit("deny", reason)
        if PLAIN_GIT_PUSH_PATTERN.search(cmd_text):
            return emit(
                "ask",
                "Confirm git push to remote repository (feature branch only; never push directly to main).",
            )

    # 3. Sensitive project/compliance config edits require explicit confirmation.
    if tool_name in WRITE_TOOLS:
        for text in inspected:
            normalized = text.replace("\\", "/")
            if SENSITIVE_CONFIG_EDIT_PATTERN.search(normalized):
                return emit(
                    "ask",
                    f"Confirm edit to sensitive build/compliance/hook config: {normalized}",
                )

    return emit("allow")


if __name__ == "__main__":
    raise SystemExit(main())
