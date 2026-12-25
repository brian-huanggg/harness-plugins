#!/usr/bin/env bash
# format-on-edit with Claude Code and Codex payloads.
set -u
source "$(dirname "$0")/lib.sh"

UGLY='class A { /* UGLY */ }'
PRETTY='class A { /* PRETTY */ }'
content() { cat "$WORK/$1"; }

echo "format-on-edit: opt-in"

new_env
agent_edit A.java "$UGLY"
assert_eq "not opted in: exit 0" 0 "$RC"
assert_eq "not opted in: file untouched" "$UGLY" "$(content A.java)"
rm "$TOOLPATH/google-java-format"
agent_edit A.java "$UGLY"
assert_eq "not opted in, no formatter: silent" "" "$OUT$ERR"

new_env
write_file .google-java-format ''
agent_edit src/A.java "$UGLY"
assert_eq "marker: formatted" "$PRETTY" "$(content src/A.java)"
assert_contains "marker: keeps unused imports" "$(cat "$LOG")" "--skip-removing-unused-imports"

new_env
write_file sub/.google-java-format ''
agent_edit sub/A.java "$UGLY"
assert_eq "marker below the repo root: ignored" "$UGLY" "$(content sub/A.java)"

new_env
write_file build.gradle.kts $'plugins { id("com.diffplug.spotless") }\nspotless { java { googleJavaFormat() } }\n'
agent_edit app/src/A.java "$UGLY"
assert_eq "Gradle Spotless in a parent: formatted" "$PRETTY" "$(content app/src/A.java)"
assert_not_contains "Gradle Spotless: Google style" "$(cat "$LOG")" "--aosp"

new_env
write_file build.gradle $'spotless { java { googleJavaFormat("1.28.0").aosp() } }\n'
agent_edit A.java "$UGLY"
assert_contains "Spotless AOSP: AOSP style" "$(cat "$LOG")" "--aosp"

new_env
write_file pom.xml '<plugin><artifactId>spotless-maven-plugin</artifactId><java><googleJavaFormat/></java></plugin>'
agent_edit A.java "$UGLY"
assert_eq "Maven Spotless: formatted" "$PRETTY" "$(content A.java)"

new_env
write_file build.gradle $'spotless { java {\n  // googleJavaFormat()\n  palantirJavaFormat()\n} }\n'
agent_edit A.java "$UGLY"
assert_eq "Spotless with another formatter: untouched" "$UGLY" "$(content A.java)"

echo "format-on-edit: Codex apply_patch"

new_env
write_file .google-java-format ''
for f in "my pkg/A.java" B.java New.java Untouched.java; do write_file "$f" "$UGLY"; done
write_file notes.md 'UGLY'
run_hook format-on-edit.sh "$(patch_json $'*** Update File: my pkg/A.java\n@@\n-x\n+x\n*** Add File: B.java\n+x\n*** Update File: Old.java\n*** Move to: New.java\n@@\n-x\n+x\n*** Delete File: Gone.java\n*** Update File: notes.md\n@@\n-x\n+x')"
assert_eq "patch: exit 0" 0 "$RC"
assert_eq "patch: updated file (path with space)" "$PRETTY" "$(content "my pkg/A.java")"
assert_eq "patch: added file" "$PRETTY" "$(content B.java)"
assert_eq "patch: moved file" "$PRETTY" "$(content New.java)"
assert_eq "patch: file outside the patch untouched" "$UGLY" "$(content Untouched.java)"
assert_eq "patch: non-Java file untouched" UGLY "$(content notes.md)"
assert_eq "patch: records exactly the Java files written" "$WORK/my pkg/A.java"$'\n'"$WORK/B.java"$'\n'"$WORK/New.java" "$(cat "$DATA/$SID/changed-files")"
assert_eq "patch: formatter runs once" 1 "$(grep -c '^google-java-format' "$LOG")"

new_env
write_file .google-java-format ''
write_file A.java "$UGLY"
run_hook format-on-edit.sh "$(patch_json '*** Update File: A.java' | "$REAL_JQ" -c '.tool_name="Bash"')"
assert_eq "patch text in another tool: ignored" "$UGLY" "$(content A.java)"

echo "format-on-edit: reminders and notices"

new_env
agent_edit A.java "$UGLY"
assert_eq "first edit: java reminder only" "Java file edited: load the java skill before further Java work." "$("$REAL_JQ" -r .hookSpecificOutput.additionalContext <<<"$OUT")"
agent_edit A.java "$UGLY"
assert_eq "second edit: silent" "" "$OUT"
write_file svc/pom.xml '<artifactId>spring-boot-starter-web</artifactId>'
agent_edit svc/src/B.java "$UGLY"
assert_contains "first Spring Boot edit: spring reminder" "$OUT" "load the spring skill"
assert_not_contains "first Spring Boot edit: no second java reminder" "$OUT" "load the java skill"

new_env
write_file build.gradle.kts 'plugins { alias(libs.plugins.spring.boot) }'
agent_edit A.java "$UGLY"
assert_contains "version catalog: java reminder" "$OUT" "load the java skill"
assert_contains "version catalog: spring reminder" "$OUT" "load the spring skill"

new_env
agent_edit notes.md 'UGLY'
assert_eq "non-Java edit: silent" "0:" "$RC:$OUT$ERR"

for state in missing broken; do
  new_env
  write_file .google-java-format ''
  if [ "$state" = missing ]; then rm "$TOOLPATH/google-java-format"; else replace_tool google-java-format 'exit 1'; fi
  agent_edit A.java "$UGLY"
  assert_eq "$state formatter: exit 0" 0 "$RC"
  assert_contains "$state formatter: notice with fix" "$OUT" "mise use -g google-java-format@"
  agent_edit A.java "$UGLY"
  assert_eq "$state formatter: notice once" "" "$OUT"
done

for payload in claude codex; do
  new_env
  rm "$TOOLPATH/jq"
  write_file .google-java-format ''
  write_file A.java "$UGLY"
  write_file B.java "$UGLY"
  if [ "$payload" = claude ]; then
    run_hook format-on-edit.sh "$(edit_json A.java)"
  else
    run_hook format-on-edit.sh "$(patch_json $'*** Update File: A.java\n@@\n-x\n+x\n*** Add File: B.java\n+x')"
    assert_eq "no jq, codex: second file formatted" "$PRETTY" "$(content B.java)"
  fi
  assert_eq "no jq, $payload: formatted" "$PRETTY" "$(content A.java)"
  assert_eq "no jq, $payload: valid JSON with notice and reminder" true \
    "$("$REAL_JQ" '(.systemMessage | contains("jq@")) and (.hookSpecificOutput.additionalContext | contains("java skill"))' <<<"$OUT")"
done

finish
