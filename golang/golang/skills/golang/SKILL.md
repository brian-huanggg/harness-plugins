---
name: golang
description: Idiomatic Go guidance following Google's Go Style Guide, with Uber's guide for gaps. Use when writing, editing, reviewing, or testing Go code (.go files, go.mod), including naming, errors, concurrency, tests, package and API design.
---

# Go guidance

Guidance for writing Go. Enforcement is split: hooks format each edited file and run golangci-lint when you try to stop. This skill covers what a linter cannot check.

## Ground rules

- **Source precedence.** Google's Go Style Guide is the standard. Use Uber's Go Style Guide only where Google is silent.
- **The repo wins.** If the repository already has a convention (for example it uses testify or `pkg/errors`, or its own lint config), follow it. Never mix styles inside one repo.
- **Follow the module's `go` directive.** Check `go.mod` before using newer features. Rules that need a newer Go version are marked as version-gated.
- Read only the references your task needs.

## Rule tags

- `[lint:<linter>]`: golangci-lint enforces this through the hooks. Do not reason about it. Fix what the hook reports.
- `[judgment]`: no tool checks this. Apply your own judgment, using the short explanation under the rule.

## Conflicts between Google and Uber

| Rule | Winner | Reason |
| --- | --- | --- |
| Test assertions | Google: standard `testing` with `go-cmp`, no testify | Google rejects assertion libraries because failure messages and control flow should stay in the test. |
| Configuring constructors | Option structs by default; functional options only for many optional settings | Google prefers plain option structs; Uber's functional options add machinery that few APIs need. |
| `init()` | Avoid it (Uber, enforced by `gochecknoinits`) | Google is silent. Uber's rule is stricter and checkable, so it fills the gap. |

## References

- [naming](references/naming.md): identifiers, packages, receivers, initialisms.
- [errors](references/errors.md): returning, wrapping, naming, and handling errors.
- [concurrency](references/concurrency.md): goroutines, channels, contexts, mutexes.
- [testing](references/testing.md): test structure, helpers, comparisons, parallelism.
- [bdd](references/bdd.md): godog, shared Gherkin features, strict runs.
- [api-package-design](references/api-package-design.md): package layout, exported API, interfaces, globals.
- [patterns](references/patterns.md): idiomatic patterns: options, interfaces, errors, errgroup, shutdown, dependencies.
