---
name: start
description: "Single entry point: take any demand, pick the lightest skill or flow that fits, and carry it out. Use for /start."
argument-hint: "What you want done, or a ticket reference"
disable-model-invocation: true
allowed-tools: Read(~/.claude/plugins/**), Read(~/.claude/skills/**), Read(~/.agents/skills/**)
---

# Start

The user says what they want. Pick the route, say it briefly, then do the work. They should never need to know another skill's name.

## 1. Pick the route

Judge by intent first, then by how much is undecided and how costly a mistake is. Size alone decides nothing: a one-line change can be risky and a huge rename can be mechanical. Look at the code when the demand is about code.

| Demand | Route |
| --- | --- |
| Matches one purpose in the skill table | that skill alone |
| Clear change, feature or bug, or a ticket reference | `implement` |
| A decision that changes what gets built is still open | `grill`, then `implement` |
| The user cannot name the problem itself | `reframe`, then `grill` |
| Too big for one session | `grill` if decisions are open, then `spec`, then `tickets`, then stop |
| A change whose effects outside the diff are unclear | add `blast-radius` after `implement` |

- Prefer the lighter route when two fit. Most demands are just `implement`, which itself decides whether tests are worth it.
- For a ticket, load `implement` right away: it fetches the ticket and handles blockers.
- Look up facts yourself. Ask one question only when the answer would change the route.
- The user's word wins: "just do it", "no tests" or "let's discuss first" overrides the table.
- With no demand, use the conversation. If that is empty too, ask what they want to do.
- If they only ask which skill fits, or how `/start` works, answer in two sentences and run nothing.

## 2. Open

Write the opening in the user's language before you load the first skill, then continue without waiting for approval.

Text between tool calls may never reach the user. So when the flow first stops for them, with `grill`'s questions or `tdd`'s seams, that message starts with the opening again, above whatever the skill's own format asks for.

- **Small and clear, or a ticket:** one line with what you will do.
- **Ordinary feature or bug:** three lines.
  - **Goal:** the outcome they need, including what you inferred. Do not paraphrase the request: a restatement that adds nothing cannot expose a misunderstanding.
  - **Approach:** based on code you have read. If the cause is unknown, say how you will find it instead of guessing a fix.
  - **Flow:** the skills in order, and why.
- **Large or vague:** three lines, then `grill` does the confirming.
  - **Goal:** as above.
  - **Undecided:** the decisions that shape the work.
  - **Flow:** every step to the end, such as "`grill` → `spec` → `tickets`, then stop; each ticket gets its own session".

Do not list skills you rejected or show scores.

## 3. Run

Load each skill by reading its `SKILL.md` when its step begins, and follow it as if the user had started it. Do not start it with a skill tool: most are user-only and would be refused.

Find the file from this skill's base directory. Take the first case that applies:

1. **Source checkout** (the base directory ends in `core/router/skills/start`): `../../../<plugin>/skills/<skill>/SKILL.md`.
2. **Installed plugin with a record** (`../../../../../../installed_plugins.json` exists): `skills/<skill>/SKILL.md` under the `installPath` of `<plugin>@harness-plugins`. With several entries, prefer the one for this project, then `user`. A plugin the record does not list is not installed, even if its files are still on disk.
3. **Installed plugin without a record** (the base directory is `.../harness-plugins/router/<version>/skills/start`): `../../../../<plugin>/<version>/skills/<skill>/SKILL.md`, same version only.
4. **Copied by hand** (anything else): `../<skill>/SKILL.md`, then `.claude/skills/` and `.agents/skills/` in the project, then in the home directory.

Do not search wider: old versions stay on disk and look valid. If the skill is not there, stop and tell the user to install its plugin, with `/plugin install <plugin>@harness-plugins` in Claude Code or `codex plugin add <plugin>@harness-plugins` in Codex. If the file cannot be read, say so and stop. Never improvise a skill from memory.

- Resolve a skill's relative links from its own folder.
- Keep every confirmation the skill asks for. Add none of your own between steps.
- If the route turns out wrong, say why in one line and switch.
- After `tickets`, stop. Name the tickets that can start now and tell the user to open a new session with `/start <ticket>`.

## Skills

| Skill | Plugin | Purpose: the user wants to... |
| --- | --- | --- |
| `restate` | `spec` | check the agent understood their goal |
| `grill` | `spec` | stress-test a plan or settle open decisions through an interview |
| `reframe` | `spec` | find the expert words for what they are building |
| `sharpen` | `spec` | get a deeper, not bigger, version of a task as a rewritten prompt |
| `spec` | `spec` | turn the conversation so far into a spec in the tracker |
| `tickets` | `spec` | split a plan or spec into tickets with blocking edges |
| `implement` | `implement` | build a ticket, feature, fix or small change |
| `tdd` | `implement` | build something explicitly test-first |
| `bdd` | `implement` | define behavior as Gherkin scenarios shared across services |
| `codebase-design` | `implement` | design a module's interface or decide where a seam goes |
| `frontend-design` | `implement` | design or restyle UI with a distinctive visual direction |
| `verifier` | `implement` | give a repo a skill that drives the app like a user to prove behavior |
| `handoff` | `implement` | write up the conversation for another agent to continue |
| `explain` | `implement` | get the last message again in plain language |
| `learn` | `implement` | be taught or quizzed on a topic until they master it |
| `correct` | `review` | stop mistakes agents keep repeating in this repo |
| `retro` | `review` | look back on a session and improve the agent's environment |
| `codify` | `review` | replace prose rules with code, types, lints and tests |
| `deepen` | `review` | find architecture improvements across a codebase |
| `blast-radius` | `review` | find what a change could break elsewhere, with proof |
