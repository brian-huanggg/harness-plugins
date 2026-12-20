Upstream: Spring Boot, Spring Framework and Spring Security reference documentation (current pages, retrieved 2026-12-20)

# Web

Default to Spring MVC. Use WebFlux rules only in a repo that already uses WebFlux, and do not mix blocking calls into reactive code.

- [judgment] Keep controllers thin: bind and validate input, call one service method, map the result to a response. Put no business logic or transactions there. ([Spring](https://docs.spring.io/spring-framework/reference/web/webmvc/mvc-controller.html))
  - Logic in controllers cannot be reused or tested without HTTP.
- [judgment] Take and return DTO records, not JPA entities. Validate request bodies with `@Valid` and `jakarta.validation` constraints. ([Spring](https://docs.spring.io/spring-boot/reference/web/servlet.html))
  - Entities leak storage details and invite lazy-loading errors in serialization.
- [judgment] On Java 21 or newer, enable virtual threads with `spring.threads.virtual.enabled=true` (min Java 21 and Boot 3.2) instead of tuning a servlet thread pool. ([Spring](https://docs.spring.io/spring-boot/reference/features/task-execution-and-scheduling.html))
  - Blocking I/O then scales without reactive code.
- [judgment] Return errors as RFC 9457 `ProblemDetail` (min Boot 3.0): extend `ResponseEntityExceptionHandler` in a `@RestControllerAdvice` and return `ProblemDetail` from your handlers. Enable it with `spring.mvc.problemdetails.enabled=true` where you rely on the default handler. ([Spring](https://docs.spring.io/spring-framework/reference/web/webmvc/mvc-ann-rest-exceptions.html#mvc-ann-rest-exceptions-render))
  - Clients get one standard error shape, and you write no ad hoc error maps.
- [judgment] Do not catch exceptions in controllers to build error responses. Throw, and map in one `@RestControllerAdvice`. ([Spring](https://docs.spring.io/spring-boot/reference/web/servlet.html#web.servlet.spring-mvc.error-handling))
  - One place keeps error handling consistent.
- [judgment] Never return stack traces or internal messages in error bodies. Keep `server.error.include-stacktrace=never` and `include-message=never` unless the repo has a reason. ([Spring](https://docs.spring.io/spring-boot/reference/web/servlet.html#web.servlet.spring-mvc.error-handling.error-pages))
  - They reveal internals to attackers.
- [judgment] Call other HTTP services with `RestClient` (min Boot 3.2 and Spring Framework 6.1), built from the injected `RestClient.Builder`. Do not add new `RestTemplate` code, and use `WebClient` only in a reactive stack. ([Spring](https://docs.spring.io/spring-framework/reference/integration/rest-clients.html#rest-restclient))
  - `RestTemplate` is deprecated in favor of `RestClient` as of Spring Framework 7.0, and the builder keeps Boot's message converters and observability.
- [judgment] Set connect and read timeouts on every outbound HTTP client. ([Spring](https://docs.spring.io/spring-framework/reference/integration/rest-clients.html#rest-request-factories))
  - A missing timeout lets one slow dependency exhaust your threads.
- [judgment] For a typed client over a REST API, consider an `@HttpExchange` interface (min Spring Framework 6.0). Do not create a hand-written wrapper per endpoint. ([Spring](https://docs.spring.io/spring-framework/reference/integration/rest-clients.html#rest-http-service-client))
  - Spring generates the implementation from the interface.
- [judgment] In a WebFlux repo, return `Mono` and `Flux` from handlers, never call `block()` on a request thread, and move blocking work to a bounded scheduler. ([Spring](https://docs.spring.io/spring-boot/reference/web/reactive.html))
  - A blocked event-loop thread stalls many requests.
- [judgment] Do not set `@CrossOrigin("*")` on controllers. Configure CORS centrally with an explicit origin list. ([Spring](https://docs.spring.io/spring-boot/reference/web/servlet.html))
  - Wildcard origins defeat the same-origin policy.
