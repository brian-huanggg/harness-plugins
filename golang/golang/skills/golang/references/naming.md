Upstream: Google Go Style Guide (no published revision; text retrieved 2026-12-19); Uber Go Style Guide commit 1d60a91aa5e87d443002e23c21903c49489dbde5

# Naming

Tags: `[lint:<linter>]` is enforced by hooks; `[judgment]` needs your judgment.

- [lint:errname] Name sentinel error variables `ErrXxx` and error types `XxxError`. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#error-naming))
- [lint:revive] Exported identifiers need doc comments that start with the identifier's name, and names must not use underscores or stutter badly. ([Google](https://google.github.io/styleguide/go/decisions#doc-comments))
- [lint:revive] Use MixedCaps, never underscores, for multi-word names (`var-naming`). ([Google](https://google.github.io/styleguide/go/guide#mixed-caps))
  - Go's convention is visual consistency across all code, so even constants and test names use MixedCaps.
- [lint:revive] Keep initialisms in one case: `URL`, `ID`, `HTTP` or `url`, `id`, `http`, never `Url` (`var-naming`). ([Google](https://google.github.io/styleguide/go/decisions#initialisms))
  - A reader should not have to guess how an acronym is cased.
- [judgment] Package names are short, lowercase, one word, with no underscores, and not generic like `util` or `common`. ([Google](https://google.github.io/styleguide/go/decisions#package-names))
  - The package name is part of every call site, so a vague name makes every call vague.
- [judgment] Do not repeat the package name in exported identifiers: `user.New`, not `user.NewUser`. ([Google](https://google.github.io/styleguide/go/best-practices#package-size))
  - Callers always see the qualifier, so repeating it adds length without meaning.
- [lint:revive] Name receivers with one or two letters taken from the type, and use the same name for every method (`receiver-naming`). ([Google](https://google.github.io/styleguide/go/decisions#receiver-names))
  - A consistent short name keeps method bodies compact and recognizable.
- [judgment] Name variables by scope: short names in small scopes, descriptive names when the scope is large. ([Google](https://google.github.io/styleguide/go/decisions#variable-names))
  - The cost of a terse name grows with the distance between declaration and use.
- [judgment] Omit `Get` from getters: `Owner()`, not `GetOwner()`. ([Google](https://google.github.io/styleguide/go/decisions#getters))
  - Go reads better without the verb prefix, and `Set` stays only on setters.
- [lint:revive] Do not shadow predeclared names such as `error`, `len`, `string`, or `new` (`redefines-builtin-id`). ([Uber](https://github.com/uber-go/guide/blob/master/style.md#avoid-using-built-in-names))
  - Shadowing compiles but causes confusing bugs later.
- [judgment] Name unexported package-level globals with a leading `_` only when Uber's convention is already used in the repo. ([Uber](https://github.com/uber-go/guide/blob/master/style.md#prefix-unexported-globals-with-_))
  - Google is silent; follow the repo.
