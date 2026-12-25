---
name: start
description: "Recommend which harness skill best fits the user's demand. Advisory only: never runs the chosen skill. Use for /start, or when the user forgets a skill name or asks which skill to use."
---

The user describes what they want. Recommend the best-fitting skill. Do not run it.

## Steps

1. Discover skills. Use Glob and Read, not Bash. Read the `name:` and `description:` frontmatter of every `SKILL.md` matching `~/.claude/plugins/marketplaces/harness-plugins/core/*/skills/*/SKILL.md` (expand `~` to the home directory). A skill missing from the table below: judge it by its description and say the table is out of date.
2. Match the demand against the purposes below.
3. Reply in the format below.

## Purposes

Pick by what the user wants to get out of the skill.

| Skill | Purpose: use when the user wants to... |
| --- | --- |
| `restate` | check the agent understood their goal: it restates goals and problem back |
| `grill` | stress-test a plan or design through a relentless interview |
| `reframe` | find better words for what they build: expert and neighboring-field terms, then a rewritten description |
| `sharpen` | make a task deeper, not bigger, and get a rewritten prompt |
| `spec` | turn the conversation so far into a spec in the issue tracker, no interview |
| `tickets` | split a plan or spec into tickets with blocking edges, published to the tracker |
| `tdd` | build a feature or fix a bug test-first (red-green-refactor) |
| `bdd` | define behavior as shared Gherkin scenarios and drive it with an outer scenario loop plus TDD (Go, Java, TypeScript) |
| `frontend-design` | design or restyle UI with a distinctive visual direction instead of templated defaults |
| `verifier` | give a repo a project-local skill that drives the app like a user to prove behavior |
| `handoff` | compact the conversation into a document another agent can pick up |
| `explain` | get the agent's last message restated in plain language, no jargon |
| `learn` | be taught or quizzed on a topic until they master it |
| `correct` | stop repeated agent mistakes: turn each into architecture, type, lint, or test guards |
| `retro` | run a retrospective on the session and improve the agent's environment |
| `codify` | replace enforceable prose rules with code, types, lints, tests; prune the rest |
| `deepen` | find architecture deepening opportunities, see an HTML report, then grill on one |
| `blast-radius` | find what a change could break outside the diff, and prove the one safety fact by running code |

## Output

Exactly these bullets, nothing after the last one:

- **Top pick:** `/<skill>` (`<plugin>`). One line: the purpose it serves for this demand.
- **Runner-up:** `/<skill>`. One line: why it fits less.
- **Overlap note:** only when both picks serve similar purposes (e.g. `restate` vs `explain`). One line on the difference.

No text after the last bullet. Do not say you did not run the skill, do not comment on the table, do not describe discovery. Mention the table only to say it is out of date.

## Rules

- Advisory only. Never invoke the recommended skill, even if the user says "yes". Tell them to type the command.
- Ask one clarifying question only when the demand is truly ambiguous. Otherwise answer.
- If nothing fits, say so in one line and stop. Do not offer other help or force a match.
- If the demand needs two skills in order, Top pick is the first. Runner-up is the next step, labeled "then".
- If the user asks how `/start` works, answer in two sentences. Do not recommend a skill.
- Do not recommend `/start` itself.
