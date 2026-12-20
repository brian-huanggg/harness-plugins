#!/usr/bin/env bash
# Failure policy for the Stop hook: tooling problems never block; one notice per session per tool.
set -u
source "$(dirname "$0")/lib.sh"
resolve_real_tools

echo "failure policy (stop hook)"

BASE=$'// Package main is a test.\npackage main\n\nfunc main() {}\n'
VIOL=$'// Package main is a test.\npackage main\n\nimport "os"\n\nfunc main() {\n\tos.Remove("x")\n}\n'

# setup_session: repo with an agent edit that would block if lint worked.
setup_session() {
  new_env
  write_file go.mod "$GO_MOD"
  write_file main.go "$BASE"
  commit_all
  agent_edit main.go "$VIOL"
}

count() { grep -o "$2" <<<"$1" | wc -l | tr -d ' '; }

# Missing golangci-lint: one notice naming tool + fix across repeated stops; never blocks.
setup_session
rm "$TOOLPATH/golangci-lint"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "missing golangci-lint: exit 0" 0 "$RC"
assert_contains "missing golangci-lint: names tool" "$OUT" "golangci-lint"
assert_contains "missing golangci-lint: gives fix" "$OUT" "mise use -g golangci-lint@"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "missing golangci-lint: second stop exit 0" 0 "$RC"
assert_eq "missing golangci-lint: second stop silent" "" "$OUT$ERR"

# Notice already shown by the format hook is not repeated by the stop hook.
new_env
write_file go.mod "$GO_MOD"
write_file main.go "$BASE"
commit_all
rm "$TOOLPATH/golangci-lint"
agent_edit main.go "$VIOL"
assert_contains "shared notice: format hook warned" "$OUT" "mise use -g golangci-lint@"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "shared notice: stop exit 0" 0 "$RC"
assert_not_contains "shared notice: stop does not repeat" "$OUT$ERR" "mise use -g golangci-lint@"

# Broken mise shim (no version set) behaves like missing.
setup_session
rm "$TOOLPATH/golangci-lint"
printf '#!/bin/sh\necho "mise ERROR No version is set for shim: golangci-lint" >&2\nexit 1\n' >"$TOOLPATH/golangci-lint"
chmod +x "$TOOLPATH/golangci-lint"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "broken shim: exit 0" 0 "$RC"
assert_contains "broken shim: notice with fix" "$OUT" "mise use -g golangci-lint@"
assert_eq "broken shim: exactly one notice" 1 "$(count "$OUT" 'mise use')"

# Missing go: notice naming go, no block.
setup_session
rm "$TOOLPATH/go"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "missing go: exit 0" 0 "$RC"
assert_contains "missing go: names tool + fix" "$OUT" "mise use -g go@"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "missing go: second stop silent" "" "$OUT$ERR"

# Broken go (shim without version).
setup_session
rm "$TOOLPATH/go"
printf '#!/bin/sh\necho "mise ERROR No version is set for shim: go" >&2\nexit 1\n' >"$TOOLPATH/go"
chmod +x "$TOOLPATH/go"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "broken go: exit 0" 0 "$RC"
assert_contains "broken go: notice with fix" "$OUT" "mise use -g go@"

# Missing jq: notice naming jq; a real violation still blocks (no tooling excuse for lint results).
setup_session
rm "$TOOLPATH/jq"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "missing jq: blocks" 2 "$RC"
assert_contains "missing jq: notice on stderr (only stream read on exit 2)" "$ERR" "mise use -g jq@"
assert_eq "missing jq: nothing on stdout when blocking" "" "$OUT"
assert_contains "missing jq: lint still ran" "$ERR" "(errcheck)"

# Missing jq and clean code: exit 0 with the notice once.
new_env
write_file go.mod "$GO_MOD"
write_file main.go "$BASE"
commit_all
rm "$TOOLPATH/jq"
agent_edit main.go $'// Package main is a test.\npackage main\n\nfunc main() { println("x") }\n'
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "missing jq, clean: exit 0" 0 "$RC"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "missing jq, clean: second stop silent" "" "$OUT$ERR"

# Timeout: a run longer than the limit gives one notice and lets the stop through,
# and leaves no orphaned child of the lint process behind.
setup_session
rm "$TOOLPATH/golangci-lint"
printf '#!/bin/sh\nif [ "$1" = run ]; then sh -c "sleep 30.4242; true"; exit 0; fi\necho "golangci-lint has version 2.15.0"\n' >"$TOOLPATH/golangci-lint"
chmod +x "$TOOLPATH/golangci-lint"
export GOLANG_LINT_TIMEOUT=1
start=$SECONDS
run_hook lint-on-stop.sh "$(stop_json)"
elapsed=$((SECONDS - start))
assert_eq "timeout: exit 0" 0 "$RC"
assert_contains "timeout: notice names tool" "$OUT" "golangci-lint"
assert_contains "timeout: notice says timeout" "$OUT" "timed out"
[ "$elapsed" -lt 15 ] && ok "timeout: returned promptly" || bad "timeout: returned promptly" "took ${elapsed}s"
sleep 1
if pgrep -f "sleep 30.4242" >/dev/null 2>&1; then
  bad "timeout: no orphan child left running" "$(pgrep -fl 'sleep 30.4242')"
  pkill -f "sleep 30.4242" 2>/dev/null
else
  ok "timeout: no orphan child left running"
fi
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "timeout: second stop exit 0" 0 "$RC"
assert_not_contains "timeout: notice once" "$OUT$ERR" "timed out"
pkill -f "sleep 30.4242" 2>/dev/null
unset GOLANG_LINT_TIMEOUT

# Default timeout is not tiny: a 3s lint finishes and its result is reported (no GOLANG_LINT_TIMEOUT).
setup_session
rm "$TOOLPATH/golangci-lint"
printf '#!/bin/sh\nif [ "$1" = run ]; then sleep 3; echo "main.go:6:11: Error return value is not checked (errcheck)"; exit 1; fi\necho "golangci-lint has version 2.15.0"\n' >"$TOOLPATH/golangci-lint"
chmod +x "$TOOLPATH/golangci-lint"
unset GOLANG_LINT_TIMEOUT
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "default timeout: slow lint still blocks" 2 "$RC"
assert_contains "default timeout: lint result reported" "$ERR" "(errcheck)"
assert_not_contains "default timeout: no timeout notice" "$OUT$ERR" "timed out"

finish
