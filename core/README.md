# core

The workflow plugins of the `harness-plugins` marketplace.

Skills copied from `pstack`, `mattpocock-skills`,
`janestreet/agent_skills` and `anthropics/skills`.
Copies are unmodified, except `learn`, which has local edits, `tdd` and `frontend-design`, which add
`disable-model-invocation: true` to their frontmatter, `blast-radius`, which
drops references to skills not vendored here, `implement`, which is adapted,
and renamed skills. See `NOTICE.md` for renames, upstream sources and licenses (MIT; `frontend-design`
is Apache-2.0).
Skills that only the user may start also gain an `agents/openai.yaml`, which sets
the same rule for Codex.
`router` is original, not vendored.

| Plugin | Skills |
| --- | --- |
| `router` | start |
| `spec` | restate, grill, reframe, sharpen, spec, tickets |
| `implement` | implement, verifier, tdd, bdd, codebase-design, handoff, explain, frontend-design, learn |
| `review` | correct, retro, codify, deepen, blast-radius |

## Install

See [Install](../README.md#install) for Claude and Codex.

`/start` (in `router`) runs skills from the other three, so install all four.
The plugins install separately and share one version with every other
plugin in the marketplace.
