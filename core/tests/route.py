#!/usr/bin/env python3
"""Run routing cases through a real `claude -p` and compare the skills /start loads.

Costs tokens, so it is manual and not part of CI:
    python3 core/tests/route.py [--model sonnet] [case-id ...]

Only read tools are available, so no case can change files. A skill counts as
loaded when its SKILL.md is read or the Skill tool starts it. `say` lists words the
reply must contain, to catch a missing opening.
"""
import argparse
import json
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

CORE = Path(__file__).resolve().parent.parent
TESTS = CORE / "tests"


def run(case, model):
    with tempfile.TemporaryDirectory() as tmp:
        repo = Path(tmp) / "repo"
        shutil.copytree(TESTS / "fixture", repo)
        cmd = ["claude", "-p", f"/router:start {case['demand']}", "--model", model,
               "--setting-sources", "project", "--strict-mcp-config",
               "--no-session-persistence", "--output-format", "stream-json", "--verbose",
               "--tools", "Read,Glob,Grep,Skill", "--add-dir", str(CORE),
               "--max-budget-usd", "1"]
        for plugin in ("router", "spec", "implement", "review"):
            cmd += ["--plugin-dir", str(CORE / plugin)]
        try:
            out = subprocess.run(cmd, cwd=repo, stdin=subprocess.DEVNULL, text=True,
                                 capture_output=True, timeout=400)
        except subprocess.TimeoutExpired:
            return case, [], "", "timeout"
    loaded, texts, result = [], [], None
    for line in out.stdout.splitlines():
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        if event.get("type") == "result":
            result = event
        if event.get("type") != "assistant":
            continue
        for block in event["message"]["content"]:
            if block["type"] == "text":
                texts.append(block["text"])
            elif block["type"] == "tool_use":
                target = block["input"]
                if block["name"] == "Skill":
                    loaded.append(target.get("skill", "").split(":")[-1])
                elif block["name"] == "Read":
                    hit = re.search(r"/skills/([\w-]+)/SKILL\.md$", target.get("file_path", ""))
                    if hit:
                        loaded.append(hit[1])
    error = ""
    if result is None or result.get("is_error"):
        error = f"claude failed: {(result or {}).get('result') or out.stderr[-300:]}"
    return case, loaded, "\n".join(texts), error


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("ids", nargs="*")
    parser.add_argument("--model", default="sonnet")
    parser.add_argument("--show", action="store_true", help="print the replies")
    args = parser.parse_args()
    cases = [json.loads(l) for l in (TESTS / "routing-cases.jsonl").read_text().splitlines()]
    unknown = set(args.ids) - {c["id"] for c in cases}
    if unknown:
        parser.error(f"unknown cases: {', '.join(sorted(unknown))}")
    cases = [c for c in cases if not args.ids or c["id"] in args.ids]
    failed = 0
    with ThreadPoolExecutor(4) as pool:
        for case, loaded, text, error in pool.map(lambda c: run(c, args.model), cases):
            absent = [s for s in case["load"] if s not in loaded]
            extra = [s for s in case["avoid"] if s in loaded]
            unsaid = [w for w in case.get("say", []) if w not in text]
            bad = bool(error or absent or extra or unsaid)
            failed += bad
            print(f"{'FAIL' if bad else 'ok  '} {case['id']}: loaded {loaded or 'nothing'}"
                  + (f"; expected {absent}" if absent else "")
                  + (f"; should not load {extra}" if extra else "")
                  + (f"; reply never says {unsaid}" if unsaid else "")
                  + (f"; {error}" if error else ""), flush=True)
            if args.show:
                print("  | " + text.replace("\n", "\n  | "))
    print(f"{len(cases) - failed}/{len(cases)} passed")
    sys.exit(bool(failed))


if __name__ == "__main__":
    main()
