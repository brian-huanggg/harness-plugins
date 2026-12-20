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
| `core` | `router` | `/start` recommends which harness skill fits your demand |
| `core` | `spec` | Interview, reframe, sharpen, then write spec and tickets |
| `core` | `implement` | Verification, TDD, BDD, handoff, explain, frontend design |
| `core` | `review` | Correct, retro, codify, deepen, blast-radius |
| `golang` | `golang` | Go guidance plus golangci-lint format and lint hooks |
| `java` | `java` | Java and Spring guidance plus format, Checkstyle and PMD hooks |

## Install from npm

The same marketplace ships as one npm package,
`@johnnyboy11234/harness-plugins`. It replaces the separate
`@johnnyboy11234/harness-golang` package.

```text
npm install -g @johnnyboy11234/harness-plugins
/plugin marketplace add "$(npm root -g)/@johnnyboy11234/harness-plugins"
/plugin install <plugin>@harness-plugins
```

## Moving from the old marketplaces

The old `harness-golang` marketplace and the old `harness-plugins` layout are
replaced. Remove them and add the new one:

```text
/plugin marketplace remove harness-golang
/plugin marketplace remove harness-plugins
/plugin marketplace add brian-huanggg/harness-plugins
/plugin install golang@harness-plugins
```

Reinstall each plugin you used from `harness-plugins`. Plugin names did not
change.

## Adding a plugin

1. Create `<unit>/<plugin>/` with `.claude-plugin/plugin.json`.
2. List it in `.claude-plugin/marketplace.json` with
   `"source": "./<unit>/<plugin>"`.
3. Add the plugin to `files` in `package.json` and its `plugin.json` to
   `extra-files` in the `release-please-config.json` entry for this folder.
4. Run `mise run test`. The repository consistency test fails on a listed
   plugin without a folder, metadata, `files` entry or version sync.

## Mirror

This folder is mirrored one-way from the Workspace monorepo after each release.
Do not edit plugins in the mirror.
