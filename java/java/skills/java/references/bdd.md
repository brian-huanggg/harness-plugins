Upstream: Cucumber-JVM documentation (https://cucumber.io/docs/installation/java/, retrieved 2026-12-20); Cucumber Gherkin reference (https://cucumber.io/docs/gherkin/reference/); JUnit 5 documentation

# BDD with Cucumber-JVM

Shared Gherkin features are written and tagged by the `bdd` skill in the `implement` plugin. This file covers only what Java adds. Load that skill first. For Spring Boot wiring see the `spring` skill's testing reference.

- [judgment] Use Cucumber-JVM with the JUnit Platform engine (`io.cucumber:cucumber-java` and `cucumber-junit-platform-engine`, plus `junit-platform-suite`) for scenarios in the shared features directory. Do not use the JUnit 4 `Cucumber` runner. ([Cucumber](https://cucumber.io/docs/installation/java/))
  - The platform engine runs next to JUnit 5 tests with one build task.
- [judgment] Select the engine with a `@Suite` class annotated `@IncludeEngines("cucumber")`, and set `cucumber.features` and `cucumber.glue` in `junit-platform.properties`. Point `cucumber.features` at the shared directory, or add that directory as a test resource root in the build. ([Cucumber](https://github.com/cucumber/cucumber-jvm/tree/main/cucumber-junit-platform-engine))
  - Do not copy `.feature` files into the module; copies drift from the contract the other services run.
- [judgment] Set `cucumber.filter.tags` to `@java and not @wip`. Leave strict behavior on: undefined and pending steps must fail the build. ([Cucumber](https://github.com/cucumber/cucumber-jvm/tree/main/cucumber-junit-platform-engine))
  - Only the scenarios tagged for this language run, and nothing is silently skipped.
- [judgment] Write step definitions as plain classes with Cucumber Expressions such as `the order total is {bigdecimal}`. Keep the step text identical to the other languages. Use regular expressions only when an expression cannot express the match. ([Cucumber](https://github.com/cucumber/cucumber-expressions))
  - Expressions read like the Gherkin and catch type mismatches.
- [judgment] Keep per-scenario state in a scenario-scoped object, injected by constructor, and reset it in a `@Before` hook. Do not use `static` fields in steps. ([Cucumber](https://cucumber.io/docs/cucumber/state/))
  - Static state leaks between scenarios and breaks parallel runs.
- [judgment] Make steps thin: each step calls the service through its public boundary and asserts with AssertJ. Put no business logic in a step. ([AssertJ](https://assertj.github.io/doc/))
  - Logic in steps is untested logic that decides whether the scenario passes.
- [judgment] Build `Given` state through the public boundary, using the same fixtures other tests use, not by writing to another service's store. ([Cucumber](https://cucumber.io/docs/bdd/better-gherkin/))
  - It keeps the scenario text valid for every language.
- [judgment] Use `Scenario Outline` with `Examples` for one behavior over many inputs, not `@ParameterizedTest` over a scenario. ([Cucumber](https://cucumber.io/docs/gherkin/reference/#scenario-outline))
  - The examples stay in the shared file where every language runs them.

```java
@Suite
@IncludeEngines("cucumber")
@SelectClasspathResource("features")
class CucumberSuite {}
```

```properties
# src/test/resources/junit-platform.properties
cucumber.glue=com.example.orders.bdd
cucumber.filter.tags=@java and not @wip
cucumber.plugin=pretty, json:build/reports/cucumber.json
```
