# java

The Java and Spring Boot plugin of the `harness-plugins` marketplace. It gives
the agent guidance based on Google's Java Style Guide (with Effective Java for
gaps) and Spring Boot practice.

> **Guidance only.** The format-on-edit and lint-on-stop hooks, the bundled
> Checkstyle and PMD configs and the `bootstrap` command are planned but not in
> this plugin yet. Until they are, run your own formatter and linters.

## Install

See [Install](../README.md#install) for Claude and Codex. The plugin name is
`java`.

## What it does

- **`java` skill.** A short core with references for naming, classes and
  records, exceptions, nulls, collections and streams, concurrency, testing, BDD,
  API design, and patterns.
- **`spring` skill.** Covers Spring Boot configuration, web, data, security,
  testing, and observability. It applies only when Spring Boot is in the build.

Each rule is tagged `lint:<tool>:<rule>`, meaning Checkstyle or PMD can check it,
or `judgment`. Existing repo conventions beat plugin guidance, and rules follow
the build's declared Java version. The supported floor is Java 17 and Spring
Boot 3.x.

## Attribution

See [NOTICE.md](NOTICE.md).
