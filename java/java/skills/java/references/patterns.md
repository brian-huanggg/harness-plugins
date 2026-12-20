Upstream: Effective Java, 3rd ed. (cited by item number); JDK documentation and JEPs (retrieved 2026-12-20); Google Java Style Guide (no published revision; text retrieved 2026-12-20)

# Idiomatic patterns

Modern Java idioms only. Do not bring in a Gang-of-Four catalog.

- [judgment] Do not add speculative abstraction. Ban: an interface with one implementation, `AbstractFooFactoryImpl`, a factory of factories, a service that only delegates to another, and `Manager` or `Helper` wrappers. Add a layer only when it holds logic or a real boundary.
  - Each unneeded layer is code to read, test and keep in sync.
- [judgment] Create objects with a static factory (`of`, `from`, `parse`) when a name clarifies intent or the constructor should stay private. ([Effective Java Item 1](https://www.informit.com/store/effective-java-9780134685991))
  - Factories can name their purpose, cache, and return subtypes.
- [judgment] Use a builder only for more than about 4 optional parameters. Otherwise use a constructor, a static factory or a record. ([Effective Java Item 2](https://www.informit.com/store/effective-java-9780134685991))
  - A builder adds a class, and few types need one.
- [judgment] Express a strategy as a lambda or functional interface, not a class hierarchy. ([Effective Java Item 42](https://www.informit.com/store/effective-java-9780134685991))
  - A one-method behavior needs no named class.
- [judgment] Use a sealed interface with records and a pattern `switch` instead of a visitor (min Java 21 for pattern `switch`; sealed types need min Java 17). ([JEP 441](https://openjdk.org/jeps/441))
  - The compiler checks exhaustiveness, so new variants force handling.
- [judgment] Prefer composition and delegation to inheritance. Use inheritance only for a real is-a relationship in a type designed for it. ([Effective Java Item 18](https://www.informit.com/store/effective-java-9780134685991))
  - Subclasses depend on superclass details that can change.
- [judgment] Pass dependencies through the constructor and store them in `final` fields. Do not hard-wire collaborators with `new` or static singletons. ([Effective Java Item 5](https://www.informit.com/store/effective-java-9780134685991))
  - Explicit dependencies make wiring visible and tests simple. A DI framework is optional; the pattern is not.
- [judgment] Do not write a mutable `getInstance()` singleton. Create one instance in your composition root, or use a single-element enum when you truly need one. ([Effective Java Item 3](https://www.informit.com/store/effective-java-9780134685991))
  - Global mutable state hides dependencies and breaks test isolation.
- [judgment] Replace a type code plus `switch` with an enum that carries its behavior, or with a sealed type. ([Effective Java Item 34](https://www.informit.com/store/effective-java-9780134685991))
  - Behavior then lives beside the data it depends on.
- [judgment] Model a value as an immutable record, not as a class with getters and setters. ([JEP 395](https://openjdk.org/jeps/395))
  - Value semantics come free and cannot be broken later.

```java min=21
import java.util.List;

sealed interface Expr permits Num, Add, Mul {}

record Num(int value) implements Expr {}

record Add(Expr left, Expr right) implements Expr {}

record Mul(Expr left, Expr right) implements Expr {}

final class Evaluator {
  static int eval(Expr expr) {
    return switch (expr) {
      case Num n -> n.value();
      case Add a -> eval(a.left()) + eval(a.right());
      case Mul m -> eval(m.left()) * eval(m.right());
    };
  }

  static int sum(List<Expr> exprs) {
    return exprs.stream().mapToInt(Evaluator::eval).sum();
  }
}
```
