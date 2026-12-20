# Keeping languages in agreement

The same `.feature` file runs in several languages. The risk is drift: two services read one sentence differently and both pass.

## Done means every owner is green

A scenario is done when each service tagged for it passes, in CI, from a clean checkout. Passing in one language and leaving the rest undefined is not done. Report which languages ran and which scenarios each ran.

## Preventing drift

- **Share step text, not code.** The sentence is the contract. If the Go and Java steps for `the order total is 90.00` check different things, fix the weaker one.
- **Assert the same observable.** Each language checks the same response field, event, or exit code. The check is spelled out in the step's own language, but its target matches.
- **Undefined and pending steps fail the build.** Configure each runner strict: godog needs `Strict: true` (off by default); Cucumber-JVM 7 and later and cucumber-js fail on undefined steps by default, so do not turn that off.
- **Run the whole shared set in CI** per service, not only changed files, so a rename in the shared file breaks every owner at once.
- **Do not fork a feature.** When one service needs different behavior, change the scenario through the user and the tags, never a private copy.

## cucumber-js (TypeScript) until a TypeScript plugin exists

- Config: `paths` the shared features, `import` the steps directory, `tags` set to `@ts and not @wip`, `format` including `message` or `json` for CI.
- Steps use async functions and a `World` class for per-scenario state; drive the service through its public HTTP or event boundary.
- Keep step text identical to the Go and Java steps.

## When a scenario fits only one language

Tag it for that language only, and say why in the feature description. Examples: a CLI that exists in one service, or an adapter private to one runtime.
