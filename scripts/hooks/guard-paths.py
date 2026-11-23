#!/usr/bin/env python3
"""Antigravity PreToolUse guard blocking secret files and quarantined legacy-web/ access.

Inspects path/command arguments only (ignoring prose/content fields such as CodeContent or
ReplacementContent) so updating governance docs that mention `legacy-web/` is never falsely blocked.
"""

from __future__ import annotations

import json
import re
import sys
from typing import Any

BLOCKED_PATTERN = re.compile(
    r"(?:^|[/\\\"'\s,=:])(?:"
    r"\.env(?:\b|\.)|"
    r"[^\s/\\\"']+\.(?:p8|p12|cer|mobileprovision|mrbak)\b|"
    r"(?:[^\s/\\\"']*/)?Local\.xcconfig\b|"
    r"(?:[^\s/\\\"']*/)?legacy-web(?:/|$|[\s\"'])"
    r")"
)

PATH_OR_CMD_KEYS = {
    "absolutepath",
    "targetfile",
    "file_path",
    "filepath",
    "path",
    "paths",
    "commandline",
    "command",
    "cmd",
    "cwd",
    "directory",
    "dir",
}


def collect_inspected_strings(tool_name: str, args: dict[str, Any]) -> list[str]:
    values: list[str] = []
    if tool_name in {"run_command", "bash", "shell"}:
        for key, val in args.items():
            if key.lower() in {"commandline", "command", "cmd", "cwd"} and isinstance(val, str):
                values.append(val)
        return values

    for key, val in args.items():
        if key.lower() in PATH_OR_CMD_KEYS:
            if isinstance(val, str):
                values.append(val)
            elif isinstance(val, list):
                values.extend(str(item) for item in val)

    if not values and args:
        # Fallback for unfamiliar tools without recognized path/command keys
        values.append(json.dumps(args, ensure_ascii=False))
    return values


def main() -> int:
    raw = sys.stdin.read().strip()
    if not raw:
        print(json.dumps({"decision": "allow"}))
        return 0

    try:
        payload = json.loads(raw)
    except json.JSONDecodeError:
        print(json.dumps({"decision": "allow"}))
        return 0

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

    for text in collect_inspected_strings(tool_name, args):
        if BLOCKED_PATTERN.search(text):
            print(
                json.dumps(
                    {
                        "decision": "deny",
                        "reason": (
                            "Blocked by Mali Ritam policy: secret/signing files "
                            "(.env*, *.p8, *.p12, *.cer, *.mobileprovision, *.mrbak, Local.xcconfig) "
                            "and quarantined legacy-web/ paths cannot be accessed during iOS tasks."
                        ),
                    }
                )
            )
            return 0

    print(json.dumps({"decision": "allow"}))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
