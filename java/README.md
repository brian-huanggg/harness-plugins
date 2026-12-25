# java

The Java and Spring Boot plugin of the `harness-plugins` marketplace. It
enforces Google's Java Style Guide (with Effective Java for gaps) and Spring
Boot practice through hooks and guidance skills.

## Install

See [Install](../README.md#install) for Claude and Codex. The plugin name is
`java`. Codex skips the hooks until you trust them: run `codex`, then `/hooks`.

Requires `jq` on your PATH. The hooks also use these tools when they are
installed:

| Tool | Version |
| --- | --- |
| google-java-format | any recent version |
| Checkstyle | 13.10 or newer for the bundled config; needs JDK 21 or newer |
| PMD | 7 |

If a tool is missing or broken, the hooks print one notice per session naming the
tool and the fix. They never block because of tooling and never download
anything.

## What it does

- **Format on edit.** After the agent edits a `.java` file, the hook runs
  google-java-format on it, but only if the repo opted in: Spotless configured
  with `googleJavaFormat()`, or a `.google-java-format` marker file at the repo
  root. It follows Spotless's AOSP setting, and keeps unused imports because the
  code that needs them often comes in the next edit. Other repos are never
  reformatted. On the first Java edit of a session it reminds the agent to load
  the `java` skill, and the `spring` skill when the module builds with Spring
  Boot.
- **Lint on stop.** When the agent tries to finish, the hook runs Checkstyle
  and PMD on the Java files it changed and reports only findings on lines
  changed since `HEAD`. If any remain, the agent is blocked and shown them,
  along with any new suppressions. After 3 blocked stops in a row the hook lets
  the stop through with a warning. Both linters share 120 seconds
  (`JAVA_LINT_TIMEOUT` changes that, up to about 290); past it, the hook gives a
  notice and skips what is left.
- **Config.** A repo's own Checkstyle config and PMD ruleset always win: a file
  named in `pom.xml` or `build.gradle(.kts)`, or one at a conventional path such
  as `config/checkstyle/checkstyle.xml` or `config/pmd/ruleset.xml`. If the build
  names one the hook cannot resolve, it skips that linter with a notice. Without
  one, the plugin lints with its bundled curated configs and never writes them
  into your repo.
- **Skills.** The `java` skill is a short core with references for naming,
  classes and records, exceptions, nulls, collections and streams, concurrency,
  testing, BDD, API design, and patterns. The `spring` skill covers Spring Boot
  configuration, web, data, security, testing, and observability, and applies
  only when Spring Boot is in the build. Each rule is tagged
  `lint:<tool>:<rule>` or `judgment`. Existing repo conventions beat plugin
  guidance, and rules follow the build's declared Java version. The supported
  floor is Java 17 and Spring Boot 3.x.

## Bootstrap

`/java:bootstrap` (`$java:bootstrap` in Codex) copies the curated Checkstyle and
PMD configs into `config/checkstyle/checkstyle.xml` and `config/pmd/ruleset.xml`,
and writes the `.google-java-format` marker. It also prints Gradle (Kotlin DSL)
and Maven snippets for Error Prone, NullAway, SpotBugs and
full-classpath PMD. Only you can run it. It refuses if any target file, or
another Checkstyle or PMD config of yours, already exists, and it never edits
your build files.

## Attribution

See [NOTICE.md](NOTICE.md).
