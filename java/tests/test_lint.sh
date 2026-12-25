#!/usr/bin/env bash
# lint-on-stop: changed lines, configs, block limit, suppressions.
set -u
source "$(dirname "$0")/lib.sh"

GOOD=$'class A {\n  int a;\n}\n'
# used_config <tool>: the config the last run passed to a tool.
used_config() {
  case "$1" in
    checkstyle) sed -n 's/^checkstyle -c \(.*\) -p .*/\1/p' "$LOG" ;;
    pmd) sed -n 's/^pmd .* -R \(.*\) --file-list .*/\1/p' "$LOG" ;;
  esac | sort -u
}

echo "lint-on-stop: findings"

new_env
write_file A.java "$GOOD"
run_stop
assert_eq "no edits: silent" "0:" "$RC:$OUT$ERR"
commit_all
agent_edit A.java $'class A {\n  int a; // CSBAD\n  int b; // PMDBAD\n}\n'
run_stop
assert_eq "new issues: blocks" 2 "$RC"
assert_contains "new issues: checkstyle finding" "$ERR" "$WORK/A.java:2:3: Bad style. [StubRule]"
assert_contains "new issues: pmd finding" "$ERR" "$WORK/A.java:3: StubPmdRule: Bad code."
assert_eq "new issues: stdout empty" "" "$OUT"

new_env
write_file A.java $'class A {\n  int a; // CSBAD\n  int b; // PMDBAD\n}\n'
commit_all
agent_edit A.java $'class A {\n  int a; // CSBAD\n  int b; // PMDBAD\n  int c;\n}\n'
run_stop
assert_eq "old issues on unchanged lines: not reported" "0:" "$RC:$OUT$ERR"

new_env
write_file A.java $'class A {\n  int a; // CSBAD\n  int b;\n}\n'
commit_all
agent_edit A.java $'class A {\n  int a; // CSBAD\n}\n'
run_stop
assert_eq "only deletions: nothing to report" 0 "$RC"

for state in untracked staged no-commits; do
  new_env
  [ "$state" = no-commits ] || { write_file README x; commit_all; }
  agent_edit "my pkg/A.java" $'class A {\n  int a; // CSBAD\n}\n'
  [ "$state" != staged ] || git -C "$WORK" add -A
  run_stop
  assert_eq "$state file: blocks" 2 "$RC"
  assert_contains "$state file: finding (path with space)" "$ERR" "my pkg/A.java:2:3:"
done

new_env
write_file A.java "$GOOD"
write_file B.java "$GOOD"
commit_all
write_file B.java $'class B { int b; } // CSBAD\n'
agent_edit A.java $'class A {\n  int z;\n}\n'
run_stop
assert_eq "file the agent did not edit: ignored" 0 "$RC"

new_env
write_file A.java "$GOOD"
commit_all
write_file A.java $'class A {\n  int a; // CSBAD\n}\n'
run_hook format-on-edit.sh "$(patch_json $'*** Update File: A.java\n@@\n-x\n+x')"
run_stop
assert_eq "Codex patch: blocks" 2 "$RC"
assert_contains "Codex patch: finding" "$ERR" "$WORK/A.java:2:3:"

# The agent may reach the repo through a symlink; linters print either path.
new_env
ln -s "$WORK" "$SANDBOX/link"
write_file A.java $'class A { } // CSBAD\n'
run_hook format-on-edit.sh "$(edit_json A.java | "$REAL_JQ" -c --arg f "$SANDBOX/link/A.java" '.tool_input.file_path=$f')"
run_stop
assert_contains "symlinked path: finding" "$ERR" "$SANDBOX/link/A.java:1:"

echo "lint-on-stop: block limit"

new_env
write_file A.java "$GOOD"
commit_all
agent_edit A.java $'class A { } // CSBAD\n'
for i in 1 2 3; do run_stop; assert_eq "stop $i: blocked" 2 "$RC"; done
run_stop
assert_eq "stop 4: let through" 0 "$RC"
assert_contains "stop 4: warns" "$OUT" "still has lint issues"
run_stop
assert_eq "stop 5: counter restarted" 2 "$RC"
rm "$TOOLPATH/pmd"
agent_edit A.java $'class A { }\n'
run_stop
assert_eq "clean stop resets the counter, even without pmd" "0:0" "$RC:$(cat "$DATA/$SID/blocks")"

echo "lint-on-stop: configs"

new_env
agent_edit A.java "$GOOD"
run_stop
assert_eq "no repo config: bundled checkstyle" "$ROOT/scripts/../config/checkstyle.xml" "$(used_config checkstyle)"
assert_eq "no repo config: bundled pmd" "$ROOT/scripts/../config/pmd.xml" "$(used_config pmd)"
assert_eq "no repo config: nothing written to the repo" "?? A.java" "$(git -C "$WORK" status --porcelain)"

new_env
write_file config/checkstyle/checkstyle.xml x
write_file config/pmd/ruleset.xml x
agent_edit app/src/A.java "$GOOD"
run_stop
assert_eq "conventional checkstyle path wins" "$WORK/config/checkstyle/checkstyle.xml" "$(used_config checkstyle)"
assert_eq "conventional pmd path wins" "$WORK/config/pmd/ruleset.xml" "$(used_config pmd)"

new_env
write_file style/cs.xml x
write_file style/rules.xml x
write_file pom.xml $'<plugin>maven-checkstyle-plugin\n<configLocation>${project.basedir}/style/cs.xml</configLocation></plugin>\n<plugin>maven-pmd-plugin\n<ruleset>style/rules.xml</ruleset></plugin>\n'
agent_edit src/A.java "$GOOD"
run_stop
assert_eq "Maven configLocation wins" "$WORK/style/cs.xml" "$(used_config checkstyle)"
assert_eq "Maven ruleset wins" "$WORK/style/rules.xml" "$(used_config pmd)"

new_env
write_file style/cs.xml x
write_file style/rules.xml x
write_file build.gradle.kts $'checkstyle { configFile = file("$rootDir/style/cs.xml") }\npmd {\n  ruleSets = emptyList()\n  ruleSetFiles = files("style/rules.xml")\n}\n'
agent_edit src/A.java "$GOOD"
run_stop
assert_eq "Gradle configFile wins" "$WORK/style/cs.xml" "$(used_config checkstyle)"
assert_eq "Gradle ruleSetFiles wins" "$WORK/style/rules.xml" "$(used_config pmd)"

new_env
write_file pom.xml $'<plugin>maven-checkstyle-plugin\n<configLocation>google_checks.xml</configLocation></plugin>\n<plugin>maven-pmd-plugin\n<ruleset>https://example.com/rules.xml</ruleset></plugin>\n'
agent_edit A.java $'class A { } // PMDBAD\n'
run_stop
assert_eq "Maven built-in checkstyle config" "/google_checks.xml" "$(used_config checkstyle)"
assert_eq "unresolvable ruleset: pmd not run with other rules" "" "$(used_config pmd)"
assert_eq "unresolvable ruleset: never blocks" 0 "$RC"
assert_contains "unresolvable ruleset: notice" "$OUT" "pmd skipped"

new_env
write_file a/config/pmd/ruleset.xml x
write_file a/pom.xml x
agent_edit a/A.java "$GOOD"
agent_edit b/B.java "$GOOD"
run_stop
assert_eq "each module uses its own config" "$ROOT/scripts/../config/pmd.xml"$'\n'"$WORK/a/config/pmd/ruleset.xml" "$(used_config pmd | sort)"

echo "lint-on-stop: suppressions"

new_env
write_file A.java $'class A {\n  @SuppressWarnings("old") int a;\n}\n'
commit_all
agent_edit A.java $'class A {\n  @SuppressWarnings("old") int a;\n  int b; // NOPMD\n}\n'
run_stop
assert_eq "suppression alone: does not block" 0 "$RC"
assert_contains "suppression: listed" "$OUT" "A.java:3: int b; // NOPMD"
assert_not_contains "suppression: old one not listed" "$OUT" "SuppressWarnings"

finish
