---
name: spring
description: Spring Boot practice following the Spring reference documentation. Use only when the build declares Spring Boot (the org.springframework.boot Gradle plugin, spring-boot-starter-parent or the spring-boot-dependencies BOM in Maven, or any spring-boot-starter-* dependency) and you are writing, editing, reviewing, or testing Spring code: configuration, web, data and transactions, security, tests, observability. Load the java skill too.
---

# Spring Boot guidance

Guidance for Spring Boot code. This skill adds to the `java` skill; load both. Do not use it for plain Java or for projects without Spring Boot in the build.

## Ground rules

- **Source precedence.** The Spring Boot, Spring Framework, Spring Security and Spring Data reference documentation is the authority. Java language rules come from the `java` skill.
- **The repo wins.** If the repository already has a convention (its own security setup, test library, or stack), follow it. Never mix styles inside one repo.
- **Floor: Java 17 and Spring Boot 3.x.** Check the Boot version in the build before using newer features. Rules that need a newer Java, Boot or Spring Framework version state their minimum, for example "min Boot 3.4". If the build is below the floor, say so and do not apply version-gated rules.
- **Spring MVC is the default web stack.** Apply WebFlux guidance only when the repo already uses WebFlux (`spring-boot-starter-webflux` without a servlet starter).
- **No speculative abstraction.** Layers must carry logic. Do not add a `FooService` interface with one `FooServiceImpl`, or a service that only forwards to a repository. Spring Data repository interfaces are the exception: Spring generates their implementation.
- Read only the references your task needs.

## Rule tags

- `[lint:<tool>:<rule>]`: Checkstyle or PMD enforces this through the hooks. Fix what the hook reports. If a notice says the tool is missing or was skipped, apply the rule yourself.
- `[judgment]`: no tool checks this. Apply your own judgment, using the short explanation under the rule.

## Conflicts between sources

| Rule | Winner | Reason |
| --- | --- | --- |
| Code layout | The repo's formatter. Without one, Google style from the `java` skill | Spring's own projects use tabs and the spring-javaformat plugin, which clashes with Google's 2-space indent. Match the repo, never convert. |
| Nullness annotations | JSpecify for new code | Spring Framework 7 and Boot 4 adopted JSpecify and deprecated `org.springframework.lang.Nullable`. Use the old one only in a repo that has not migrated. |
| Layering | Add a layer only when it holds logic | Spring guides show controller, service and repository for every entity. Keep a service only when it coordinates work, transactions or rules. |
| Test mocks | `@MockitoBean` and `@MockitoSpyBean` | Spring Boot 3.4 deprecated `@MockBean` and `@SpyBean`. Keep the old ones only on a build below Boot 3.4. |
| Injection | Constructor injection | Older Spring examples show `@Autowired` on fields. Constructors make dependencies explicit and the class testable without Spring. |

## References

- [di-config](references/di-config.md): injection, configuration properties, profiles, `@Configuration`.
- [web](references/web.md): MVC controllers, virtual threads, `ProblemDetail`, `RestClient`, WebFlux.
- [data-transactions](references/data-transactions.md): `@Transactional`, JPA, N+1, open-in-view.
- [security](references/security.md): `SecurityFilterChain`, removed APIs, passwords, CSRF.
- [testing](references/testing.md): slices, `@MockitoBean`, Testcontainers, Cucumber with Spring.
- [observability](references/observability.md): Actuator, Micrometer, tracing, logging.
