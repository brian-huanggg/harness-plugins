#!/usr/bin/env python3
"""Checks that keep the one skill tree working in both Claude and Codex.

With --codex, also installs every plugin into a throwaway CODEX_HOME and
compares the skills Codex loads with the ones in this repository.
"""
import json
import os
import re
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
failures = []


def check(name, problems):
    print(f"  {'FAIL' if problems else 'ok  '} {name}")
    for p in problems:
        print(f"       {p}")
    failures.extend(problems)


marketplace = json.loads((ROOT / ".claude-plugin/marketplace.json").read_text())
plugins = {p["name"]: ROOT / p["source"] for p in marketplace["plugins"]}
skills = {
    (plugin, f.parent.name): f
    for plugin, root in plugins.items()
    for f in sorted(root.glob("skills/*/SKILL.md"))
}


def manual_in_claude(skill):
    frontmatter = skill.read_text().split("---\n")[1]
    return bool(re.search(r"^disable-model-invocation: true$", frontmatter, re.M))


def manual_in_codex(skill):
    f = skill.parent / "agents/openai.yaml"
    return f.exists() and bool(
        re.search(r"^policy:\n  allow_implicit_invocation: false$", f.read_text(), re.M)
    )


def codex_skills():
    """Install every plugin into a temporary CODEX_HOME; return loaded skill names."""
    with tempfile.TemporaryDirectory() as home:
        env = dict(os.environ, CODEX_HOME=home)
        for args in (["marketplace", "add", str(ROOT)], *(["add", f"{p}@{marketplace['name']}"] for p in plugins)):
            subprocess.run(["codex", "plugin", *args], env=env, check=True, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
        server = subprocess.Popen(
            ["codex", "app-server"], env=env, text=True,
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        )
        watchdog = threading.Timer(60, server.kill)
        watchdog.start()

        def send(message):
            server.stdin.write(json.dumps(message) + "\n")
            server.stdin.flush()

        def call(id, method, params):
            send({"id": id, "method": method, "params": params})
            for line in server.stdout:
                reply = json.loads(line)
                if reply.get("id") == id:
                    return reply["result"]
            raise RuntimeError(f"codex app-server gave no reply to {method}")

        try:
            call(1, "initialize", {"clientInfo": {"name": "harness-plugins-test", "version": "0"}})
            send({"method": "initialized"})
            entries = call(2, "skills/list", {"cwds": [home]})["data"]
        finally:
            watchdog.cancel()
            server.kill()
            server.wait()
        return {s["name"] for e in entries for s in e["skills"] if s.get("pluginId")}


check("manual-only skills are manual in both Claude and Codex", [
    f"{f.relative_to(ROOT)}: disable-model-invocation and agents/openai.yaml disagree"
    for f in skills.values() if manual_in_claude(f) != manual_in_codex(f)
])

table = set(re.findall(r"^\| `([\w-]+)` \| `([\w-]+)` \|", (ROOT / "core/router/skills/start/SKILL.md").read_text(), re.M))
core = {(s, p) for (p, s) in skills if plugins[p].parent.name == "core" and s != "start"}
check("/start table lists every core skill", [f"missing or wrong: {x}" for x in sorted(table ^ core)])

check("skills do not depend on CLAUDE_PLUGIN_ROOT", [
    str(f.relative_to(ROOT)) for f in skills.values() if "CLAUDE_PLUGIN_ROOT" in f.read_text()
])

if "--codex" in sys.argv:
    expected = {f"{p}:{s}" for p, s in skills}
    loaded = codex_skills()
    check(f"Codex loads all {len(expected)} skills", [f"differs: {x}" for x in sorted(expected ^ loaded)])

sys.exit(bool(failures))
