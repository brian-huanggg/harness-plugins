Upstream: Google Java Style Guide (no published revision; text retrieved 2026-12-20); Effective Java, 3rd ed. (cited by item number); JSpecify user guide (retrieved 2026-12-20)

# Nulls and Optional

- [judgment] Annotate nullness with JSpecify only in new code: `@NullMarked` on the package (or module), then `@Nullable` on the few types that may be null. ([JSpecify](https://jspecify.dev/docs/user-guide/))
  - Under `@NullMarked` every unannotated type is non-null, so annotations mark only the exceptions.
- [judgment] Do not add other nullness annotation families to new code: `javax.annotation.Nullable`, `jakarta.annotation.Nullable`, `org.jetbrains.annotations`, `androidx.annotation`, `org.checkerframework`, `edu.umd.cs.findbugs`, or `org.springframework.lang`. A repo already on one keeps it until it migrates as a whole. ([JSpecify](https://jspecify.dev/docs/user-guide/))
  - Mixed families make tools disagree about what is nullable.
- [judgment] Put `@Nullable` on the type, directly before it: `@Nullable String name`, `List<@Nullable String>`. Use `@Nullable` instead of a nullable `Optional`. ([JSpecify](https://jspecify.dev/docs/user-guide/))
  - JSpecify annotations are type-use annotations, so their position matters. Google also places type-use annotations right before the type. ([Google](https://google.github.io/styleguide/javaguide.html#s4.8.5.1-type-use-annotation-style))
- [judgment] Enforce nullness at build time with NullAway in JSpecify mode through Error Prone. The `bootstrap` skill prints the snippet. ([NullAway](https://github.com/uber/NullAway/wiki/JSpecify-Support))
  - Annotations without a checker are documentation that drifts.
- [judgment] Use `Optional` only as a method return type, to say "there may be no result". Do not use it for fields, parameters, or collection elements. ([Effective Java Item 55](https://www.informit.com/store/effective-java-9780134685991))
  - Optional as a parameter forces callers to wrap, and a null Optional is worse than no Optional.
- [judgment] Never return `null` for an array or collection. Return an empty one. ([Effective Java Item 54](https://www.informit.com/store/effective-java-9780134685991))
  - Callers then need no null check before iterating.
- [judgment] Do not call `Optional.get()`. Use `orElseThrow()` (min Java 10), `orElse`, `map`, or `ifPresent`. ([Effective Java Item 55](https://www.informit.com/store/effective-java-9780134685991))
  - `get()` throws without a message and hides the intent.
- [judgment] Use `orElseGet(() -> ...)` when the default is expensive or has side effects; `orElse(x)` evaluates `x` always. ([Effective Java Item 55](https://www.informit.com/store/effective-java-9780134685991))
  - Eager evaluation runs the fallback even when a value is present.
- [judgment] Validate non-null arguments of public constructors and methods at entry with `Objects.requireNonNull(arg, "arg")`. Skip it for types under `@NullMarked` that a checker already guards. ([Effective Java Item 49](https://www.informit.com/store/effective-java-9780134685991))
  - Failing at entry points at the real caller, not at a later dereference.
- [judgment] Do not return `null` to mean failure. Throw, return `Optional`, or return a result type. ([Effective Java Item 55](https://www.informit.com/store/effective-java-9780134685991))
  - A null return makes every caller guess whether to check.
- [judgment] Spring Framework 7 and Spring Boot 4 annotate their own APIs with JSpecify. On Spring 6 and Boot 3 your JSpecify annotations are still correct, but library signatures are not annotated for it. ([Spring](https://docs.spring.io/spring-framework/reference/core/null-safety.html))
  - Expect NullAway to need some library annotations or suppressions on older Spring.

```java
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;

final class UserDirectory {
  private final Map<String, String> emailsById;

  UserDirectory(Map<String, String> emailsById) {
    this.emailsById = Map.copyOf(Objects.requireNonNull(emailsById, "emailsById"));
  }

  Optional<String> findEmail(String id) {
    return Optional.ofNullable(emailsById.get(id));
  }

  List<String> allEmails() {
    return List.copyOf(emailsById.values());
  }

  String emailOrThrow(String id) {
    return findEmail(id).orElseThrow(() -> new IllegalArgumentException("unknown user: " + id));
  }
}
```
