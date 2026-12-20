# Layout

One product, many services: the feature files are shared, the step definitions are not.

```text
specs/
  README.md                  # tag conventions, glossary link
  features/
    <domain>/
      <behavior>.feature
services/
  <go-service>/              # godog steps live here
  <java-service>/            # Cucumber-JVM steps live here
  <ts-service>/              # cucumber-js steps live here
```

If the repo already keeps features somewhere, use that place and note it in `specs/README.md`. Do not create a second copy.

## Pointing each runner at the shared directory

| Language | Runner | Setting |
| --- | --- | --- |
| Go | godog | `Options.Paths` set to the shared `features` directory, `Tags` set to `@go && ~@wip` |
| Java | Cucumber-JVM with JUnit Platform | `cucumber.features` in `junit-platform.properties`, `cucumber.filter.tags` set to `@java and not @wip` |
| TypeScript | cucumber-js | `paths` in the config set to `specs/features/**/*.feature`, `tags` set to `@ts and not @wip` |

Use the path relative to the service, or a build property, so the service builds from a clean checkout. Do not copy feature files into a service.

## Ownership

- The `.feature` file is a contract. A change to it is reviewed like an API change, because every tagged service must follow.
- Step definitions are owned by the service. They may use any helper or fixture in that language, as long as the step text and observable result stay the same.
