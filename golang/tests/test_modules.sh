#!/usr/bin/env bash
set -u
source "$(dirname "$0")/lib.sh"
resolve_real_tools

echo "multi-module"

BAD=$'// Package x is a test.\npackage x\n\nimport "os"\n\nfunc F() { os.Remove("x") }\n'
CLEAN=$'// Package x is a test.\npackage x\n\nfunc F() {}\n'
mod() { printf 'module example.com/%s\n\ngo 1.22\n' "$1"; }

new_env
install_lint_logger
LOG="$LINT_LOG"

write_file go.work $'go 1.22\n\nuse (\n\t./a\n\t./b\n\t./c\n)\n'
write_file a/go.mod "$(mod a)"
write_file b/go.mod "$(mod b)"
write_file c/go.mod "$(mod c)"
for m in a b c; do write_file $m/x/x.go "$CLEAN"; write_file $m/y/y.go "$CLEAN"; done
commit_all
write_file c/x/x.go "$BAD"   # user edit, never touched by the agent
agent_edit a/x/x.go "$BAD"
agent_edit a/y/y.go $'// Package y is a test.\npackage y\n\nfunc F() { println("y") }\n'
agent_edit b/x/x.go "$BAD"
: >"$LOG"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "modules: blocked" 2 "$RC"
assert_contains "modules: module a reported" "$ERR" "a/x/x.go"
assert_contains "modules: module b reported" "$ERR" "b/x/x.go"
assert_not_contains "modules: untouched module c ignored" "$ERR" "c/x/x.go"
assert_eq "modules: one lint run per edited module" 2 "$(wc -l <"$LOG" | tr -d ' ')"
assert_eq "modules: both edited module roots linted (full real paths)" "$(cd -P "$WORK/a" && pwd -P)"$'\n'"$(cd -P "$WORK/b" && pwd -P)" "$(sort "$LOG")"

# A nested go.mod owns its files: the outer module is not linted for them.
new_env
install_lint_logger
LOG="$LINT_LOG"
write_file go.mod "$(mod outer)"
write_file inner/go.mod "$(mod inner)"
write_file inner/x/x.go "$CLEAN"
commit_all
agent_edit inner/x/x.go "$BAD"
: >"$LOG"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "nested: blocked" 2 "$RC"
assert_eq "nested: only inner module linted" "$(cd -P "$WORK/inner" && pwd -P)" "$(sort -u "$LOG")"

finish
