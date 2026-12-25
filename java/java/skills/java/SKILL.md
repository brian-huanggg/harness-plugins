---
name: java
description: Idiomatic modern Java guidance following Google's Java Style Guide, with Effective Java for gaps. Use when writing, editing, reviewing, or testing Java code (.java files, build.gradle(.kts), pom.xml), including naming, classes and records, exceptions, nulls, collections, concurrency, tests, and API and package design.
---

# Java guidance

Guidance for writing Java. Enforcement is split: hooks format each edited file (only in repos that opted in) and run Checkstyle and PMD on changed lines when you try to stop. This skill covers what those tools cannot check.

## Ground rules

- **Source precedence.** Google's Java Style Guide is the standard. Use Effective Java (3rd ed., cited by item number) only where Google is silent.
- **The repo wins.** If the repository already has a convention (its own formatter, lint config, test library, or nullness annotations), follow it. Never mix styles inside one repo or one file.
- **Follow the build's Java version.** Check the toolchain before using newer features: Gradle `java.toolchain.languageVersion` or `options.release`, Maven `maven.compiler.release` or `java.version`. The supported floor is Java 17 (Spring Boot 3.x). Rules that need a newer version state their minimum, for example "min Java 21". If the build is below 17, say so and do not apply this skill's version-gated rules.
- **No speculative abstraction.** Do not add an interface with one implementation, an `AbstractFooFactoryImpl`, a factory of factories, or a layer that only delegates. Add structure when a second use or a real boundary exists. See [patterns](references/patterns.md).
- Read only the references your task needs. If the build declares Spring Boot, also load the `spring` skill.

## Rule tags

- `[lint:<tool>:<rule>]`: Checkstyle or PMD enforces this through the hooks. Do not reason about it. Fix what the hook reports. If a notice says the tool is missing or was skipped, apply the rule yourself.
- `[judgment]`: no tool checks this. Apply your own judgment, using the short explanation under the rule.

## Conflicts between sources

| Rule | Winner | Reason |
| --- | --- | --- |
| Formatting and layout | Google (2-space indent, 100 columns), unless the repo's formatter says otherwise | Google is explicit. The formatter hook only runs where the repo opted in, so never reformat by hand against the repo's style. |
| Test method names | Google allows underscores in test names; use them only if the repo does | Google permits them for readability. Repo convention decides. |
| Static imports | Static members of utility classes are fine (for example AssertJ `assertThat`); never static-import classes | Google forbids static import for nested classes only. |
| Builders | Constructor or record by default; builder past about 4 optional parameters | Effective Java Item 2 recommends builders for many parameters. Google is silent, and small types do not need the machinery. |
| Interface per class | One implementation means no interface | Effective Java Item 20 prefers interfaces to abstract classes; it does not ask for an interface per class. This is a project judgment. |
| Nullness annotations | JSpecify for new code | Effective Java predates JSpecify. Repos on another family keep it until they migrate as a whole. |

## References

- [naming](references/naming.md): identifiers, packages, constants, type parameters, acronyms.
- [classes-records](references/classes-records.md): immutability, records, sealed types, visibility, utility classes.
- [exceptions](references/exceptions.md): checked vs unchecked, causes, swallowing, resources.
- [nulls-optional](references/nulls-optional.md): JSpecify, `Optional`, null checks.
- [generics-collections-streams](references/generics-collections-streams.md): raw types, immutable collections, streams, `var`.
- [concurrency](references/concurrency.md): executors, virtual threads, `CompletableFuture`, shared state.
- [testing](references/testing.md): JUnit 5, AssertJ, Mockito, test structure.
- [bdd](references/bdd.md): Cucumber-JVM, shared Gherkin features, strict runs.
- [api-package-design](references/api-package-design.md): packages, public surface, method signatures, Javadoc.
- [patterns](references/patterns.md): modern idioms and the over-abstraction ban.
