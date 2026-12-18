# harness-plugins

Skills copied from `vendor/plugins/pstack` and `vendor/plugins/mattpocock-skills`.
Copies are unmodified, except `tdd`, which adds `disable-model-invocation: true`
to its frontmatter, and renamed skills. See `NOTICE.md` for renames, upstream
sources and license (MIT).
`router` is original, not vendored.

| Plugin | Skills |
| --- | --- |
| `router` | start |
| `spec` | restate, grill, reframe, sharpen, spec, tickets |
| `implement` | verifier, tdd, handoff, explain |
| `review` | correct, retro, codify, deepen |

## Install

```sh
npm install @johnnyboy11234/harness-plugins
claude plugin marketplace add ./node_modules/@johnnyboy11234/harness-plugins
claude plugin install router@harness-plugins
```
