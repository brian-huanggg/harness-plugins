---
name: bootstrap
description: Copy the plugin's curated Checkstyle and PMD configs and the google-java-format opt-in marker into the current repo, and print build snippets for Error Prone, NullAway, SpotBugs and full-classpath PMD. Run by the user only.
disable-model-invocation: true
---

Run `../../scripts/bootstrap.sh` from the user's repository and report its result to the user. The path is relative to the directory holding this SKILL.md: resolve it to an absolute path first, and do not change into the plugin directory.

The script does three things:

1. Copies the curated Checkstyle config to `config/checkstyle/checkstyle.xml` and the curated PMD ruleset to `config/pmd/ruleset.xml` at the repository root, the conventional Gradle paths. Maven plugin configuration can point at the same files.
2. Writes an empty `.google-java-format` marker at the repository root. The marker opts the repo in to formatting by the format-on-edit hook, with Google defaults.
3. Prints Gradle (Kotlin DSL) and Maven snippets for compile-time and CI checks the hooks do not run: Error Prone with NullAway in JSpecify mode, SpotBugs, and the PMD build plugin using the same ruleset with the real classpath.

It refuses, and changes nothing, if any of the target files already exists, or if the repository keeps its own Checkstyle or PMD config under another conventional name. It never edits `build.gradle.kts`, `pom.xml` or any other build file: the user pastes the snippets in.

Report exactly what happened: the files written and their paths, or the refusal message and the existing file it found. Show the printed snippets to the user. Do not edit the configs, overwrite an existing file, retry with a different path, or add the snippets to a build file yourself.
