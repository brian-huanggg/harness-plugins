#!/usr/bin/env bash
set -u
source "$(dirname "$0")/lib.sh"

# run_bootstrap <dir>: run bootstrap.sh from <dir>, without CLAUDE_PLUGIN_ROOT as Codex does.
run_bootstrap() {
  (cd "$1" && env -u CLAUDE_PLUGIN_ROOT "$ROOT/scripts/bootstrap.sh" >"$SANDBOX/out" 2>"$SANDBOX/err")
  RC=$?
  OUT="$(cat "$SANDBOX/out")"
  ERR="$(cat "$SANDBOX/err")"
}
tree() { (cd "$WORK" && find . -path ./.git -prune -o ! -type d -print | sort); }

echo "bootstrap"

new_env
mkdir -p "$WORK/app/src"
write_file build.gradle.kts 'plugins { java }'
run_bootstrap "$WORK/app/src"
assert_eq "clean repo: exit 0" 0 "$RC"
assert_eq "clean repo: writes three files at the root" $'./.google-java-format\n./build.gradle.kts\n./config/checkstyle/checkstyle.xml\n./config/pmd/ruleset.xml' "$(tree)"
assert_eq "clean repo: checkstyle config is the bundled one" "" "$(diff "$ROOT/config/checkstyle.xml" "$WORK/config/checkstyle/checkstyle.xml")"
assert_eq "clean repo: pmd config is the bundled one" "" "$(diff "$ROOT/config/pmd.xml" "$WORK/config/pmd/ruleset.xml")"
assert_eq "clean repo: build file untouched" 'plugins { java }' "$(cat "$WORK/build.gradle.kts")"
for s in "Wrote $WORK/config/checkstyle/checkstyle.xml" 'errorprone("com.uber.nullaway' '<artifactId>spotbugs-maven-plugin' '.mvn/jvm.config'; do
  assert_contains "clean repo: prints $s" "$OUT" "$s"
done
run_bootstrap "$WORK"
assert_eq "second run: refused" 1 "$RC"

for f in config/checkstyle/checkstyle.xml config/pmd/ruleset.xml .google-java-format checkstyle.xml .checkstyle.xml config/pmd/pmd.xml pmd-ruleset.xml pmd.xml ruleset.xml; do
  new_env
  write_file "$f" mine
  run_bootstrap "$WORK"
  assert_eq "existing $f: refused, nothing changed" "1::./$f:mine" "$RC:$OUT:$(tree):$(cat "$WORK/$f")"
  assert_contains "existing $f: named" "$ERR" "$WORK/$f"
done

new_env
ln -s "$SANDBOX/nowhere" "$WORK/.google-java-format"
run_bootstrap "$WORK"
assert_eq "dangling symlink: refused" 1 "$RC"
assert_eq "dangling symlink: target not created" "./.google-java-format" "$(tree)"
[ ! -e "$SANDBOX/nowhere" ] && ok "dangling symlink: not followed" || bad "dangling symlink: not followed"

new_env
write_file config 'a file, not a directory'
run_bootstrap "$WORK"
assert_eq "cannot write: exit 1, nothing kept" "1:./config" "$RC:$(tree)"

finish
