import base64
import hashlib
import json
import os
import re
import sys
import time

import psutil

PRESENCE_LOCK = re.compile(r".*/presence/([0-9a-f-]{36})\.lock")


def kept_flags(flags, args):
    i = 0
    while i < len(args):
        arg = args[i]
        i += 1
        if arg == "--":
            break
        name, inline, _ = arg.partition("=")
        if arg in flags["switches"]:
            yield arg
        elif name in flags["options"]:
            if inline:
                yield arg
            elif i < len(args) and args[i] != "--":
                yield arg
                yield args[i]
                i += 1
        elif name in flags["dropOptions"] and not inline:
            if i < len(args) and args[i] != "--":
                i += 1
        elif name in flags["dropMany"] and not inline:
            while i < len(args) and not args[i].startswith("-"):
                i += 1


def codex_command(_process, event):
    if event.get("agent_id") or not event.get("session_id"):
        return None
    return ["codex", "resume", event["session_id"]]


def agy_command(process, event):
    if event.get("invocationNum", 0) > 0:
        return None
    # Antigravity only locks the visible conversation, not subagents.
    sessions = {
        match[1]
        for file in process.open_files()
        if (match := PRESENCE_LOCK.fullmatch(file.path))
    }
    if len(sessions) == 1:
        return ["agy", "--conversation", sessions.pop()]
    return None


AGENTS = {
    "codex": codex_command,
    "agy": agy_command,
}


def b64(text):
    return base64.b64encode(text.encode()).decode()


def report(pid, argv, cwd, token):
    args = ",".join(map(b64, argv))
    body = f"pid={pid}:time={int(time.time())}:argv={args}"
    if os.path.isabs(cwd) and cwd.isprintable():
        body += ":cwd=" + b64(cwd)
    mac = hashlib.sha256(f"{body}:{token}".encode()).hexdigest()
    return f"\x1b]7577;{body}:mac={mac}\x1b\\".encode()


def find_agent_process(agent):
    for parent in psutil.Process().parents():
        try:
            if parent.name() == agent:
                return parent
        except psutil.Error:
            continue
    return None


def main(agent, event, flags):
    token = os.environ.get("OSC7577_TOKEN")
    if not token:
        return

    try:
        # Hooks may run through a shell without a controlling terminal.
        process = find_agent_process(agent)
        terminal = process and process.terminal()
        if not terminal:
            return

        argv = AGENTS[agent](process, event)
        if not argv:
            return
        argv.extend(kept_flags(flags, process.cmdline()[1:]))
        if not all(arg.isprintable() for arg in argv):
            return

        payload = report(process.pid, argv, event.get("cwd") or "", token)
        with open(terminal, "wb", buffering=0) as tty:
            tty.write(payload)
    except (psutil.Error, OSError):
        # The agent or pane can exit while the hook is running.
        return


if __name__ == "__main__":
    flags_path, agent = sys.argv[1:]
    if agent == "agy":
        print("{}")
    with open(flags_path) as file:
        flags = json.load(file)
    try:
        event = json.load(sys.stdin)
    except json.JSONDecodeError:
        sys.exit(0)
    main(agent, event, flags[agent])
