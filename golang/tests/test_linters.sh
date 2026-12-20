#!/usr/bin/env bash
# One fixture per bundled linter: committed clean (base/), then edited to violate (bad/).
set -u
source "$(dirname "$0")/lib.sh"
resolve_real_tools

echo "bundled linters"

load_tree() { # <dir>: copy fixture files into WORK, stripping .txt; prints relative names
  local dir="$1" f rel
  while IFS= read -r f; do
    rel="${f#"$dir"/}"; rel="${rel%.txt}"
    write_file "$rel" "$(cat "$f")"$'\n'
    echo "$rel"
  done < <(find "$dir" -type f -name '*.txt' | sort)
}

for fx in "$TESTS_DIR"/fixtures/*/; do
  linter="$(basename "$fx")"
  [ -d "$fx/base" ] || continue
  new_env
  write_file go.mod "module example.com/m"$'\n\n'"go $(cat "$fx/go_version")"$'\n'
  load_tree "$fx/base" >/dev/null
  commit_all
  base_out="$(cd -P "$WORK" && PATH="$TOOLPATH" golangci-lint run --config "$ROOT/config/golangci.yml" --show-stats=false ./... 2>&1)"
  assert_eq "$linter: base fixture lints clean" "" "$base_out"
  files="$(load_tree "$fx/bad")"
  for f in $files; do run_hook format-on-edit.sh "$(edit_json "$f")"; done
  run_hook lint-on-stop.sh "$(stop_json)"
  assert_eq "$linter: violation blocks stop" 2 "$RC"
  assert_contains "$linter: issue attributed to linter" "$ERR" "($linter)"
done

# Realistic pair: HTTP handler + table test, wrapped errors, ctx use. Base is clean with the
# bundled config; bad introduces exactly one new issue.
rx="$TESTS_DIR/realistic"
new_env
write_file go.mod "module example.com/m"$'\n\n'"go $(cat "$rx/go_version")"$'\n'
load_tree "$rx/base" >/dev/null
commit_all
base_out="$(cd -P "$WORK" && PATH="$TOOLPATH" golangci-lint run --config "$ROOT/config/golangci.yml" --show-stats=false ./... 2>&1)"
assert_eq "realistic: base lints clean" "" "$base_out"
files="$(load_tree "$rx/bad")"
for f in $files; do run_hook format-on-edit.sh "$(edit_json "$f")"; done
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "realistic: bad blocks stop" 2 "$RC"
assert_eq "realistic: exactly one issue" 1 "$(grep -cE ':[0-9]+:[0-9]+: .*\([a-z]+\)$' <<<"$ERR")"
assert_contains "realistic: it is errcheck" "$ERR" "(errcheck)"

finish
