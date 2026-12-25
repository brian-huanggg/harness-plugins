#!/usr/bin/env bash
# Tooling problems never block a stop and give one notice per session.
set -u
source "$(dirname "$0")/lib.sh"

BAD=$'class A {\n  int a; // CSBAD\n  int b; // PMDBAD\n}\n'

echo "lint-on-stop: tooling problems"

for tool in checkstyle pmd; do
  for state in missing broken; do
    new_env
    if [ "$state" = missing ]; then rm "${TOOLPATH:?}/$tool"; else replace_tool "$tool" 'echo "UnsupportedClassVersionError" >&2; exit 1'; fi
    agent_edit A.java "$BAD"
    run_stop
    assert_eq "$state $tool: the other linter still blocks" 2 "$RC"
    assert_contains "$state $tool: notice" "$ERR" "$tool is missing or broken"
    run_stop
    assert_not_contains "$state $tool: notice once" "$ERR" "missing or broken"
  done
done

new_env
rm "$TOOLPATH/checkstyle" "$TOOLPATH/pmd"
agent_edit A.java "$BAD"
run_stop
assert_eq "both missing: exit 0" 0 "$RC"
assert_contains "both missing: names checkstyle" "$OUT" "checkstyle is missing"
assert_contains "both missing: names pmd" "$OUT" "pmd is missing"
run_stop
assert_eq "both missing: second stop silent" "0:" "$RC:$OUT$ERR"

new_env
rm "$TOOLPATH/jq"
agent_edit A.java "$BAD"
run_stop
assert_eq "no jq: still blocks" 2 "$RC"

# A config the tool rejects: checkstyle exits 254, pmd exits 1.
new_env
replace_tool checkstyle '[ "$1" = --version ] && exit 0
echo "Picked up JAVA_TOOL_OPTIONS: x"; echo "CheckstyleException: cannot initialize module"; echo "	at Foo"; exit 254'
replace_tool pmd '[ "$1" = --version ] && exit 0
echo "[ERROR] Cannot load ruleset"; exit 1'
agent_edit A.java "$BAD"
run_stop
assert_eq "crash: exit 0" 0 "$RC"
assert_contains "crash: checkstyle reason" "$OUT" "checkstyle failed (exit 254), so its findings may be incomplete: CheckstyleException"
assert_contains "crash: pmd reason" "$OUT" "[ERROR] Cannot load ruleset"
run_stop
assert_eq "crash: second stop silent" "0:" "$RC:$OUT$ERR"

# PMD exits 5 when it hit a parse error but still has findings.
new_env
replace_tool pmd '[ "$1" = --version ] && exit 0
for l in "$@"; do :; done
printf "%s:2:\tR:\tm\n" "$(cat "$l")"; exit 5'
agent_edit A.java $'class A {\n  int a;\n}\n'
run_stop
assert_eq "pmd recovered error: findings still block" 2 "$RC"

echo "lint-on-stop: timeout"

new_env
replace_tool checkstyle '[ "$1" = --version ] && exit 0
sh -c "sleep 31.4141; true"'
agent_edit A.java "$BAD"
start=$SECONDS
JAVA_LINT_TIMEOUT=2 run_stop
assert_eq "timeout: exit 0" 0 "$RC"
assert_contains "timeout: notice" "$OUT" "checkstyle timed out"
if [ $((SECONDS - start)) -lt 15 ]; then ok "timeout: returns promptly"; else bad "timeout: returns promptly"; fi
JAVA_LINT_TIMEOUT=2 run_stop
assert_eq "timeout: notice once" "0:" "$RC:$OUT$ERR"
sleep 1
assert_eq "timeout: no process left behind" "" "$(pgrep -f 'sleep 31\.4141')"

new_env
agent_edit A.java $'class A {\n}\n'
JAVA_LINT_TIMEOUT=97 run_stop
assert_eq "finished run: no watchdog left behind" "" "$(pgrep -f '^sleep 9[0-9]$')"

finish
