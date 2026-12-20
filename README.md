# harness-plugins

One Claude Code plugin marketplace for every harness plugin. Add it once and
install only the plugins you want.

```text
/plugin marketplace add brian-huanggg/harness-plugins
/plugin install <plugin>@harness-plugins
```

## Plugins

Plugins are grouped into three release units. Each unit has its own version,
changelog and tag (`<unit>-v<version>`).

| Unit | Plugin | Purpose |
| --- | --- | --- |
| `core` | `router` | `/start` recommends which harness skill fits your demand |
| `core` | `spec` | Interview, reframe, sharpen, then write spec and tickets |
| `core` | `implement` | Verification, TDD, handoff, explain, frontend design |
| `core` | `review` | Correct, retro, codify, deepen, blast-radius |
| `golang` | `golang` | Go guidance plus golangci-lint format and lint hooks |
| `java` | `java` | Java and Spring guidance plus format, Checkstyle and PMD hooks |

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
3. For a new unit, add `<unit>/package.json`, a `release-please-config.json`
   package entry and a `.release-please-manifest.json` version.
4. Run `mise run test`. The repository consistency test fails on a listed
   plugin without a folder or metadata, or a unit without a release entry.

## Mirror

This folder is mirrored one-way from the Workspace monorepo after each release.
Do not edit plugins in the mirror.
