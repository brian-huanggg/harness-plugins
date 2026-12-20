Upstream: Spring Boot reference documentation, Actuator and logging sections (current pages, retrieved 2026-12-20)

# Observability

- [judgment] Expose only the Actuator endpoints you need: set `management.endpoints.web.exposure.include` to an explicit list (for example `health,info,prometheus`). Never use `*` outside local development. ([Spring](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.exposing))
  - Endpoints such as `env`, `heapdump` and `loggers` expose secrets and let callers change behavior.
- [judgment] Put Actuator behind the security chain. Allow `health` as needed, require a role for the rest, and consider a separate `management.server.port` on a private network. ([Spring](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.security))
  - Operational endpoints are an attractive target.
- [judgment] Set `management.endpoint.health.show-details=when-authorized` so health details do not leak to anonymous callers. ([Spring](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.health))
  - Details reveal which dependencies you use and when they fail.
- [judgment] For Kubernetes, enable the liveness and readiness probe groups and keep liveness free of dependency checks. ([Spring](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.kubernetes-probes))
  - A liveness probe that checks the database restarts healthy pods during a database outage.
- [judgment] Write custom health indicators that are cheap and time-bounded. ([Spring](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.health.writing-custom-health-indicators))
  - Health is polled often, and a slow check stalls the probe.
- [judgment] Inject `MeterRegistry` and record metrics with Micrometer. Use dotted lowercase names (`orders.created`) and low-cardinality tags only. Never tag with a user id, request id or free-form text. ([Spring](https://docs.spring.io/spring-boot/reference/actuator/metrics.html#actuator.metrics.getting-started))
  - Each distinct tag value is a new time series, and high cardinality overloads the metrics backend.
- [judgment] Wrap a unit of work in an `Observation` (`ObservationRegistry`, or `@Observed`) to get metrics and traces from one instrumentation point. ([Spring](https://docs.spring.io/spring-boot/reference/actuator/observability.html))
  - You then avoid separate timers and span code for the same operation.
- [judgment] Trace with the Micrometer Tracing bridge and an OTLP exporter, and let Boot propagate context. Do not hand-roll trace id headers. ([Spring](https://docs.spring.io/spring-boot/reference/actuator/observability.html#actuator.observability.opentelemetry.tracing))
  - Auto-configured propagation keeps traces connected across services and virtual threads.
- [lint:pmd:SystemPrintln] Do not use `System.out` or `System.err` for logging. Use SLF4J. ([Spring](https://docs.spring.io/spring-boot/reference/features/logging.html))
- [judgment] Log with SLF4J parameterized messages, `log.info("shipped order {}", orderId)`, not string concatenation. Pass the exception as the last argument. ([Spring](https://docs.spring.io/spring-boot/reference/features/logging.html))
  - Parameters are formatted only if the level is enabled, and the last-argument exception keeps the stack trace.
- [judgment] Log at the right level: `error` for failures needing action, `warn` for recovered problems, `info` for business events, `debug` for detail. Do not log secrets, tokens or personal data. ([Spring](https://docs.spring.io/spring-boot/reference/features/logging.html))
  - Noisy or leaking logs cost money and create compliance risk.
- [judgment] For machine-parsed logs, use Boot's structured logging, `logging.structured.format.console=ecs` (min Boot 3.4), instead of a custom JSON layout. ([Spring](https://docs.spring.io/spring-boot/reference/features/logging.html#features.logging.structured))
  - It is built in and keeps trace ids in each line.
