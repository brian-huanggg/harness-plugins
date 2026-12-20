#!/usr/bin/env bash
set -u
source "$(dirname "$0")/lib.sh"
resolve_real_tools

echo "lint-on-stop"

# Slice 1: new errcheck violation in an agent-edited package blocks the stop with the issue on stderr.
new_env
write_file go.mod "$GO_MOD"
write_file main.go $'package main\n\nfunc main() {}\n'
commit_all
agent_edit main.go $'package main\n\nimport "os"\n\nfunc main() {\n\tos.Remove("x")\n}\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "new issue: exit 2" 2 "$RC"
assert_eq "new issue: exactly one errcheck line at main.go:<line>" 1 "$(grep -cE '(^|/)main\.go:[0-9]+:[0-9]+: .*\(errcheck\)$' <<<"$ERR")"
assert_eq "new issue: stdout empty on block" "" "$OUT"

# Slice 2: clean edit passes.
new_env
write_file go.mod "$GO_MOD"
write_file main.go $'package main\n\nfunc main() {}\n'
commit_all
agent_edit main.go $'package main\n\nfunc main() { println("hi") }\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "clean: exit 0" 0 "$RC"
assert_eq "clean: silent" "" "$OUT$ERR"

# Slice 3: legacy violation at HEAD is not reported; only the new one is.
new_env
write_file go.mod "$GO_MOD"
write_file main.go $'package main\n\nimport "os"\n\nfunc legacy() {\n\tos.Remove("old")\n}\n\nfunc main() { legacy() }\n'
commit_all
agent_edit main.go $'package main\n\nimport "os"\n\nfunc legacy() {\n\tos.Remove("old")\n}\n\nfunc main() { legacy(); println("x") }\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "legacy: backlog not reported" 0 "$RC"
assert_eq "legacy: stderr empty" "" "$ERR"

# Slice 4: only packages the agent edited are linted (user's concurrent edit elsewhere ignored).
new_env
write_file go.mod "$GO_MOD"
write_file a/a.go $'package a\n\nfunc a() {}\n'
write_file b/b.go $'package b\n\nfunc B() {}\n'
commit_all
write_file b/b.go $'package b\n\nimport "os"\n\nfunc B() { os.Remove("x") }\n'   # user edit, not via agent hook
agent_edit a/a.go $'package a\n\nfunc a() { println("a") }\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "scope: user's package not linted" 0 "$RC"

# Slice 5: at most 3 consecutive blocks, 4th stop let through with a warning; counter resets after a clean stop.
new_env
write_file go.mod "$GO_MOD"
write_file main.go $'package main\n\nfunc main() {}\n'
commit_all
agent_edit main.go $'package main\n\nimport "os"\n\nfunc main() {\n\tos.Remove("x")\n}\n'
for i in 1 2 3; do
  run_hook lint-on-stop.sh "$(stop_json)"
  assert_eq "cap: stop $i blocked" 2 "$RC"
done
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "cap: 4th stop let through" 0 "$RC"
assert_contains "cap: 4th stop warns on stdout (exit 0 stream)" "$OUT" "still has lint issues"
assert_eq "cap: 4th stop stderr empty" "" "$ERR"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "cap: 5th stop blocks again (counter reset after cap)" 2 "$RC"
assert_contains "cap: 5th stop reports on stderr" "$ERR" "(errcheck)"
agent_edit main.go $'package main\n\nfunc main() {}\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "cap: clean stop passes" 0 "$RC"
agent_edit main.go $'package main\n\nimport "os"\n\nfunc main() {\n\tos.Remove("y")\n}\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "cap: counter reset after clean" 2 "$RC"

finish
