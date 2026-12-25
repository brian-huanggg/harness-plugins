#!/usr/bin/env python3
"""Static checks for the core skills: metadata, references and routing cases.

tests/test_skills.py covers the /start table and the Codex settings.
"""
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

for line in (CORE / "tests/routing-cases.jsonl").read_text().splitlines():
    case = json.loads(line)
    for name in case["load"] + case["avoid"]:
        if name not in skills:
            errors.append(f"routing case {case['id']}: unknown skill {name}")

print("\n".join(errors) or f"ok: {len(skills)} skills")
sys.exit(bool(errors))
