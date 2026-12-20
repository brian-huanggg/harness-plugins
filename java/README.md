# java

The Java and Spring Boot plugin of the `harness-plugins` marketplace. It
enforces Google's Java Style Guide (with Effective Java for gaps) and Spring
Boot practice through hooks and guidance skills.

## Install

```text
/plugin marketplace add brian-huanggg/harness-plugins
/plugin install java@harness-plugins
```

Requires `jq` on your PATH. The hooks also use google-java-format, Checkstyle
and PMD when they are installed. Checkstyle and PMD need JDK 21 or newer. If a
tool is missing or broken, the hooks print one notice per session naming the
tool and the fix. They never block because of tooling and never download
anything.

## What it does

- **Format on edit.** After the agent edits a `.java` file, the hook runs
  google-java-format on it, but only if the repo opted in: Spotless configured
  with `googleJavaFormat()`, or a `.google-java-format` marker file at the repo
  root. Other repos are never reformatted. On the first Java edit of a session
  it reminds the agent to load the `java` skill, and the `spring` skill when the
  module builds with Spring Boot.
- **Lint on stop.** When the agent tries to finish, the hook runs Checkstyle
  and PMD on the Java files it changed and reports only findings on lines
  changed since `HEAD`. If any remain, the agent is blocked and shown them,
  along with any new suppressions. After 3 blocked stops in a row the hook lets
  the stop through with a warning. A run over the timeout gives a notice and
  lets the stop through.
- **Config.** A repo's own Checkstyle config and PMD ruleset always win.
  Without one, the plugin lints with its bundled curated configs and never
  writes them into your repo.
- **Skills.** The `java` skill is a short core with references for naming,
  classes and records, exceptions, nulls, collections and streams, concurrency,
  testing, API design, and patterns. The `spring` skill covers Spring Boot
  configuration, web, data, security, testing, and observability, and applies
  only when Spring Boot is in the build. Each rule is tagged
  `lint:<tool>:<rule>` or `judgment`. Existing repo conventions beat plugin
  guidance, and rules follow the build's declared Java version. The supported
  floor is Java 17 and Spring Boot 3.x.

## Bootstrap

`/java:bootstrap` copies the curated Checkstyle and PMD configs into
conventional paths and writes the `.google-java-format` marker. It also prints
Gradle (Kotlin DSL) and Maven snippets for Error Prone, NullAway, SpotBugs and
full-classpath PMD. Only you can run it. It refuses if any target file already
exists and never edits your build files.

## Attribution

See [NOTICE.md](NOTICE.md).
