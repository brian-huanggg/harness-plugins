Upstream: Google Java Style Guide (no published revision; text retrieved 2026-12-20); Effective Java, 3rd ed. (cited by item number)

# Classes and records

- [lint:checkstyle:OneTopLevelClass] Each source file declares exactly one top-level class, named after the file. ([Google](https://google.github.io/styleguide/javaguide.html#s3.4.1-one-top-level-class))
- [lint:checkstyle:ModifierOrder] Write modifiers in the order the language spec lists them: `public protected private abstract default static final sealed non-sealed ...`. ([Google](https://google.github.io/styleguide/javaguide.html#s4.8.7-modifiers))
- [lint:checkstyle:VisibilityModifier] Make fields `private` and expose behavior through methods. ([Effective Java Items 15 and 16](https://www.informit.com/store/effective-java-9780134685991))
  - Public fields freeze the representation and cannot enforce invariants.
- [lint:checkstyle:FinalClass] Make a class with only private constructors `final`. ([Effective Java Item 19](https://www.informit.com/store/effective-java-9780134685991))
  - Nothing outside can extend it, so the compiler should say so.
- [lint:checkstyle:HideUtilityClassConstructor] A class of only static members gets a private constructor and is `final`. ([Effective Java Item 4](https://www.informit.com/store/effective-java-9780134685991))
  - It prevents meaningless instances.
- [lint:checkstyle:InterfaceIsType] Use an interface to define a type, never to hold constants. ([Effective Java Item 22](https://www.informit.com/store/effective-java-9780134685991))
  - Constants in an interface leak into every implementor's API.
- [lint:checkstyle:EqualsHashCode] Override `hashCode` whenever you override `equals`. Records generate both. ([Effective Java Item 11](https://www.informit.com/store/effective-java-9780134685991))
- [judgment] Use a record for an immutable data carrier (min Java 16; fine on the 17 floor). Validate in a compact constructor and copy mutable inputs. ([JEP 395](https://openjdk.org/jeps/395))
  - Records give correct `equals`, `hashCode` and `toString` and make the immutability visible.
- [judgment] Default to immutable classes: `final` fields, no setters, no leaking mutable internals. Add mutability only for a measured reason. ([Effective Java Item 17](https://www.informit.com/store/effective-java-9780134685991))
  - Immutable objects are thread-safe and easy to reason about.
- [judgment] Model a closed set of alternatives with a sealed interface and records (min Java 17). Switch over it without a `default` so the compiler flags a missing case (pattern switch needs min Java 21). ([JEP 409](https://openjdk.org/jeps/409))
  - Adding a variant then breaks every incomplete switch at compile time.
- [judgment] Give every member the smallest visibility that works: package-private by default, `public` only for supported API. ([Effective Java Item 15](https://www.informit.com/store/effective-java-9780134685991))
  - Every public member is a promise you must keep.
- [judgment] Prefer composition to extending a concrete class. Extend only classes designed and documented for it, and mark the rest `final`. ([Effective Java Items 18 and 19](https://www.informit.com/store/effective-java-9780134685991))
  - Inheritance breaks encapsulation: a superclass change can silently break subclasses.
- [lint:pmd:MissingOverride] Annotate every overriding method with `@Override`. ([Google](https://google.github.io/styleguide/javaguide.html#s6.1-override-annotation))
  - The compiler then catches signature drift.

```java
import java.util.List;

sealed interface Shape permits Circle, Polygon {}

record Circle(double radius) implements Shape {
  Circle {
    if (radius <= 0) {
      throw new IllegalArgumentException("radius must be positive: " + radius);
    }
  }
}

record Polygon(List<Double> sides) implements Shape {
  Polygon {
    sides = List.copyOf(sides);
  }
}
```
