Upstream: Spring Boot, Spring Framework and Spring Security reference documentation (current pages, retrieved 2026-12-20)

# Testing Spring applications

JUnit 5, AssertJ and Mockito come with `spring-boot-starter-test`. The `java` skill's testing reference applies; this adds Spring specifics.

- [judgment] Pick the narrowest test slice: `@WebMvcTest` for controllers, `@DataJpaTest` for repositories, `@JsonTest` for serialization, `@RestClientTest` for clients. Use `@SpringBootTest` only for a few end-to-end tests. ([Spring](https://docs.spring.io/spring-boot/reference/testing/spring-boot-applications.html#testing.spring-boot-applications.autoconfigured-tests))
  - A slice loads only the beans it needs, so tests start fast and fail for one reason.
- [judgment] Replace beans in a test with `@MockitoBean` and `@MockitoSpyBean` (min Boot 3.4 and Spring Framework 6.2). Do not add new `@MockBean` or `@SpyBean`. On Boot below 3.4 the old annotations are the only option. ([Spring](https://docs.spring.io/spring-framework/reference/testing/annotations/integration-spring/annotation-mockitobean.html))
  - The old annotations are deprecated in Boot 3.4.
- [judgment] Test against the real database with Testcontainers and `@ServiceConnection` (min Boot 3.1). Do not substitute an in-memory H2 for a different production database. ([Spring](https://docs.spring.io/spring-boot/reference/testing/testcontainers.html#testing.testcontainers.service-connections))
  - H2 differs in SQL dialect and locking, so tests pass where production fails.
- [judgment] Share one container across a test class or suite with a `static` field or a shared configuration. Do not start a container per test. ([Spring](https://docs.spring.io/spring-boot/reference/testing/testcontainers.html))
  - Starting containers dominates test time.
- [judgment] Keep context configuration identical across tests where you can. Avoid `@DirtiesContext`, and avoid many distinct `@MockitoBean` sets, which defeat Spring's context cache. ([Spring](https://docs.spring.io/spring-boot/reference/testing/spring-boot-applications.html#testing.spring-boot-applications.mocking-beans))
  - Each new context is a slow startup.
- [judgment] Test web endpoints with `MockMvc`, or `MockMvcTester` (min Spring Framework 6.2) for AssertJ-style assertions. ([Spring](https://docs.spring.io/spring-boot/reference/testing/spring-boot-applications.html#testing.spring-boot-applications.spring-mvc-tests))
  - Slice tests then exercise routing, validation and error mapping without a server.
- [judgment] Declare test-only beans in a `@TestConfiguration` class. Do not put them in main code. ([Spring](https://docs.spring.io/spring-boot/reference/testing/spring-boot-applications.html#testing.spring-boot-applications.detecting-configuration))
  - Test wiring then cannot leak into production.
- [judgment] Do not use `@RunWith(SpringRunner.class)` or other JUnit 4 runners. The Spring annotations already register the JUnit 5 extension. ([Spring](https://docs.spring.io/spring-boot/reference/testing/spring-boot-applications.html))
  - JUnit 4 runners are banned for new code.
- [judgment] Test security with `@WithMockUser` or the `SecurityMockMvcRequestPostProcessors`, and assert both the allowed and the denied case. ([Spring](https://docs.spring.io/spring-security/reference/servlet/test/mockmvc/index.html))
  - A security test that only checks success proves nothing.
- [judgment] Test `@ConfigurationProperties` binding and validation with `ApplicationContextRunner`. ([Spring](https://docs.spring.io/spring-boot/reference/features/developing-auto-configuration.html))
  - It checks real binding without starting the application.
- [judgment] Do not call `Thread.sleep` for async behavior. Use `Awaitility` or an injectable executor. ([Spring](https://docs.spring.io/spring-boot/reference/testing/spring-boot-applications.html))
  - Sleeps make tests flaky.

## Cucumber with Spring

- [judgment] Run Cucumber scenarios against the real HTTP boundary with `@SpringBootTest(webEnvironment = RANDOM_PORT)`, and register it once with `@CucumberContextConfiguration` on a single class in the glue package. ([Cucumber](https://cucumber.io/docs/cucumber/state/#spring); [Spring](https://docs.spring.io/spring-boot/reference/testing/spring-boot-applications.html))
  - Cucumber has no test class of its own, so this one class gives every step the same Spring context.
- [judgment] Do not put `@SpringBootTest` or `@ContextConfiguration` on step definition classes; keep them plain classes with constructor injection. ([Cucumber](https://cucumber.io/docs/cucumber/state/#spring))
  - Cucumber allows only one context configuration class, and extra ones fail at startup.
- [judgment] Drive scenarios with `TestRestTemplate` or `WebTestClient`, not `MockMvc`, so the scenario exercises the same boundary other services call. ([Spring](https://docs.spring.io/spring-boot/reference/testing/spring-boot-applications.html))
  - A scenario that bypasses the server cannot catch serialization or routing differences.
- [judgment] Reset state in a `@Before` hook per scenario, not in step bodies. ([Cucumber](https://cucumber.io/docs/cucumber/api/#hooks))
  - Scenarios stay independent and order does not matter.
