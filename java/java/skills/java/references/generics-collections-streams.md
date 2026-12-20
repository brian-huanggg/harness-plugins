Upstream: Google Java Style Guide (no published revision; text retrieved 2026-12-20); Effective Java, 3rd ed. (cited by item number); JSpecify user guide (retrieved 2026-12-20)

# Generics, collections and streams

- [lint:checkstyle:ArrayTypeStyle] Declare arrays Java-style, `String[] args`, not C-style `String args[]`. ([Google](https://google.github.io/styleguide/javaguide.html#s4.8.3.2-array-declarations))
- [lint:checkstyle:UpperEll] Write long literals with an uppercase `L`: `10L`. ([Google](https://google.github.io/styleguide/javaguide.html#s4.8.8-numeric-literals))
- [judgment] Do not use `Vector`. Use `ArrayList`, or a concurrent collection if you need thread safety.
  - Vector is a legacy synchronized list that newer classes replace. Not tagged because PMD deprecated and renamed `ReplaceVectorWithList`.
- [judgment] Do not use `Hashtable`. Use `HashMap` or `ConcurrentHashMap`.
  - Hashtable is a legacy synchronized map that newer classes replace. Not tagged because PMD rule names for it have shifted between versions.
- [lint:pmd:DoubleBraceInitialization] Do not initialize a collection with double-brace initialization. Use `List.of`, `Map.of` or a builder. ([PMD](https://pmd.github.io/pmd/pmd_rules_java_bestpractices.html#doublebraceinitialization))
  - It creates an anonymous subclass per site and captures the enclosing instance.
- [judgment] Never use raw types. Write `List<String>`, or `List<?>` if the element type is unknown. ([Effective Java Item 26](https://www.informit.com/store/effective-java-9780134685991))
  - A raw type turns off compile-time type checks.
- [judgment] Build immutable collections with `List.of`, `Set.of`, `Map.of` and `copyOf` (min Java 10 for `copyOf`). They reject nulls and cannot change. ([Effective Java Item 17](https://www.informit.com/store/effective-java-9780134685991))
  - Immutable values need no defensive copying and are safe to share across threads.
- [judgment] Declare variables and parameters by interface type (`List`, `Map`), not by implementation (`ArrayList`). ([Effective Java Item 64](https://www.informit.com/store/effective-java-9780134685991))
  - You can change the implementation without touching callers.
- [judgment] Copy a mutable collection on the way in and out of a class that stores it. ([Effective Java Item 50](https://www.informit.com/store/effective-java-9780134685991))
  - Callers could otherwise change your state behind your back.
- [judgment] Keep stream pipelines short and side-effect free. Use a plain loop when it reads better. Do not mutate outside state from `map` or `filter`. ([Effective Java Items 45 and 46](https://www.informit.com/store/effective-java-9780134685991))
  - Stream operations may be reordered or parallelized, so side effects there are bugs waiting to happen.
- [judgment] End a pipeline with `.toList()` when you do not need a mutable list (min Java 16). Use `Collectors.toList()` only on Java 17-compatible code that needs mutability, and say why. ([Effective Java Item 47](https://www.informit.com/store/effective-java-9780134685991))
  - `Stream.toList()` returns an unmodifiable list and is shorter.
- [judgment] Do not use parallel streams unless a measurement shows a win on a large, CPU-bound, splittable source. ([Effective Java Item 48](https://www.informit.com/store/effective-java-9780134685991))
  - Parallel streams share the common pool and can slow or stall the whole application.
- [judgment] Prefer method references to lambdas when they are shorter, and lambdas to anonymous classes. Use the standard `java.util.function` interfaces instead of new ones. ([Effective Java Items 42, 43 and 44](https://www.informit.com/store/effective-java-9780134685991))
  - Standard types are already known to readers and tools.
- [judgment] Use bounded wildcards on API parameters: `Collection<? extends E>` to read, `Collection<? super E>` to write. ([Effective Java Item 31](https://www.informit.com/store/effective-java-9780134685991))
  - It lets callers pass subtypes without casting.
- [judgment] Use `var` (min Java 10) only when the right side makes the type obvious. Never write `var list = new ArrayList<>();`, which infers `ArrayList<Object>`. ([JLS](https://docs.oracle.com/javase/specs/jls/se17/html/jls-14.html#jls-14.4))
  - `var` removes noise only when the type is already visible.

```java
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

final class Grouping {
  record Order(String customer, int cents) {}

  static Map<String, Integer> totalByCustomer(List<Order> orders) {
    return orders.stream()
        .collect(Collectors.groupingBy(Order::customer, Collectors.summingInt(Order::cents)));
  }

  static List<String> names(List<Order> orders, Function<Order, String> fn) {
    return orders.stream().map(fn).distinct().toList();
  }
}
```
