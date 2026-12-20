Upstream: Google Go Style Guide (no published revision; text retrieved 2026-12-19); Uber Go Style Guide commit 1d60a91aa5e87d443002e23c21903c49489dbde5

# Testing

- [lint:depguard] Do not import `github.com/stretchr/testify`. Use the standard `testing` package with `go-cmp`. ([Google](https://google.github.io/styleguide/go/decisions#assertion-libraries))
- [lint:thelper] Test helpers call `t.Helper()` first and take `*testing.T` as the first parameter. ([Google](https://google.github.io/styleguide/go/decisions#mark-test-helpers))
- [lint:tparallel] Use `t.Parallel()` consistently between a test and its subtests. ([tparallel](https://github.com/moricho/tparallel); Google and Uber are silent)
- [lint:copyloopvar] In table tests, do not re-copy the loop variable before `t.Run` once the module is on Go 1.22 or newer. Version-gated by `go.mod`. ([Go blog](https://go.dev/blog/loopvar-preview))
- [judgment] Compare whole values with `cmp.Diff(want, got)` and print the diff, instead of field-by-field assertions. ([Google](https://google.github.io/styleguide/go/decisions#compare-full-structures))
  - One comparison shows every difference at once and survives struct changes.
- [judgment] Failure messages name the function, the inputs, then got and want in that order: `Func(x) = got, want want`. ([Google](https://google.github.io/styleguide/go/decisions#identify-the-function))
  - A failure should be understandable without opening the test source.
- [judgment] Use `t.Error` to keep going and `t.Fatal` only when later steps cannot run. ([Google](https://google.github.io/styleguide/go/decisions#keep-going))
  - Reporting every failure in one run saves debugging round trips.
- [judgment] Use table-driven tests when cases share logic, with a `name` field and subtests via `t.Run`; Google treats tables as optional, so skip them when cases differ in logic. ([Google](https://google.github.io/styleguide/go/decisions#table-driven-tests))
  - Do not build tables that need conditionals inside the loop; write separate tests instead.
- [judgment] Never call `t.Fatal` from a goroutine other than the test's own. ([Google](https://google.github.io/styleguide/go/best-practices#t-fatal-goroutine))
  - `FailNow` only stops the calling goroutine and can leave the test running.
- [judgment] Prefer real implementations or small fakes over mocking frameworks. ([Google](https://google.github.io/styleguide/go/best-practices#test-double-and-helper-packages))
  - Fakes keep tests behavior-focused rather than call-focused.
- [judgment] Test helpers report setup failures with `t.Fatal` rather than returning errors the caller must remember to check. ([Google](https://google.github.io/styleguide/go/best-practices#test-helper-error-handling))
  - Setup code should stay simple enough to trust.
- [judgment] Make tests hermetic and deterministic: no sleeping for synchronization, no shared global state. ([Google](https://google.github.io/styleguide/go/decisions#test-structure))
  - Flaky tests teach people to ignore failures.
