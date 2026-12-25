# Harness Plugins — Give your agents new skills.

One plugin marketplace for Claude and Codex. Add it once and install only the
plugins you want.

<img src="assets/banner.png" alt="Harness Plugins — Give your agents new skills." width="100%">

## Install

### Script: Claude Code and Codex

Needs `claude`, `codex` or the ChatGPT desktop app on your machine. It installs
into each one it finds, using that tool's own plugin commands.

```bash
curl -fsSL https://raw.githubusercontent.com/brian-huanggg/harness-plugins/main/install.sh | bash
```

This installs `router`, `spec`, `implement` and `review`. Name plugins to choose
your own, and add `--claude` or `--codex` to pick one tool:

```bash
curl -fsSL https://raw.githubusercontent.com/brian-huanggg/harness-plugins/main/install.sh | bash -s -- --codex spec golang
```

### Claude Desktop

1. Open **Plugins** in the sidebar, or **Customize > Plugins**.
2. Select **Add > Add marketplace** and enter `brian-huanggg/harness-plugins`.
3. Add the plugins you want.

This covers Chat, Cowork and the Code tab. Claude Code on the same account picks
the plugins up at its next start. The script does not reach Chat or Cowork.

### Claude Code by hand

```text
/plugin marketplace add brian-huanggg/harness-plugins
/plugin install <plugin>@harness-plugins
```

### Codex and the ChatGPT desktop app by hand

```bash
codex plugin marketplace add brian-huanggg/harness-plugins
codex plugin add <plugin>@harness-plugins
```

The ChatGPT desktop app shares this setup. Restart it after installing.

## What works where

| | Skills | Go and Java hooks | Start a skill |
| --- | --- | --- | --- |
| Claude Code, Claude Desktop Code tab | yes | yes | `/spec:grill` |
| Claude Desktop Cowork | yes | yes | `/spec:grill` |
| Claude Desktop Chat | yes | mostly ignored | `/`, then pick it |
| Codex CLI | yes | after you trust them in `/hooks` | `$spec:grill` |
| ChatGPT desktop app | yes | local tasks, after you trust them | `@`, then pick it |

An install from the script or `codex` stays on that computer: ChatGPT on the web
and on phones does not see it. The Codex IDE extension has no plugin support.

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
still works on its own command. In Codex, type
`$router:start`.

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

Codex reads the same `.claude-plugin` files, so there is no second manifest. To
keep a skill working in both:

- If `SKILL.md` sets `disable-model-invocation: true`, add `agents/openai.yaml`
  with `policy.allow_implicit_invocation: false`.
- Refer to plugin files by a path relative to `SKILL.md`, not
  `${CLAUDE_PLUGIN_ROOT}`. Hooks may use that variable; Codex sets it for them.
- List a new `core` skill in the table in `core/router/skills/start/SKILL.md`.

## Development and releases

Edit plugins in this repository. The Go hook tests need Go, `golangci-lint`
2.15.0 and `jq`. The Java hook tests need `jq`, and also run google-java-format,
Checkstyle and PMD when all three are on your PATH:

```bash
bash golang/tests/run.sh
bash java/tests/run.sh
bash tests/test_install.sh
python3 tests/test_skills.py --codex
```

`--codex` installs every plugin into a temporary Codex home and needs `codex` on
your PATH. Leave it out to run only the static checks.

For the core skills, the first command checks metadata and references between
skills. The second runs the `/start` routing cases through
your `claude` CLI, which costs tokens, so run it after changing `/start` or
`/implement`:

```bash
python3 core/tests/check_skills.py
python3 core/tests/route.py
```

Merges to `main` with Conventional Commit messages make release-please open a
release pull request. Merging it tags `harness-plugins-v<version>`.

Publishing to npm is manual: run the Release workflow from `main`. It needs the
`NPM_TOKEN` repository secret.
