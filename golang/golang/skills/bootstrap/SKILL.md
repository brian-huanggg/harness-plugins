---
name: bootstrap
description: Copy the plugin's bundled golangci-lint config into the current repo root as .golangci.yml. Run by the user only.
disable-model-invocation: true
---

Run `../../scripts/bootstrap.sh` from the user's repository and report its result to the user. The path is relative to the directory holding this SKILL.md: resolve it to an absolute path first, and do not change into the plugin directory.

The script copies the bundled golangci-lint config to the repository root as `.golangci.yml`. It refuses, and changes nothing, if any golangci-lint config already exists.

Report exactly what happened: the file written and its path, or the refusal message and the existing config it found. Do not edit the config, overwrite an existing one, or retry with a different path.
