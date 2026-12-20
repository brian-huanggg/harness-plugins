#!/usr/bin/env bash
# Copy the bundled golangci-lint config to the repo root as .golangci.yml.
# Refuses to overwrite any existing golangci-lint config in that root.
set -u

PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT:-$(dirname "$0")/..}"
SRC="$PLUGIN_ROOT/config/golangci.yml"

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || ROOT="$PWD"

if [ ! -f "$SRC" ]; then
  echo "bootstrap: bundled config not found: $SRC" >&2
  exit 1
fi

for name in .golangci.yml .golangci.yaml .golangci.toml .golangci.json; do
  if [ -e "$ROOT/$name" ] || [ -L "$ROOT/$name" ]; then
    echo "bootstrap: $ROOT/$name already exists; not overwriting" >&2
    exit 1
  fi
done

cp "$SRC" "$ROOT/.golangci.yml" || exit 1
echo "Wrote $ROOT/.golangci.yml"
