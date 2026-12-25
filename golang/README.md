# golang

The Go plugin of the `harness-plugins` marketplace. It enforces Google's Go
Style Guide (with Uber's guide for gaps) through hooks and a guidance skill.

## Install

See [Install](../README.md#install) for Claude and Codex. The plugin name is
`golang`. Codex skips the hooks until you trust them: run `codex`, then `/hooks`.

Requires `go`, `golangci-lint` 2.x and `jq` on your PATH. If one is missing or
broken, the hooks print one notice per session naming the tool and the fix. They
never block because of tooling.

## What it does

- **Format on edit.** After the agent edits a `.go` file, the hook runs
  `golangci-lint fmt` on it, using your repo's config if it has one and the
  bundled config otherwise. It falls back to `gofmt -w` if golangci-lint is
  unavailable. On the first Go edit of a session it reminds the agent to load
  the `golang` skill.
- **Lint on stop.** When the agent tries to finish, the hook lints the Go
  modules it touched and reports only issues on lines changed since `HEAD`. If
  issues remain, the agent is blocked and shown them, along with any new
  `//nolint` comments. After 3 blocked stops in a row the hook lets the stop
  through with a warning. A lint run over 120 seconds gives a notice and lets
  the stop through.
- **Config.** A repo's own golangci-lint config always wins. Without one, the
  plugin lints with its bundled strict config and never writes it into your
  repo.
- **Skill.** The `golang` skill is a short core with references for naming,
  errors, concurrency, testing, API and package design, and patterns. Each rule
  is tagged `lint:<linter>` or `judgment`. Existing repo conventions beat plugin
  guidance, and rules follow the module's `go` directive.

## Bootstrap

`/golang:bootstrap` (`$golang:bootstrap` in Codex) copies the bundled config into the repo root as
`.golangci.yml`. Only you can run it. It refuses if a golangci-lint config
already exists.

## Attribution

See [NOTICE.md](NOTICE.md).
