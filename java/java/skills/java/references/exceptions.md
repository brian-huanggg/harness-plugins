Upstream: Google Java Style Guide (no published revision; text retrieved 2026-12-20); Effective Java, 3rd ed. (cited by item number)

# Exceptions

- [lint:checkstyle:EmptyCatchBlock] Never leave a catch block empty. Handle the exception, rethrow it, or document why ignoring is correct (name the variable `expected` and add a comment). ([Google](https://google.github.io/styleguide/javaguide.html#s6.2-caught-exceptions))
- [judgment] Do not catch `Throwable`. It includes `Error`s such as `OutOfMemoryError` that code cannot recover from. ([Google](https://google.github.io/styleguide/javaguide.html#s6.2-caught-exceptions))
  - Kept as judgment because PMD deprecated `AvoidCatchingThrowable` (since 7.18) in favor of the broader `AvoidCatchingGenericException`.
- [lint:pmd:AvoidThrowingRawExceptionTypes] Do not throw `RuntimeException`, `Exception`, `Throwable` or `Error` directly. Throw a specific type. ([Effective Java Item 72](https://www.informit.com/store/effective-java-9780134685991))
- [lint:pmd:AvoidThrowingNullPointerException] Do not throw `NullPointerException` by hand for argument checks. Use `Objects.requireNonNull`. ([Effective Java Item 49](https://www.informit.com/store/effective-java-9780134685991))
- [lint:pmd:DoNotThrowExceptionInFinally] Do not throw from a `finally` block. ([Effective Java Item 9](https://www.informit.com/store/effective-java-9780134685991))
  - It replaces the in-flight exception and hides the original failure.
- [lint:pmd:AvoidPrintStackTrace] Do not call `printStackTrace()`. Log through the repo's logger or rethrow. ([Google](https://google.github.io/styleguide/javaguide.html#s6.2-caught-exceptions))
- [lint:pmd:UseTryWithResources] Close resources with try-with-resources, not `finally`. ([Effective Java Item 9](https://www.informit.com/store/effective-java-9780134685991))
- [judgment] Use a checked exception only when a caller can reasonably recover. Use an unchecked exception for programming errors and failures callers cannot fix. ([Effective Java Item 70](https://www.informit.com/store/effective-java-9780134685991))
  - Checked exceptions force handling on every caller, so spend them where handling is possible.
- [judgment] Prefer standard exceptions (`IllegalArgumentException`, `IllegalStateException`, `UnsupportedOperationException`) over new types. ([Effective Java Item 72](https://www.informit.com/store/effective-java-9780134685991))
  - Readers already know their meaning.
- [lint:pmd:PreserveStackTrace] Always chain the cause when translating an exception: pass the original as the cause, and never discard it. ([Effective Java Item 73](https://www.informit.com/store/effective-java-9780134685991))
  - A stack trace without its root cause hides where the failure began.
- [judgment] Put the values that caused the failure in the exception message. Do not put secrets or personal data there. ([Effective Java Item 75](https://www.informit.com/store/effective-java-9780134685991))
  - The message is often all you have when diagnosing a production failure.
- [judgment] Handle each exception once: either log it or rethrow it, not both. ([Google](https://google.github.io/styleguide/javaguide.html#s6.2-caught-exceptions))
  - Logging and rethrowing produces duplicate noise at every layer.
- [judgment] Do not use exceptions for ordinary control flow. ([Effective Java Item 69](https://www.informit.com/store/effective-java-9780134685991))
  - It is slow, and it hides the real logic.
- [judgment] Catch the narrowest type you can handle. Catching `Exception` is allowed only at a process or request boundary that logs and converts it. ([Google](https://google.github.io/styleguide/javaguide.html#s6.2-caught-exceptions))
  - Broad catches swallow bugs such as `NullPointerException`.

```java
import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.stream.Stream;

final class LineCounter {
  long count(Path file) {
    try (Stream<String> lines = Files.lines(file)) {
      return lines.count();
    } catch (IOException e) {
      throw new UncheckedIOException("cannot read " + file, e);
    }
  }
}
```
