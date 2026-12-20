Upstream: JUnit 5, AssertJ and Mockito documentation (retrieved 2026-12-20); Google Java Style Guide (no published revision; text retrieved 2026-12-20); Effective Java, 3rd ed. (cited by item number)

# Testing

Google's guide has no testing section, so the test stack comes from the JUnit, AssertJ and Mockito documentation. These libraries ship together in `spring-boot-starter-test`.

- [judgment] Write new tests with JUnit 5 (Jupiter, same API in JUnit 6), AssertJ and Mockito. ([JUnit 5](https://docs.junit.org/5.14.5/overview.html))
  - One stack means one set of idioms for agents and reviewers.
- [judgment] Do not use JUnit 4 (`org.junit.Test`, `@RunWith`), Hamcrest matchers, or PowerMock in new tests. Do not migrate existing files unprompted, and do not mix JUnit 4 and 5 in one file. ([JUnit 5](https://docs.junit.org/5.14.5/migrating-from-junit4.html))
  - The ban covers new code only, so existing tests do not churn.
- [judgment] Assert with AssertJ: `assertThat(actual).isEqualTo(expected)`. Use `assertThatThrownBy` for exceptions. Do not use `assertTrue(a.equals(b))` or a `try`/`fail` block. ([AssertJ](https://assertj.github.io/doc/))
  - AssertJ failure messages show actual and expected values.
- [judgment] Keep each test about one behavior: arrange, act, assert. Do not put loops or conditionals in a test. Use `@ParameterizedTest` with `@MethodSource` or `@CsvSource` for many cases. ([JUnit 5](https://docs.junit.org/5.14.5/writing-tests/parameterized-classes-and-tests.html))
  - A test with logic needs its own tests.
- [judgment] Name a test for the behavior and condition, such as `rejectsNegativeQuantity`, and add `@DisplayName` only for readable reports. Use underscores only if the repo does. ([Google](https://google.github.io/styleguide/javaguide.html#s5.2.3-method-names))
  - A failed test name should say what broke.
- [judgment] Make JUnit 5 test classes and methods package-private, not `public`. ([JUnit 5](https://docs.junit.org/5.14.5/writing-tests/test-classes-and-methods.html))
  - Jupiter does not need public visibility, and it keeps tests out of the public surface.
- [judgment] Mock only at boundaries you own or cannot run (network, clock, other services). Prefer real objects or simple fakes for your own domain classes. Do not mock value types or types you do not own without a wrapper. ([Mockito](https://site.mockito.org/))
  - Heavy mocking tests the mock setup, not the behavior.
- [judgment] Use `@ExtendWith(MockitoExtension.class)` with strict stubs, and verify an interaction only when the interaction is the behavior. ([Mockito](https://site.mockito.org/))
  - Strict stubs fail on unused stubbing, which exposes dead setup.
- [judgment] Do not use `Thread.sleep` to wait for async work. Use a latch, `Awaitility`, or an injected executor. ([Effective Java Item 81](https://www.informit.com/store/effective-java-9780134685991))
  - Sleeps make tests slow when long and flaky when short.
- [judgment] Inject a `java.time.Clock` instead of calling `Instant.now()` in logic you test. ([JDK API](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/time/Clock.html))
  - Fixed time makes results deterministic.
- [judgment] Tests must not depend on order or shared mutable state, and must clean up what they create. ([JUnit 5](https://docs.junit.org/5.14.5/overview.html))
  - Order-dependent tests fail only in CI.

```java
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;

final class Expiry {
  private final Clock clock;

  Expiry(Clock clock) {
    this.clock = clock;
  }

  boolean isExpired(Instant issuedAt, Duration ttl) {
    return clock.instant().isAfter(issuedAt.plus(ttl));
  }

  static Expiry fixedAt(Instant now) {
    return new Expiry(Clock.fixed(now, ZoneOffset.UTC));
  }
}
```
