---
name: implement
description: "Implement a ticket, a spec, or a described change with only as much process as its risk needs: edit directly, tdd, or bdd. Use for /implement."
argument-hint: "A ticket reference, or what to change"
disable-model-invocation: true
---

# Implement

Build the work the user described. Start with the lightest level that is safe.

## 1. Get the work

- **A ticket or spec reference:** fetch it, its comments and its parent spec, then state its title. Use `bd show <id>` when `.beads/` exists, the file itself for local tickets (`.scratch/<feature>/issues/`), otherwise the tracker the reference or project docs name. If the reference is ambiguous, ask.
- **A blocked ticket:** if a ticket it depends on is still open, name the blocker and stop.
- **A spec with several tickets:** do one ticket, the first unblocked one. Each ticket gets its own session.
- **A described change:** use the conversation.

## 2. Pick the level

Read the code you will change first, then pick.

| Level | Pick it when | How |
| --- | --- | --- |
| **Direct** (default) | The change is clear and small, and a mistake would be easy to see and undo | Edit. Add no tests and ask no questions |
| **`tdd`** | Any one holds: the logic has several branches or edge cases; a mistake would go unnoticed (money, permissions, data); the bug has come back before; the user or ticket asks for tests | Read [tdd](../tdd/SKILL.md) and follow it |
| **`bdd`** | Another service or consumer depends on the behavior (API, event, CLI contract), or the ticket names a Gherkin scenario | Read [bdd](../bdd/SKILL.md) and follow it |

- The user's word wins: "no tests" means direct, "test-first" means `tdd`.
- Seams or scenarios already agreed in the ticket, spec or conversation count as confirmed. Do not ask again.
- For a bug with an unknown cause, reproduce it and find the cause before you pick.
- If direct work turns out riskier than it looked, say why in one line and move up a level.

## 3. Finish

1. Run the checks the repo already has for the code you touched: typecheck, lint, existing tests. After `tdd` or `bdd`, also run the full suite once. Adding no tests never means skipping this step.
2. For a ticket, go through every acceptance criterion and say whether it is met and what shows it.
3. Report what changed, which checks ran and their results. If there was nothing to run, say so.

Do not commit, push, or close the ticket unless the user asks.
