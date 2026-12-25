#!/usr/bin/env bash
# Copy the bundled Checkstyle and PMD configs into the repo, opt it in to
# google-java-format, and print build snippets. Changes nothing if the repo
# already has any of these files.
set -u

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/config"
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || ROOT="$PWD"

CHECKSTYLE=config/checkstyle/checkstyle.xml
PMD=config/pmd/ruleset.xml
MARKER=.google-java-format

for f in checkstyle.xml pmd.xml build-snippets.md; do
  if [ ! -f "$SRC/$f" ]; then
    echo "bootstrap: bundled config not found: $SRC/$f" >&2
    exit 1
  fi
done

# The names after the three targets are the other places the lint hook looks for
# a repo's own config (find_config in common.sh); a new file would override them.
for name in "$CHECKSTYLE" "$PMD" "$MARKER" \
  checkstyle.xml .checkstyle.xml \
  config/pmd/pmd.xml pmd-ruleset.xml pmd.xml ruleset.xml; do
  if [ -e "$ROOT/$name" ] || [ -L "$ROOT/$name" ]; then
    echo "bootstrap: $ROOT/$name already exists; nothing was written" >&2
    exit 1
  fi
done

# None of the three targets existed above, so a failed run removes only its own files.
if ! { mkdir -p "$ROOT/config/checkstyle" "$ROOT/config/pmd" &&
  cp "$SRC/checkstyle.xml" "$ROOT/$CHECKSTYLE" &&
  cp "$SRC/pmd.xml" "$ROOT/$PMD" &&
  : >"$ROOT/$MARKER"; }; then
  rm -f "${ROOT:?}/${CHECKSTYLE:?}" "${ROOT:?}/${PMD:?}" "${ROOT:?}/${MARKER:?}"
  echo "bootstrap: could not write to $ROOT; nothing was kept" >&2
  exit 1
fi

printf 'Wrote %s\n' "$ROOT/$CHECKSTYLE" "$ROOT/$PMD" "$ROOT/$MARKER"
echo
cat "$SRC/build-snippets.md"
