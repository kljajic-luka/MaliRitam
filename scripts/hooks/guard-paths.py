#!/usr/bin/env python3
"""Antigravity PreToolUse guard protecting secrets, quarantined legacy-web/, git safety,
and sensitive project/compliance/hook configuration files.

Decisions:
- deny: secret/signing files, quarantined legacy-web/ access across ALL tools (case-insensitive for APFS),
        and destructive shell/git operations (force-push, --no-verify, git reset --hard, recursive-force rm).
- ask:  plain `git push`, `gh pr merge --admin`, and edits to project.yml, Package.swift,
        PrivacyInfo.xcprivacy, Info.plist, .agents/hooks.json, or scripts/hooks/*.
- allow: everything else (fails CLOSED with `deny` on malformed input or unexpected exceptions).
"""

from __future__ import annotations

import json
import os
import re
import shlex
import sys
from typing import Any

BLOCKED_PATH_PATTERN = re.compile(
    r"(?:^|[/\\\"'\s,=:])(?:"
    r"\.env(?:\b|\.)|"
    r"[^\s/\\\"']+\.(?:p8|p12|cer|mobileprovision|mrbak)\b|"
    r"(?:[^\s/\\\"']*/)?Local\.xcconfig\b|"
    r"(?:[^\s/\\\"']*/)?legacy-web(?:/|$|[\s\"'])"
    r")",
    re.IGNORECASE,
)

SENSITIVE_CONFIG_EDIT_PATTERN = re.compile(
    r"(?:^|/)(?:ios/project\.yml|project\.yml|Package\.swift|PrivacyInfo\.xcprivacy|Info\.plist|"
    r"\.agents/hooks\.json|scripts/hooks/(?:guard-paths\.py|stop-handoff\.py|verify-handoff-on-stop\.sh))$",
    re.IGNORECASE,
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
    "file",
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

IGNORED_PROSE_KEYS = {
    "codecontent",
    "replacementcontent",
    "targetcontent",
    "instruction",
    "description",
    "message",
    "prompt",
    "body",
    "summary",
    "toolsummary",
    "toolaction",
}

SHELL_SEPARATORS = {";", "&&", "||", "|", "&", "\n"}
COMMAND_WRAPPERS = {"sudo", "env", "command", "builtin", "nohup", "time"}
GIT_GLOBAL_OPTS_WITH_ARG = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--super-prefix"}
PROSE_VALUE_FLAGS = {"-m", "--message", "--body", "--title", "-t", "-b"}


def strip_heredocs(command_text: str) -> str:
    """Remove heredoc bodies (<<EOF ... EOF) so PR/commit prose never triggers false positives."""
    lines = command_text.splitlines()
    kept: list[str] = []
    delimiter: str | None = None
    for line in lines:
        if delimiter is not None:
            if line.strip() == delimiter:
                delimiter = None
            continue
        match = re.search(r"<<-?\s*['\"]?([A-Za-z0-9_]+)['\"]?", line)
        if match:
            delimiter = match.group(1)
        kept.append(line)
    return "\n".join(kept)


def split_shell_segments(command_text: str) -> list[list[str]]:
    """Split a shell command string into per-command token lists, handling quotes safely."""
    cleaned = strip_heredocs(command_text)
    lexer = shlex.shlex(cleaned, posix=True, punctuation_chars=";&|")
    lexer.whitespace_split = True
    try:
        tokens = list(lexer)
    except ValueError:
        # Unclosed quote fallback: inspect raw whitespace tokens conservatively
        tokens = cleaned.split()

    segments: list[list[str]] = []
    current: list[str] = []
    for tok in tokens:
        if tok in SHELL_SEPARATORS or (set(tok) <= set(";&|") and tok):
            if current:
                segments.append(current)
                current = []
        else:
            current.append(tok)
    if current:
        segments.append(current)
    return segments


def strip_wrappers(tokens: list[str]) -> list[str]:
    """Skip leading env assignments and wrappers (sudo, env, command, etc.) to find the executable."""
    idx = 0
    while idx < len(tokens):
        tok = tokens[idx]
        if "=" in tok and not tok.startswith("-"):
            idx += 1
            continue
        base = os.path.basename(tok)
        if base in COMMAND_WRAPPERS:
            idx += 1
            while idx < len(tokens) and tokens[idx].startswith("-"):
                flag = tokens[idx]
                idx += 1
                if base == "sudo" and flag in {"-u", "-g", "-C", "-h", "-p", "-r", "-t"} and idx < len(tokens):
                    idx += 1
            continue
        break
    return tokens[idx:]


def strip_prose_flag_values(tokens: list[str]) -> list[str]:
    """Drop values passed to commit/PR prose flags (-m/--body/--title) before path/command scanning."""
    if not tokens:
        return []
    exe = os.path.basename(tokens[0]).lower()
    if exe not in {"git", "gh"}:
        return tokens

    filtered: list[str] = []
    idx = 0
    while idx < len(tokens):
        tok = tokens[idx]
        if tok in PROSE_VALUE_FLAGS:
            filtered.append(tok)
            idx += 2  # Skip prose argument value
            continue
        if any(tok.startswith(flag + "=") for flag in PROSE_VALUE_FLAGS):
            idx += 1
            continue
        filtered.append(tok)
        idx += 1
    return filtered


def inspect_rm_segment(tokens: list[str]) -> str | None:
    if not tokens or os.path.basename(tokens[0]) != "rm":
        return None
    has_recursive = False
    has_force = False
    for tok in tokens[1:]:
        if tok == "--":
            break
        if tok == "--recursive":
            has_recursive = True
        elif tok == "--force":
            has_force = True
        elif tok.startswith("-") and not tok.startswith("--"):
            flags = tok[1:]
            if "r" in flags or "R" in flags:
                has_recursive = True
            if "f" in flags:
                has_force = True
    if has_recursive and has_force:
        return "Blocked by Mali Ritam policy: recursive force delete (rm -rf) is forbidden."
    return None


def inspect_git_segment(tokens: list[str]) -> tuple[str, str] | None:
    if not tokens or os.path.basename(tokens[0]) != "git":
        return None
    idx = 1
    while idx < len(tokens):
        tok = tokens[idx]
        if tok in GIT_GLOBAL_OPTS_WITH_ARG:
            idx += 2
            continue
        if any(tok.startswith(opt + "=") for opt in GIT_GLOBAL_OPTS_WITH_ARG):
            idx += 1
            continue
        if tok.startswith("-"):
            idx += 1
            continue
        break

    if idx >= len(tokens):
        return None
    subcmd = tokens[idx]
    rest = tokens[idx + 1 :]

    if "--no-verify" in rest:
        return ("deny", "Blocked by Mali Ritam policy: --no-verify bypasses verification hooks.")
    if subcmd == "reset" and "--hard" in rest:
        return ("deny", "Blocked by Mali Ritam policy: git reset --hard can destroy uncheckpointed work.")
    if subcmd == "push":
        for arg in rest:
            if arg in {"--force", "-f", "--force-with-lease"} or arg.startswith("--force-with-lease="):
                return ("deny", "Blocked by Mali Ritam policy: force-push is forbidden.")
            if arg.startswith("-") and not arg.startswith("--") and "f" in arg[1:]:
                return ("deny", "Blocked by Mali Ritam policy: force-push is forbidden.")
        return ("ask", "Confirm git push to remote repository (feature branch only; never push directly to main).")
    return None


def candidate_path_forms(raw_text: str, base_dir: str | None = None) -> list[str]:
    """Return raw, normalized (.. collapsed), and symlink-resolved (realpath) forms for path checks."""
    forms = [raw_text]
    stripped = raw_text.strip().strip("\"'")
    if not stripped:
        return forms
    # Handle flag=path forms such as --file=../legacy-web/a.txt
    if "=" in stripped and not stripped.startswith("/"):
        _, rhs = stripped.split("=", 1)
        if rhs:
            forms.extend(candidate_path_forms(rhs, base_dir))

    norm = os.path.normpath(stripped)
    if norm not in forms:
        forms.append(norm)

    try:
        target = stripped
        if base_dir and not os.path.isabs(target):
            target = os.path.join(base_dir, target)
        real = os.path.realpath(target)
        if real not in forms:
            forms.append(real)
    except OSError:
        pass
    return forms


def matches_blocked_path(raw_text: str, base_dir: str | None = None) -> bool:
    return any(BLOCKED_PATH_PATTERN.search(form) for form in candidate_path_forms(raw_text, base_dir))


def matches_sensitive_config(raw_text: str, base_dir: str | None = None) -> str | None:
    for form in candidate_path_forms(raw_text, base_dir):
        normalized = form.replace("\\", "/")
        if SENSITIVE_CONFIG_EDIT_PATTERN.search(normalized):
            return normalized
    return None


def inspect_gh_segment(tokens: list[str]) -> tuple[str, str] | None:
    if not tokens or os.path.basename(tokens[0]).lower() != "gh":
        return None
    positional = [t for t in tokens[1:] if not t.startswith("-")]
    if len(positional) >= 2 and positional[0] == "pr" and positional[1] == "merge":
        for tok in tokens[1:]:
            if tok == "--admin" or tok.startswith("--admin="):
                return (
                    "ask",
                    "Confirm gh pr merge --admin (requires explicit Product Owner authorization in chat).",
                )
    return None


def collect_non_shell_paths(args: dict[str, Any]) -> list[str]:
    values: list[str] = []
    for key, val in args.items():
        if key.lower() in PATH_OR_SEARCH_KEYS:
            if isinstance(val, str):
                values.append(val)
            elif isinstance(val, list):
                values.extend(str(item) for item in val)

    if not values and args:
        # Safe fallback for unfamiliar tools without recognized path keys (ignoring prose fields)
        for key, val in args.items():
            if key.lower() in IGNORED_PROSE_KEYS:
                continue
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


def evaluate_shell_tool(args: dict[str, Any]) -> tuple[str, str | None]:
    cwd = args.get("Cwd") or args.get("cwd") or ""
    base_dir = cwd if isinstance(cwd, str) and cwd else None
    if base_dir and matches_blocked_path(base_dir):
        return (
            "deny",
            "Blocked by Mali Ritam policy: working directory targets secret or quarantined legacy-web/ path.",
        )

    cmd_text = "\n".join(
        val for key, val in args.items() if key.lower() in {"commandline", "command", "cmd"} and isinstance(val, str)
    )
    ask_reason: str | None = None

    for raw_segment in split_shell_segments(cmd_text):
        segment = strip_wrappers(raw_segment)
        filtered = strip_prose_flag_values(segment)

        # 1. Path/secret quarantine check across non-prose arguments (canonicalized for .. and symlinks)
        for tok in filtered:
            if matches_blocked_path(tok, base_dir):
                return (
                    "deny",
                    (
                        "Blocked by Mali Ritam policy: secret/signing files "
                        "(.env*, *.p8, *.p12, *.cer, *.mobileprovision, *.mrbak, Local.xcconfig) "
                        "and quarantined legacy-web/ paths cannot be accessed during iOS tasks."
                    ),
                )

        # 2. Recursive force delete check
        rm_deny = inspect_rm_segment(filtered)
        if rm_deny:
            return ("deny", rm_deny)

        # 3. Git & GitHub CLI safety checks (deny takes precedence over ask across chained commands)
        for checker in (inspect_git_segment, inspect_gh_segment):
            result = checker(filtered)
            if result:
                decision, reason = result
                if decision == "deny":
                    return ("deny", reason)
                if decision == "ask" and ask_reason is None:
                    ask_reason = reason

    if ask_reason:
        return ("ask", ask_reason)
    return ("allow", None)


def _evaluate_payload(raw: str) -> tuple[str, str | None]:
    if not raw:
        return ("deny", "Blocked by Mali Ritam policy: empty hook payload (fail-closed).")

    try:
        payload = json.loads(raw)
    except json.JSONDecodeError as exc:
        print(f"ERROR [guard-paths.py]: malformed JSON payload ({exc}); failing CLOSED.", file=sys.stderr)
        return ("deny", "Blocked by Mali Ritam policy: malformed hook payload (fail-closed).")

    if not isinstance(payload, dict):
        return ("deny", "Blocked by Mali Ritam policy: non-object hook payload (fail-closed).")

    tool_call = payload.get("toolCall")
    if isinstance(tool_call, dict):
        tool_name = str(tool_call.get("name", "")).lower()
        args = tool_call.get("args", {})
    else:
        tool_name = str(payload.get("tool_name", "")).lower()
        args = payload.get("tool_input", {})

    if not isinstance(args, dict):
        return ("deny", "Blocked by Mali Ritam policy: invalid tool arguments structure (fail-closed).")

    if tool_name in SHELL_TOOLS:
        return evaluate_shell_tool(args)

    cwd = args.get("Cwd") or args.get("cwd")
    base_dir = cwd if isinstance(cwd, str) and cwd else None
    inspected = collect_non_shell_paths(args)
    for text in inspected:
        if matches_blocked_path(text, base_dir):
            return (
                "deny",
                (
                    "Blocked by Mali Ritam policy: secret/signing files "
                    "(.env*, *.p8, *.p12, *.cer, *.mobileprovision, *.mrbak, Local.xcconfig) "
                    "and quarantined legacy-web/ paths cannot be accessed during iOS tasks."
                ),
            )

    if tool_name in WRITE_TOOLS:
        for text in inspected:
            matched = matches_sensitive_config(text, base_dir)
            if matched:
                return (
                    "ask",
                    f"Confirm edit to sensitive build/compliance/hook config: {matched}",
                )

    return ("allow", None)


def main() -> int:
    try:
        raw = sys.stdin.read().strip()
        decision, reason = _evaluate_payload(raw)
        return emit(decision, reason)
    except Exception as exc:  # noqa: BLE001 — security hook must always fail closed
        print(f"ERROR [guard-paths.py]: unexpected exception ({exc}); failing CLOSED.", file=sys.stderr)
        return emit("deny", "Blocked by Mali Ritam policy: unexpected hook error (fail-closed).")


if __name__ == "__main__":
    raise SystemExit(main())
