---
name: bdd
description: Behavior-driven development with Gherkin shared across services and languages (Go, Java, TypeScript). Use when a feature has acceptance criteria, an API or event contract spans services, or the user mentions BDD, Gherkin, a `.feature` file, Given/When/Then, godog or Cucumber.
---

# Behavior-Driven Development

BDD is the outer loop around [tdd](../tdd/SKILL.md). A **scenario** states one behavior in Gherkin, and it fails until the feature works. `tdd` then builds the code that turns it green, one unit at a time.

```text
scenario red ──► tdd cycle ──► tdd cycle ──► … ──► scenario green
 (outer loop)     (inner loop: red → green, repeat)
```

Features live in one shared directory and every service that owns the behavior runs the same file. Each language keeps only its own step definitions. See [layout.md](layout.md).

## When to use it

- **Use BDD** when the behavior crosses a boundary others depend on: an HTTP API, an event, a CLI, or a contract between services. Also use it when the spec lists acceptance criteria.
- **Skip BDD, use `tdd` alone** for internal logic, refactors, and bug fixes whose cause is inside one module. A scenario there only adds glue.

If unsure, ask: "Would a service in another language need to agree on this behavior?" Yes means BDD.

## The loop

1. **Find the scenarios.** Take them from the spec's Acceptance Scenarios, the ticket, or the user. Never invent behavior the user did not ask for. When none exist, draft them and confirm with the user before writing any code, the same way `tdd` confirms seams.
2. **Write the `.feature` file** under the shared directory, following [gherkin.md](gherkin.md).
3. **Run it and watch it fail** for the right reason: undefined steps first, then an assertion failing against missing behavior. A scenario that passes on the first run proves nothing.
4. **Implement step definitions** in the language that owns the behavior. Steps drive the real public boundary and contain no business logic.
5. **Drop into `tdd`** for the code behind the failing step. One failing step at a time, one red → green cycle per unit.
6. **Scenario green**, then run the whole feature set for that service, not only the new file.
7. **Repeat** for the next scenario. One scenario per slice, the same shape as a tracer-bullet ticket.

Refactoring stays out of the loop, as in `tdd`.

## Rules

- **Scenarios describe behavior, not implementation.** No function names, class names, SQL, or UI selectors in a `.feature` file.
- **One owner per step definition.** A step is implemented once per language that runs the scenario, and the wording must not change between languages.
- **Never weaken a scenario to make it pass.** If the behavior is wrong, change the code. If the scenario is wrong, change it with the user, in the shared file, and re-run every language.
- **Do not claim done on a subset.** The work is done when every language tagged for the scenario is green. See [cross-language.md](cross-language.md).

## Language references

- Go: `bdd.md` in the `golang` skill references (godog).
- Java: `bdd.md` in the `java` skill references (Cucumber-JVM), plus the `spring` skill for Spring Boot wiring.
- TypeScript: [cross-language.md](cross-language.md) lists the cucumber-js settings until a TypeScript plugin exists.
