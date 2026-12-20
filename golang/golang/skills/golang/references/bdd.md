Upstream: godog documentation (https://github.com/cucumber/godog, retrieved 2026-12-20); Cucumber Gherkin reference (https://cucumber.io/docs/gherkin/reference/); Google Go Style Guide (no published revision)

# BDD with godog

Shared Gherkin features are written and tagged by the `bdd` skill in the `implement` plugin. This file covers only what Go adds. Load that skill first.

- [judgment] Use godog (`github.com/cucumber/godog`) for scenarios that live in the shared features directory. For scenarios that stay inside this service, plain table tests are enough and need no Gherkin. ([godog](https://github.com/cucumber/godog))
  - godog is the Cucumber implementation that reads the same `.feature` files as the Java and TypeScript services.
- [judgment] Run godog from an ordinary `go test` through `godog.TestSuite`, with `Options.TestingT` set to `t`, `Paths` set to the shared features directory, `Tags` set to `@go && ~@wip`, and `Strict: true`. ([godog](https://github.com/cucumber/godog#running-godog-with-go-test))
  - `go test` stays the single entry point, and an undefined or pending step fails the run instead of being skipped.
- [judgment] Do not copy `.feature` files into the module. Point `Paths` at the shared directory with a relative path. ([godog](https://github.com/cucumber/godog#running-godog-with-go-test))
  - Copies drift from the contract the other services run.
- [judgment] Register steps with `ScenarioContext.Step` and write the pattern as an anchored regular expression, such as `^the order total is (\d+\.\d{2})$`. Keep the step text identical to the other languages. ([godog](https://github.com/cucumber/godog#step-definitions))
  - Anchors stop one step from matching another's longer sentence.
- [judgment] Keep per-scenario state in a struct created in a `Before` hook and carry it through `context.Context`, not in package-level variables. ([godog](https://github.com/cucumber/godog#scenario-hooks))
  - Package state leaks between scenarios and breaks parallel runs.
- [judgment] Make steps thin: each step calls the service through its public boundary (an HTTP client against `httptest.Server`, or a real binary) and compares with `go-cmp`. Put no business logic in a step. ([Google](https://google.github.io/styleguide/go/best-practices#test-double-and-helper-packages))
  - Logic in steps is untested logic that decides whether the scenario passes.
- [judgment] Return an error from a step to fail it, and `godog.ErrPending` only while implementing. Never leave a pending step committed. ([godog](https://github.com/cucumber/godog#step-definitions))
  - With strict mode, a pending step fails the build, which is the intent.
- [judgment] Build `Given` state through the public boundary, using the same fixtures other tests use, not by writing to another service's store. ([Cucumber](https://cucumber.io/docs/bdd/better-gherkin/))
  - It keeps the scenario text valid for every language.

```go
func TestFeatures(t *testing.T) {
	suite := godog.TestSuite{
		ScenarioInitializer: InitializeScenario,
		Options: &godog.Options{
			Format:   "pretty",
			Paths:    []string{"../../specs/features"},
			Tags:     "@go && ~@wip",
			Strict:   true,
			TestingT: t,
		},
	}
	if suite.Run() != 0 {
		t.Fatal("non-zero status returned, failed to run feature tests")
	}
}
```
