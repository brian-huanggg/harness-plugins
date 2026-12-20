#!/usr/bin/env bash
# Consistency: every lint:<linter> tag in the skill references has a fixture and is enabled in the bundled config.
set -u
source "$(dirname "$0")/lib.sh"

echo "lint tag consistency"

# enabled_linters <config>: linter names under linters.enable.
enabled_linters() {
  awk '
    /^linters:/ {inl=1; next}
    inl && /^[^ #]/ {inl=0}
    inl && /^  enable:/ {en=1; next}
    inl && en && /^  [^ -]/ {en=0}
    inl && en && /^    - / {sub(/^    - /,""); sub(/[ #].*/,""); print}
  ' "$1"
}

# check_tags <skills_dir> <fixtures_dir> <config>: print one line per problem.
check_tags() {
  local skills="$1" fixtures="$2" config="$3" tag enabled
  [ -d "$skills" ] || return 0
  enabled="$(enabled_linters "$config")"
  while IFS= read -r tag; do
    [ -n "$tag" ] || continue
    [ -d "$fixtures/$tag" ] || echo "lint:$tag has no fixture in tests/fixtures/$tag"
    grep -qx "$tag" <<<"$enabled" || echo "lint:$tag is not enabled in the bundled config"
  done < <(find "$skills" -name '*.md' -type f -exec grep -ohE 'lint:[a-z][a-z0-9_-]*' {} + 2>/dev/null | sed 's/^lint://' | sort -u)
}

# Real plugin: must be consistent (vacuously true while no skills exist).
problems="$(check_tags "$PLUGIN_SRC/skills" "$TESTS_DIR/fixtures" "$PLUGIN_SRC/config/golangci.yml")"
assert_eq "plugin skill tags match fixtures and config" "" "$problems"

# Every fixture dir names an enabled linter; every enabled linter has fixtures/<name>/{base,bad}.
enabled_all="$(enabled_linters "$PLUGIN_SRC/config/golangci.yml")"
[ -n "$enabled_all" ] || bad "bundled config lists enabled linters" "parsed none"
for d in "$TESTS_DIR"/fixtures/*/; do
  n="$(basename "$d")"
  if grep -qx "$n" <<<"$enabled_all"; then ok "fixture $n names an enabled linter"; else bad "fixture $n names an enabled linter" "not in config"; fi
done
while IFS= read -r n; do
  [ -n "$n" ] || continue
  if [ -d "$TESTS_DIR/fixtures/$n/base" ] && [ -d "$TESTS_DIR/fixtures/$n/bad" ]; then
    ok "enabled linter $n has base+bad fixtures"
  else
    bad "enabled linter $n has base+bad fixtures" "missing tests/fixtures/$n/{base,bad}"
  fi
done <<<"$enabled_all"

# Self-test of the checker with synthetic skills.
T="$(mktemp -d)"
mkdir -p "$T/skills/golang/references" "$T/fixtures/errcheck"
printf '%s\n' 'Rule: wrap errors. lint:errcheck' 'Other: judgment' >"$T/skills/golang/references/e.md"
assert_eq "self-test: good tag passes" "" "$(check_tags "$T/skills" "$T/fixtures" "$PLUGIN_SRC/config/golangci.yml")"
printf '%s\n' 'Rule x. lint:nofixture' >"$T/skills/golang/references/f.md"
assert_contains "self-test: missing fixture fails" "$(check_tags "$T/skills" "$T/fixtures" "$PLUGIN_SRC/config/golangci.yml")" "lint:nofixture has no fixture"
mkdir -p "$T/fixtures/nofixture"
assert_contains "self-test: linter absent from config fails" "$(check_tags "$T/skills" "$T/fixtures" "$PLUGIN_SRC/config/golangci.yml")" "lint:nofixture is not enabled"
assert_eq "self-test: no skills dir passes" "" "$(check_tags "$T/none" "$T/fixtures" "$PLUGIN_SRC/config/golangci.yml")"
rm -rf "$T"

finish
