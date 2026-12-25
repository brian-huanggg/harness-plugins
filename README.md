# harness-plugins

One Claude Code plugin marketplace for every harness plugin. Add it once and
install only the plugins you want.

```text
/plugin marketplace add brian-huanggg/harness-plugins
/plugin install <plugin>@harness-plugins
```

## Plugins

Plugins are grouped into three folders (`core`, `golang`, `java`). The whole
marketplace is one release and one npm package, so every plugin shares one
version, one changelog and one tag (`harness-plugins-v<version>`).

| Unit | Plugin | Purpose |
| --- | --- | --- |
| `core` | `router` | `/start` picks the lightest skill or flow for your demand and carries it out |
| `core` | `spec` | Interview, reframe, sharpen, then write spec and tickets |
| `core` | `implement` | Implement tickets and changes, verification, TDD, BDD, codebase design, handoff, explain, frontend design, learn |
| `core` | `review` | Correct, retro, codify, deepen, blast-radius |
| `golang` | `golang` | Go guidance plus golangci-lint format and lint hooks |
| `java` | `java` | Java and Spring guidance plus format, Checkstyle and PMD hooks |

In Codex, the same marketplace works:

```text
codex plugin marketplace add brian-huanggg/harness-plugins
codex plugin add <plugin>@harness-plugins
```

## Start here

`/start` is the only command you need to remember. Say what you want, or pass a
ticket:

```text
/start Change the login button text to "Continue"
/start Totals are sometimes wrong when discount codes stack
/start #12
```

It says how it will handle the demand, then does it. Small changes are made
directly, riskier ones go test-first, vague ones start with an interview, and
large ones become tickets that you `/start` one per session. Install `spec`,
`implement` and `review` too, since `/start` runs their skills. Every skill
still works on its own command. In Codex, pick `start` with `$` or `/skills`.

## Install from npm

The same marketplace ships as one npm package,
`@johnnyboy11234/harness-plugins`. It replaces the separate
`@johnnyboy11234/harness-golang` package.

```text
npm install -g @johnnyboy11234/harness-plugins
/plugin marketplace add "$(npm root -g)/@johnnyboy11234/harness-plugins"
/plugin install <plugin>@harness-plugins
```

## Adding a plugin

1. Create `<unit>/<plugin>/` with `.claude-plugin/plugin.json`.
2. List it in `.claude-plugin/marketplace.json` with
   `"source": "./<unit>/<plugin>"`.
3. Add the plugin to `files` in `package.json` and its `plugin.json` to
   `extra-files` in the `release-please-config.json` entry for this folder.

## Development and releases

Edit plugins in this repository. The Go hook tests need Go, `golangci-lint`
2.15.0 and `jq`:

```text
bash golang/tests/run.sh
```

For the core skills, the first command checks metadata, the `/start` table and
references between skills. The second runs the `/start` routing cases through
your `claude` CLI, which costs tokens, so run it after changing `/start` or
`/implement`:

```text
python3 core/tests/check_skills.py
python3 core/tests/route.py
```

Merges to `main` with Conventional Commit messages make release-please open a
release pull request. Merging it tags `harness-plugins-v<version>`.

Publishing to npm is manual: run the Release workflow from `main`. It needs the
`NPM_TOKEN` repository secret.
