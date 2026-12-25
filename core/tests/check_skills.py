#!/usr/bin/env python3
"""Static checks for the core skills: metadata, router table and references."""
import json
import re
import sys
from pathlib import Path

CORE = Path(__file__).resolve().parent.parent
# References upstream skills make to skills this repo does not vendor. Remove an
# entry when it is fixed: a stale entry fails the check, and so does a new one.
KNOWN_MISSING = {
    ("codify", "../poteto-mode/playbooks/eval.md"),
    ("deepen", "domain-modeling"),
    ("retro", "writing-for-agents"),
}

errors = []
missing = set()
skills = {}

for path in sorted(CORE.glob("*/skills/*/SKILL.md")):
    name, plugin = path.parent.name, path.parts[-4]
    if name in skills:
        errors.append(f"{path}: duplicate skill name {name}")
    skills[name] = plugin
    front = re.match(r"---\n(.*?)\n---\n", path.read_text(), re.S)
    fields = dict(re.findall(r"^([\w-]+):\s*(.+)$", front[1], re.M)) if front else {}
    if fields.get("name", "").strip("\"'") != name:
        errors.append(f"{path}: frontmatter name must be {name}")
    if not fields.get("description"):
        errors.append(f"{path}: description is missing")
    # Claude Code reads the frontmatter flag, Codex reads agents/openai.yaml.
    codex = path.parent / "agents/openai.yaml"
    codex_user_only = codex.exists() and "allow_implicit_invocation: false" in codex.read_text()
    if codex_user_only != (fields.get("disable-model-invocation") == "true"):
        errors.append(f"{path}: disable-model-invocation and agents/openai.yaml disagree")

for name, plugin in skills.items():
    folder = CORE / plugin / "skills" / name
    for doc in folder.rglob("*.md"):
        text = doc.read_text()
        for link in re.findall(r"\]\((?!https?:|#|mailto:)([^)\s#]+)", text):
            # Links inside example code are illustrations when they have no file suffix.
            if Path(link).suffix == ".md" and not (doc.parent / link).exists():
                missing.add((name, link))
        for line in text.splitlines():
            if "Skill tool" in line:
                for ref in re.findall(r"[\"`]([a-z]+(?:-[a-z]+)*)[\"`]", line):
                    if ref not in skills:
                        missing.add((name, ref))

errors += [f"{s}: reference to missing {r}" for s, r in sorted(missing - KNOWN_MISSING)]
errors += [f"KNOWN_MISSING is stale: {s} -> {r}" for s, r in sorted(KNOWN_MISSING - missing)]

start = (CORE / "router/skills/start/SKILL.md").read_text()
table = dict(re.findall(r"^\| `([\w-]+)` \| `([\w-]+)` \|", start, re.M))
expected = {s: p for s, p in skills.items() if s != "start"}
for name in sorted(expected.keys() | table.keys()):
    if table.get(name) != expected.get(name):
        errors.append(
            f"start table: {name} is listed under {table.get(name)}, found in {expected.get(name)}"
        )

for line in (CORE / "tests/routing-cases.jsonl").read_text().splitlines():
    case = json.loads(line)
    for name in case["load"] + case["avoid"]:
        if name not in skills:
            errors.append(f"routing case {case['id']}: unknown skill {name}")

print("\n".join(errors) or f"ok: {len(skills)} skills")
sys.exit(bool(errors))
