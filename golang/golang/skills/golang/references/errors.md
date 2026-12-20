Upstream: Google Go Style Guide (no published revision; text retrieved 2026-12-19); Uber Go Style Guide commit 1d60a91aa5e87d443002e23c21903c49489dbde5

# Errors

- [lint:errcheck] Never ignore a returned error. Handle it, return it, or assign it to `_` with a comment. ([Google](https://google.github.io/styleguide/go/decisions#handle-errors))
- [lint:errorlint] Use `errors.Is` and `errors.As`, not `==` or type assertions, and wrap with `%w`. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#error-wrapping))
- [lint:nilerr] Do not return `nil` when you hold a non-nil error, or an error when you checked it was nil. ([Google](https://google.github.io/styleguide/go/decisions#returning-errors))
- [lint:errname] Name sentinels `ErrXxx` and custom error types `XxxError`. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#error-naming))
- [lint:forbidigo] Do not call `os.Exit` or `log.Fatal*` outside `main`. Return an error. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#exit-in-main))
- [lint:forbidigo] Do not use `panic` for ordinary failures. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#dont-panic))
- [lint:depguard] Do not import `github.com/pkg/errors`. Use the standard `errors` package and `fmt.Errorf` with `%w`. ([Google](https://google.github.io/styleguide/go/best-practices#error-structure))
- [judgment] Return `error` as the last result, and return it as the `error` interface type, not a concrete type. ([Google](https://google.github.io/styleguide/go/decisions#returning-errors))
  - A concrete nil pointer stored in an `error` is non-nil, which produces hard-to-find bugs.
- [judgment] Handle each error once: either log it or return it, not both. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#handle-errors-once))
  - Logging and returning produces duplicate noise as the error climbs the stack.
- [judgment] Add context when wrapping, but do not repeat what the wrapped error already says, and avoid "failed to" prefixes. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#error-wrapping))
  - Messages stack up; short context reads like a path (`open config: parse: ...`).
- [judgment] Choose `%w` only when callers may inspect the cause. Use `%v` to hide an implementation detail. ([Google](https://google.github.io/styleguide/go/best-practices#adding-information-to-errors))
  - Wrapping makes the cause part of your API contract.
- [judgment] Place `%w` at the end of the format string. ([Google](https://google.github.io/styleguide/go/best-practices#placement-of-w-in-errors))
  - Chains then read from the outermost context to the root cause.
- [lint:revive] Handle the error branch first and keep the normal path unindented; no `else` after `return` (`indent-error-flow`, `superfluous-else`). ([Google](https://google.github.io/styleguide/go/decisions#indent-error-flow))
  - It keeps the success path readable top to bottom.
- [judgment] Use the comma-ok form for type assertions that can fail. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#handle-type-assertion-failures))
  - A single-value assertion panics on mismatch.
- [judgment] Do not compare errors by their message text. ([Google](https://google.github.io/styleguide/go/decisions#error-strings))
  - Messages are for humans and may change; compare with sentinels or types.
- [lint:revive] Error strings start lowercase and have no trailing punctuation (`error-strings`). ([Google](https://google.github.io/styleguide/go/decisions#error-strings))
  - They are usually embedded in longer messages.
