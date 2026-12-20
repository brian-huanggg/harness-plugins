Upstream: Effective Java, 3rd ed. (cited by item number); JDK documentation and JEPs (retrieved 2026-12-20); Google Java Style Guide (no published revision; text retrieved 2026-12-20)

# API and package design

- [lint:checkstyle:AvoidStarImport] Do not use wildcard imports, including static ones. ([Google](https://google.github.io/styleguide/javaguide.html#s3.3.1-wildcard-imports))
- [lint:checkstyle:OverloadMethodsDeclarationOrder] Keep overloads of a method together, with nothing between them. ([Google](https://google.github.io/styleguide/javaguide.html#s3.4.2.1-overloads-never-split))
- [lint:checkstyle:MultipleVariableDeclarations] Declare one variable per declaration. ([Google](https://google.github.io/styleguide/javaguide.html#s4.8.2.1-variables-per-declaration))
- [judgment] Organize packages by feature (`orders`, `billing`), not by layer (`controllers`, `services`, `repositories`).
  - Feature packages keep related code together and let most types be package-private.
- [judgment] Do not create catch-all packages or classes named `util`, `common`, `helper` or `misc`. Put the code with the feature that owns it.
  - Catch-all packages grow without bound and couple everything to them.
- [judgment] Keep the public surface small. Make a type `public` only when code outside its package must use it, and mark everything else package-private. For a library, hide internals in a non-exported or `internal` package. ([Effective Java Item 15](https://www.informit.com/store/effective-java-9780134685991))
  - Every public member is a compatibility promise.
- [judgment] Do not extract an interface for a class with one implementation and no real boundary. Add one when a second implementation exists, or to isolate an external system.
  - A premature interface doubles the files to change and tells readers nothing. Effective Java Item 20 prefers interfaces to abstract classes; it does not ask for an interface per class.
- [judgment] Keep method signatures short: at most about 4 parameters. Group related ones into a record. Avoid boolean flag parameters; use an enum or two methods. ([Effective Java Item 51](https://www.informit.com/store/effective-java-9780134685991))
  - Calls like `send(true, false)` cannot be read at the call site.
- [judgment] Prefer a static factory with a descriptive name over several constructors that differ only by parameter types. ([Effective Java Item 1](https://www.informit.com/store/effective-java-9780134685991))
  - Names say what the overloads cannot.
- [judgment] Validate arguments at the public boundary and fail fast with a clear message. Document thrown exceptions in Javadoc. ([Effective Java Item 49](https://www.informit.com/store/effective-java-9780134685991))
  - Early failures point to the caller.
- [judgment] Return immutable or defensively copied data from public methods. Do not hand out internal mutable collections. ([Effective Java Item 50](https://www.informit.com/store/effective-java-9780134685991))
  - Otherwise any caller can break your invariants.
- [judgment] Use enums, not `int` or `String` constants, for fixed sets of values. Use `EnumMap` and `EnumSet` for enum keys. ([Effective Java Items 34 and 37](https://www.informit.com/store/effective-java-9780134685991))
  - The compiler then checks every use.
- [judgment] Write Javadoc for every public type and member that is not obvious, with a one-sentence summary first. Skip it for `@Override` methods and trivial accessors. ([Google](https://google.github.io/styleguide/javaguide.html#s7.3-javadoc-where-required))
  - Javadoc is the contract; restating the name adds noise.

```java
import java.util.List;

record SearchRequest(String query, int limit, SortOrder order) {
  enum SortOrder { RELEVANCE, NEWEST }

  SearchRequest {
    if (limit <= 0) {
      throw new IllegalArgumentException("limit must be positive: " + limit);
    }
  }

  static SearchRequest newest(String query) {
    return new SearchRequest(query, 20, SortOrder.NEWEST);
  }
}

interface SearchClient {
  List<String> search(SearchRequest request);
}
```
