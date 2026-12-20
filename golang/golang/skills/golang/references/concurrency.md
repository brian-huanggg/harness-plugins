Upstream: Google Go Style Guide (no published revision; text retrieved 2026-12-19); Uber Go Style Guide commit 1d60a91aa5e87d443002e23c21903c49489dbde5

# Concurrency

- [lint:contextcheck] Pass the caller's `context.Context` down to callees that accept one instead of creating a fresh background context. ([Google](https://google.github.io/styleguide/go/decisions#contexts))
- [lint:noctx] Build HTTP requests with a context (`http.NewRequestWithContext`). ([Google](https://google.github.io/styleguide/go/decisions#contexts))
- [lint:bodyclose] Close HTTP response bodies. ([Google](https://google.github.io/styleguide/go/best-practices#cleanup))
- [lint:copyloopvar] Do not copy the loop variable (`v := v`) once the module is on Go 1.22 or newer. Version-gated by the `go` directive in `go.mod`. ([Go blog](https://go.dev/blog/loopvar-preview))
- [lint:govet] Do not copy values that contain a mutex or other no-copy type, and pass them by pointer. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#zero-value-mutexes-are-valid))
- [lint:revive] Make `ctx` the first parameter, named `ctx` (`context-as-argument`). Not checked: never store a context in a struct. ([Google](https://google.github.io/styleguide/go/decisions#contexts))
  - A context describes one call tree; storing it hides lifetimes.
- [judgment] Every goroutine must have a clear owner and a defined way to stop. Do not fire and forget. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#dont-fire-and-forget-goroutines))
  - Leaked goroutines hold memory and can race with shutdown.
- [judgment] Wait for goroutines to exit before returning from the function that started them, with `sync.WaitGroup` or `errgroup`. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#wait-for-goroutines-to-exit))
  - Tests and shutdown paths otherwise see half-finished work.
- [judgment] Keep channel buffers at zero or one unless you can justify a larger size. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#channel-size-is-one-or-none))
  - A large buffer hides backpressure problems.
- [judgment] Document concurrency safety on types and methods when it is not obvious; reads count as unsafe by default. ([Google](https://google.github.io/styleguide/go/best-practices#documentation-conventions-concurrency))
  - Callers cannot tell which operations are safe to run in parallel unless you say so.
- [judgment] Use the zero value of `sync.Mutex`; do not allocate a pointer to one, and do not embed it in exported structs. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#zero-value-mutexes-are-valid))
  - Embedding exposes `Lock` and `Unlock` as public API.
- [judgment] Use typed atomics (`atomic.Int64`, `atomic.Bool`) instead of raw integer atomics. Uber recommends a typed wrapper for the same reason. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#use-gouberorgatomic))
  - Typed atomics prevent accidental non-atomic access.
- [judgment] Do not start goroutines in `init` or in package-level variable initializers. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#no-goroutines-in-init))
  - Importing a package must not start background work.
- [judgment] Prefer synchronous functions and let callers add concurrency. ([Google](https://google.github.io/styleguide/go/decisions#synchronous-functions))
  - Synchronous APIs are easier to test and compose.
