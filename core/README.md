# core

The workflow plugins of the `harness-plugins` marketplace.

Skills copied from `pstack`, `mattpocock-skills`,
`janestreet/agent_skills` and `anthropics/skills`.
Copies are unmodified, except `learn`, which has local edits, `tdd` and `frontend-design`, which add
`disable-model-invocation: true` to their frontmatter, `blast-radius`, which
drops references to skills not vendored here, and renamed skills. See
`NOTICE.md` for renames, upstream sources and licenses (MIT; `frontend-design`
is Apache-2.0).
`router` is original, not vendored.

| Plugin | Skills |
| --- | --- |
| `router` | start |
| `spec` | restate, grill, reframe, sharpen, spec, tickets |
| `implement` | verifier, tdd, handoff, explain, frontend-design, learn |
| `review` | correct, retro, codify, deepen, blast-radius |

## Install

```text
/plugin marketplace add brian-huanggg/harness-plugins
/plugin install router@harness-plugins
```

The four plugins install separately and share one version with every other
plugin in the marketplace.
