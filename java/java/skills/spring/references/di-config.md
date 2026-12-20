Upstream: Spring Boot, Spring Framework and Spring Security reference documentation (current pages, retrieved 2026-12-20)

# Dependency injection and configuration

- [judgment] Use constructor injection, with `final` fields. With a single constructor Spring needs no `@Autowired`. Do not use field or setter injection except for an optional dependency. ([Spring](https://docs.spring.io/spring-framework/reference/core/beans/dependencies/factory-collaborators.html#beans-constructor-vs-setter-injection))
  - Constructors make required dependencies explicit and let you build the class without a container.
- [judgment] Bind settings with a `@ConfigurationProperties` record (constructor binding, min Boot 3.0), registered with `@ConfigurationPropertiesScan` or `@EnableConfigurationProperties`. Do not scatter `@Value` across classes. ([Spring](https://docs.spring.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.constructor-binding))
  - One typed class per prefix gives validation, IDE completion and one place to read.
- [judgment] Add `@Validated` and `jakarta.validation` constraints to properties that must be present or in range. ([Spring](https://docs.spring.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties.validation))
  - A bad value fails at startup, not on first use.
- [judgment] Use `@Value` only for a single simple placeholder in one class, never in several. ([Spring](https://docs.spring.io/spring-boot/reference/features/external-config.html#features.external-config.typesafe-configuration-properties))
  - Repeated keys drift and cannot be validated together.
- [judgment] Put environment differences in profile files (`application-prod.yml`) and environment variables. Do not branch on the active profile in code. Use `@Profile` on a bean only when a bean must exist in one environment. ([Spring](https://docs.spring.io/spring-boot/reference/features/profiles.html#features.profiles.profile-specific-configuration-files))
  - Profile checks in code hide behavior that differs between environments.
- [judgment] Keep secrets out of the repo and out of committed config files. Read them from the environment or a secret store. ([Spring](https://docs.spring.io/spring-boot/reference/features/external-config.html))
  - Committed secrets cannot be revoked by deleting the commit.
- [judgment] Annotate the main class with `@SpringBootApplication` in the root package so component scanning covers the application. Do not widen scanning with a broad `@ComponentScan`. ([Spring](https://docs.spring.io/spring-boot/reference/using/configuration-classes.html))
  - Broad scans pick up beans you did not intend, including test configuration.
- [judgment] Declare third-party objects with `@Bean` methods in a `@Configuration` class. Mark it `proxyBeanMethods = false` when its `@Bean` methods do not call each other. ([Spring](https://docs.spring.io/spring-framework/reference/core/beans/java/configuration-annotation.html))
  - It avoids a CGLIB proxy and speeds up startup.
- [judgment] Do not inject a bean into itself, and do not allow circular references. Restructure so the dependency flows one way. ([Spring](https://docs.spring.io/spring-framework/reference/core/beans/dependencies/factory-collaborators.html#beans-dependency-resolution))
  - Cycles show a design problem, and Boot rejects them by default.
- [judgment] Inject concrete classes. Do not create an interface for each `@Service` or `@Component` with one implementation. ([Spring](https://docs.spring.io/spring-framework/reference/core/beans/dependencies/factory-collaborators.html))
  - Spring does not need the interface (it proxies classes), so it only adds files.
- [judgment] Avoid `@Primary` and `@Qualifier` as a habit. Prefer distinct types, or a typed properties record per client. ([Spring](https://docs.spring.io/spring-framework/reference/core/beans/annotation-config/autowired.html))
  - Qualifier strings are unchecked and break silently on rename.
- [judgment] Do not write `@Autowired(required = false)`. Use `ObjectProvider<T>` for an optional dependency. ([Spring](https://docs.spring.io/spring-framework/reference/core/beans/annotation-config/autowired.html))
  - An optional dependency should be visible in the type.
