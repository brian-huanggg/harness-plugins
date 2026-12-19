# harness-plugins

Skills copied from `vendor/plugins/pstack`, `vendor/plugins/mattpocock-skills`
and `vendor/plugins/anthropic-plugins`.
Copies are unmodified, except `tdd` and `frontend-design`, which add
`disable-model-invocation: true` to their frontmatter, and renamed skills. See
`NOTICE.md` for renames, upstream sources and licenses (MIT; `frontend-design`
is Apache-2.0).
`router` is original, not vendored.

| Plugin | Skills |
| --- | --- |
| `router` | start |
| `spec` | restate, grill, reframe, sharpen, spec, tickets |
| `implement` | verifier, tdd, handoff, explain, frontend-design |
| `review` | correct, retro, codify, deepen |

## Install

```sh
npm install @johnnyboy11234/harness-plugins
claude plugin marketplace add ./node_modules/@johnnyboy11234/harness-plugins
claude plugin install router@harness-plugins
```
