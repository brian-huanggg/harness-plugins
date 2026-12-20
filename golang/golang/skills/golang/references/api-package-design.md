Upstream: Google Go Style Guide (no published revision; text retrieved 2026-12-19); Uber Go Style Guide commit 1d60a91aa5e87d443002e23c21903c49489dbde5

# API and package design

- [lint:gochecknoglobals] Avoid mutable package-level variables. Pass dependencies in instead. Test files are exempt. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#avoid-mutable-globals))
- [lint:gochecknoinits] Do not write `init()` functions. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#avoid-init))
- [lint:forbidigo] Library code must not exit the process. Only `main` calls `os.Exit` or `log.Fatal*`. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#exit-in-main))
- [lint:depguard] Do not import `io/ioutil`. Use `io` and `os`. ([Google](https://google.github.io/styleguide/go/decisions#imports))
- [lint:revive] Exported names need doc comments, and package comments start with `Package name`. ([Google](https://google.github.io/styleguide/go/decisions#doc-comments))
- [lint:unparam] Remove parameters and results that are never used or always the same. ([Google](https://google.github.io/styleguide/go/best-practices#function-argument-lists))
- [lint:usestdlibvars] Use named constants from the standard library (`http.MethodGet`, `http.StatusOK`) instead of literals. ([Google](https://google.github.io/styleguide/go/decisions#literal-formatting))
- [lint:intrange] Use `for i := range n` instead of a counting loop once the module is on Go 1.22 or newer. Version-gated by `go.mod`. ([Go 1.22 release notes](https://go.dev/doc/go1.22#language))
- [lint:nolintlint] A `//nolint` comment names the specific linter and gives a reason: `//nolint:errcheck // best-effort cleanup`. ([nolintlint](https://github.com/golangci/golangci-lint/blob/main/pkg/golinters/nolintlint/README.md))
- [lint:gocritic] Fix common style and performance diagnostics gocritic reports, such as needless allocations and verbose constructs. ([Google](https://google.github.io/styleguide/go/best-practices))
- [judgment] Keep packages cohesive. Split by responsibility the reader can name, not by type (no `models`, `utils`). ([Google](https://google.github.io/styleguide/go/best-practices#package-size))
  - Large packages are fine when they have one purpose; tiny packages that always change together are not.
- [judgment] Define interfaces in the package that consumes them, not the one that implements them. ([Google](https://google.github.io/styleguide/go/decisions#interfaces))
  - The consumer knows which methods it needs, so interfaces stay small.
- [judgment] Do not define an interface before there is a real need such as multiple implementations or a test seam. ([Google](https://google.github.io/styleguide/go/decisions#interfaces))
  - Premature interfaces add indirection with no benefit.
- [judgment] Accept interfaces and return concrete types. ([Google](https://google.github.io/styleguide/go/best-practices#interfaces))
  - Returning structs lets callers use every method and lets you add methods without breaking them.
- [judgment] Avoid embedding types in exported structs. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#avoid-embedding-types-in-public-structs))
  - Embedding leaks the inner type's method set into your API.
- [judgment] Make the zero value useful where you can, and prefer `var s []T` over `[]T{}` for empty slices. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#nil-is-a-valid-slice))
  - A nil slice is valid for `len`, `append`, and `range`.
- [judgment] Copy slices and maps when you store or return them across a boundary. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#copy-slices-and-maps-at-boundaries))
  - Callers can otherwise mutate your internal state.
- [judgment] Use field names when initializing structs, except in tiny local test tables. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#use-field-names-to-initialize-structs))
  - Positional literals break when a field is added.
- [judgment] Start enums at one, unless zero is a meaningful default. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#start-enums-at-one))
  - It stops an unset value from looking like a valid choice.
- [judgment] Use `time.Time` and `time.Duration`, never raw integers, for moments and spans. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#use-time-to-handle-time))
  - Units are then part of the type.
- [judgment] Group imports as standard library first, then everything else, and rename imports only when needed. Dot imports are flagged by revive `dot-imports`. ([Google](https://google.github.io/styleguide/go/decisions#import-grouping))
  - The formatter sorts within groups; you only choose the groups.
- [judgment] Prefer `strconv` to `fmt` for simple conversions. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#prefer-strconv-over-fmt))
  - It is faster and clearer.
