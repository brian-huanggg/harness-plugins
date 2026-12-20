#!/usr/bin/env bash
set -u
source "$(dirname "$0")/lib.sh"
resolve_real_tools

echo "nolint"

BASE=$'// Package main is a test.\npackage main\n\nimport "os"\n\nfunc main() {\n\tprintln("x")\n}\n'
GOOD=$'// Package main is a test.\npackage main\n\nimport "os"\n\nfunc main() {\n\tos.Remove("x") //nolint:errcheck,gosec // best-effort cleanup\n}\n'
BAD=$'// Package main is a test.\npackage main\n\nimport "os"\n\nfunc main() {\n\tos.Remove("x") //nolint\n}\n'

# Well-formed nolint: stop passes, nolint listed in the output.
new_env
write_file go.mod "$GO_MOD"
write_file main.go "$BASE"
commit_all
agent_edit main.go "$GOOD"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "well-formed nolint: exit 0" 0 "$RC"
assert_contains "well-formed nolint: listed on stdout" "$OUT" "//nolint:errcheck,gosec // best-effort cleanup"
assert_contains "well-formed nolint: names file" "$OUT" "main.go"
assert_eq "well-formed nolint: stderr empty" "" "$ERR"

# Malformed nolint: flagged by nolintlint, and also listed.
new_env
write_file go.mod "$GO_MOD"
write_file main.go "$BASE"
commit_all
agent_edit main.go "$BAD"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "malformed nolint: exit 2" 2 "$RC"
assert_contains "malformed nolint: nolintlint flags it" "$ERR" "(nolintlint)"
assert_contains "malformed nolint: listed" "$ERR" "//nolint"
assert_contains "malformed nolint: list header" "$ERR" "nolint added"
assert_eq "malformed nolint: stdout empty on block" "" "$OUT"

# Pre-existing nolint at HEAD is not listed.
new_env
write_file go.mod "$GO_MOD"
write_file main.go "$GOOD"
commit_all
agent_edit main.go "$GOOD"$'\nfunc other() { println("z") }\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "old nolint: exit 0" 0 "$RC"
assert_not_contains "old nolint: not listed" "$OUT$ERR" "best-effort cleanup"

# Staged-but-uncommitted nolint is still "added this turn" (diff vs HEAD).
new_env
write_file go.mod "$GO_MOD"
write_file main.go "$BASE"
commit_all
write_file main.go "$GOOD"
git -C "$WORK" add main.go
run_hook format-on-edit.sh "$(edit_json main.go)"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "staged nolint: exit 0" 0 "$RC"
assert_contains "staged nolint: listed" "$OUT" "best-effort cleanup"

# No nolint added: silent.
new_env
write_file go.mod "$GO_MOD"
write_file main.go "$BASE"
commit_all
agent_edit main.go $'// Package main is a test.\npackage main\n\nfunc main() { println("y") }\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "no nolint: silent" "" "$OUT$ERR"

finish
