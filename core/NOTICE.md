# Notice

Most skills in this repository are copies of third-party work, mostly
unmodified. All are licensed under the MIT License except `frontend-design`,
which is licensed under Apache-2.0. The `router` plugin is original.

## Upstream sources

| Upstream | Copyright | Pinned commit |
| --- | --- | --- |
| [mattpocock/skills](https://github.com/mattpocock/skills) | (c) 2026 Matt Pocock | `349eb107553f051004ac8fb48323ba4e0e804193` |
| [anthropics/skills](https://github.com/anthropics/skills) | (c) Anthropic, PBC; Apache-2.0, see `implement/skills/frontend-design/LICENSE.txt` | `c82f95bc9d46711013adb11f692bcd915f559ce0` |
| [janestreet/agent_skills](https://github.com/janestreet/agent_skills) | (c) 2026 Jane Street Group, LLC | `45a7e47ad18b692e0df94df5619bc38b482f3d51` |
| [backnotprop/pstack](https://github.com/backnotprop/pstack), mirror of [cursor/plugins/pstack](https://github.com/cursor/plugins/tree/main/pstack) | (c) 2026 Lauren Tan | `9e96163f882f3d9450a116ad7567c189a986ac3a` |

## Skill origins

- mattpocock/skills: `grill` (from `grill-me`, `grilling`), `spec` (from
  `to-spec`), `tickets` (from `to-tickets`), `handoff`, `tdd`, `deepen`
  (from `improve-codebase-architecture`), `retro`, `codebase-design`,
  `implement`
- pstack: `restate` (from `in-your-own-words`), `reframe`, `sharpen`,
  `explain` (from `bro`), `verifier` (from `create-verification-skill`),
  `correct`, `codify` (from `no-prose`), `blast-radius`
- Local changes: `tdd` and `frontend-design` add
  `disable-model-invocation: true` to their frontmatter (`frontend-design`
  is the Apache-2.0 modification notice). Skills marked "from" are renamed;
  `grill` merges the
  `grill-me` wrapper into `grilling`. Each skill's upstream
  `agents/openai.yaml` (Codex UI metadata) was removed; the `agents/openai.yaml`
  files here are original and only make user-started skills manual in Codex.
  `blast-radius` drops its references to
  `how`, `why`, `arena` and `unslop`, which are not vendored.
  `implement` is adapted: it picks between direct edits, `tdd` and `bdd`,
  checks acceptance criteria, and does not commit or run `code-review`. All
  other copies are unmodified.
- anthropics/skills:
  `frontend-design`
- janestreet/agent_skills: `learn` (renamed from
  `socratic-tutor`). Local changes: shortens the description and adds
  learning-intent and Chinese trigger phrases, marks unconfirmed levels as
  provisional, records passed checks in "save state", and adds a "stop"
  command. Adds optional interactive pages (`references/`), which are original.
- original: `start` (plugin `router`)

## License text

The mattpocock, pstack and janestreet upstreams use the same MIT terms, shown once per
copyright holder. `frontend-design` keeps its own Apache-2.0 `LICENSE.txt`.

### Matt Pocock

MIT License

Copyright (c) 2026 Matt Pocock

### Lauren Tan

MIT License

Copyright (c) 2026 Lauren Tan

### Jane Street

MIT License

Copyright (c) 2026 Jane Street Group, LLC

### Terms (apply to all three)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
