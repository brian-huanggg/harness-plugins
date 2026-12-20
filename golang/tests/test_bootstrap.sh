#!/usr/bin/env bash
set -u
source "$(dirname "$0")/lib.sh"
resolve_real_tools

# bootstrap runs from the plugin source; CLAUDE_PLUGIN_ROOT points at it so
# the bundled config is the real one, compared independently with cmp below.
BOOT="$PLUGIN_SRC/scripts/bootstrap.sh"
BUNDLED="$PLUGIN_SRC/config/golangci.yml"

# run_bootstrap <dir>: run bootstrap.sh with cwd <dir>; sets RC, OUT, ERR.
run_bootstrap() {
  local o e
  o="$(mktemp)"; e="$(mktemp)"
  (
    cd "$1" || exit 99
    CLAUDE_PLUGIN_ROOT="${BOOT_ROOT:-$PLUGIN_SRC}" "$BOOT" >"$o" 2>"$e"
  )
  RC=$?
  OUT="$(cat "$o")"; ERR="$(cat "$e")"
  rm -f "$o" "$e"
}

echo "bootstrap"

# Case 1: clean repo gets an exact copy of the bundled config.
new_env
run_bootstrap "$WORK"
assert_eq "clean: exit 0" 0 "$RC"
assert_contains "clean: stdout names file" "$OUT" ".golangci.yml"
assert_eq "clean: stderr empty" "" "$ERR"
if [ -f "$WORK/.golangci.yml" ] && cmp -s "$BUNDLED" "$WORK/.golangci.yml"; then
  ok "clean: .golangci.yml identical to bundled config"
else
  bad "clean: .golangci.yml identical to bundled config" "file missing or differs from $BUNDLED"
fi

# Case 2: existing .golangci.yml is refused and left untouched.
new_env
printf 'version: "2"\n# repo-owned\n' >"$WORK/.golangci.yml"
before="$(cat "$WORK/.golangci.yml")"
run_bootstrap "$WORK"
assert_eq "existing yml: exit 1" 1 "$RC"
assert_contains "existing yml: stderr names file" "$ERR" ".golangci.yml"
assert_eq "existing yml: stdout empty" "" "$OUT"
assert_eq "existing yml: file untouched" "$before" "$(cat "$WORK/.golangci.yml")"

# Case 3: each other config name is refused; no .golangci.yml is created.
for name in .golangci.yaml .golangci.toml .golangci.json; do
  new_env
  printf 'existing\n' >"$WORK/$name"
  run_bootstrap "$WORK"
  assert_eq "existing $name: exit 1" 1 "$RC"
  assert_contains "existing $name: stderr names file" "$ERR" "$name"
  if [ -e "$WORK/.golangci.yml" ]; then
    bad "existing $name: no .golangci.yml created" "found $WORK/.golangci.yml"
  else
    ok "existing $name: no .golangci.yml created"
  fi
done

# Case 4: run from a subdirectory writes to the repo root, not the cwd.
new_env
mkdir -p "$WORK/pkg/deep"
run_bootstrap "$WORK/pkg/deep"
assert_eq "subdir: exit 0" 0 "$RC"
if [ -f "$WORK/.golangci.yml" ] && cmp -s "$BUNDLED" "$WORK/.golangci.yml"; then
  ok "subdir: root .golangci.yml identical to bundled config"
else
  bad "subdir: root .golangci.yml identical to bundled config" "file missing or differs from $BUNDLED"
fi
if [ -e "$WORK/pkg/deep/.golangci.yml" ]; then
  bad "subdir: nothing written in subdirectory" "found $WORK/pkg/deep/.golangci.yml"
else
  ok "subdir: nothing written in subdirectory"
fi

# Case 5: dangling symlink named like a config is refused, target not created.
new_env
ln -s "$SANDBOX/nowhere" "$WORK/.golangci.yml"
run_bootstrap "$WORK"
assert_eq "dangling symlink: exit 1" 1 "$RC"
assert_contains "dangling symlink: stderr names file" "$ERR" ".golangci.yml"
if [ -e "$SANDBOX/nowhere" ]; then bad "dangling symlink: target not created" "created $SANDBOX/nowhere"; else ok "dangling symlink: target not created"; fi
assert_eq "dangling symlink: link intact" "$SANDBOX/nowhere" "$(readlink "$WORK/.golangci.yml")"

# Case 6: outside any git repo, falls back to $PWD.
NOGIT="$(mktemp -d)"; CLEANUP_DIRS+=("$NOGIT")
run_bootstrap "$NOGIT"
assert_eq "no git: exit 0" 0 "$RC"
if [ -f "$NOGIT/.golangci.yml" ] && cmp -s "$BUNDLED" "$NOGIT/.golangci.yml"; then
  ok "no git: config written to \$PWD"
else
  bad "no git: config written to \$PWD" "missing or differs in $NOGIT"
fi

# Case 7: existing config at the repo root is refused when running from a subdirectory.
new_env
mkdir -p "$WORK/pkg/deep"
printf 'version: "2"\n# repo-owned\n' >"$WORK/.golangci.yml"
before="$(cat "$WORK/.golangci.yml")"
run_bootstrap "$WORK/pkg/deep"
assert_eq "subdir + root config: exit 1" 1 "$RC"
assert_contains "subdir + root config: stderr names root file" "$ERR" "$(cd -P "$WORK" && pwd -P)/.golangci.yml"
assert_eq "subdir + root config: untouched" "$before" "$(cat "$WORK/.golangci.yml")"
[ -e "$WORK/pkg/deep/.golangci.yml" ] && bad "subdir + root config: nothing in subdir" "found" || ok "subdir + root config: nothing in subdir"

# Case 8: missing bundled config exits 1 with a message, writes nothing.
new_env
EMPTY="$SANDBOX/emptyroot"; mkdir -p "$EMPTY"
BOOT_ROOT="$EMPTY" run_bootstrap "$WORK"
assert_eq "missing bundled: exit 1" 1 "$RC"
assert_contains "missing bundled: stderr says so" "$ERR" "bundled config not found"
assert_eq "missing bundled: stdout empty" "" "$OUT"
[ -e "$WORK/.golangci.yml" ] && bad "missing bundled: nothing written" "found" || ok "missing bundled: nothing written"

finish
