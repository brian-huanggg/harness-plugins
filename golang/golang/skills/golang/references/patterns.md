Upstream: Google Go Style Guide (no published revision; text retrieved 2026-12-19); Uber Go Style Guide commit 1d60a91aa5e87d443002e23c21903c49489dbde5

# Idiomatic patterns

Idiomatic Go only. Do not bring in class-style design-pattern catalogs.

- [judgment] Configure with an option struct by default: a plain exported struct passed to the constructor. ([Google](https://google.github.io/styleguide/go/best-practices#option-structure))
  - It is explicit, documents itself, and needs no extra types.
- [judgment] Use functional options only when there are many optional settings that grow over time. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#functional-options))
  - Functional options cost an option type and a function per setting, so reserve them for wide, evolving APIs.
- [judgment] Define interfaces where they are consumed, keep them small, and let concrete types satisfy them implicitly. ([Google](https://google.github.io/styleguide/go/decisions#interfaces))
  - The consumer decides what it needs, so the producer stays free of coupling.
- [judgment] Accept interfaces, return structs. ([Google](https://google.github.io/styleguide/go/best-practices#interfaces))
  - Concrete returns keep the full API available to callers.
- [lint:revive] Put `ctx context.Context` first in every function that blocks, does I/O, or may be canceled. ([Google](https://google.github.io/styleguide/go/decisions#contexts))
  - A uniform position makes call sites predictable.
- [judgment] Use the three error styles deliberately. ([Google](https://google.github.io/styleguide/go/best-practices#error-handling))
  - **Wrapping:** add context with `fmt.Errorf("...: %w", err)` when callers need only the cause chain.
  - **Sentinel:** `var ErrNotFound = errors.New("not found")` for a fixed condition callers test with `errors.Is`.
  - **Custom type:** a `XxxError` struct when callers need data from the error, retrieved with `errors.As`.
- [judgment] Use `errgroup.Group` to run related goroutines, collect the first error, and cancel the rest through its context. ([Google](https://google.github.io/styleguide/go/best-practices#concurrency))
  - It replaces hand-rolled WaitGroup, error channel, and cancel plumbing.
- [judgment] Bound parallelism with `errgroup.SetLimit` or a fixed pool of workers reading from a channel. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#dont-fire-and-forget-goroutines))
  - Unbounded goroutine fan-out can exhaust memory, file descriptors, or downstream capacity.
- [judgment] Shut down gracefully: derive the root context from `signal.NotifyContext`, stop accepting work, drain in-flight work with a deadline, then return from `main`. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#exit-in-main))
  - Keep exit logic in `main` and let `run(ctx) error` return errors so deferred cleanup runs.
- [judgment] Pass dependencies through constructors (`NewService(db, logger)`), not package globals or `init`. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#avoid-mutable-globals))
  - Explicit dependencies make wiring visible and tests simple.
- [judgment] Keep `main` thin: parse flags, build dependencies, call `run`, and exit once. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#exit-in-main))
  - Everything else becomes testable.
- [judgment] Verify interface compliance at compile time with `var _ Iface = (*Impl)(nil)` only when the type is otherwise unused as that interface. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#verify-interface-compliance))
  - It catches drift early. The blank identifier at package level is allowed because it is not mutable state.
