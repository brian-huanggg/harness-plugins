#!/usr/bin/env bash
# Codex sends file edits as an apply_patch envelope instead of a file_path.
set -u
source "$(dirname "$0")/lib.sh"
resolve_real_tools

UGLY=$'package main\n\nfunc f() {\nx:=1\n_ = x\n}\n'

# patch_json <patch body>: PostToolUse input as Codex sends it.
patch_json() {
  "$REAL_TOOLS/jq" -nc --arg sid "$SID" --arg cwd "$WORK" --arg patch $'*** Begin Patch\n'"$1"$'\n*** End Patch' \
    '{session_id:$sid,cwd:$cwd,hook_event_name:"PostToolUse",tool_name:"apply_patch",tool_input:{command:$patch}}'
}
formatted() { assert_contains "$1" "$(cat "$WORK/$2")" $'\tx := 1'; }

echo "codex apply_patch"

new_env
write_file go.mod "$GO_MOD"
write_file "my pkg/a.go" "$UGLY"
write_file b.go "$UGLY"
write_file new.go "$UGLY"
write_file untouched.go "$UGLY"
write_file notes.md $'x:=1\n'
run_hook format-on-edit.sh "$(patch_json $'*** Update File: my pkg/a.go\n@@\n-x\n+x:=1\n*** Add File: b.go\n+package main\n*** Update File: old.go\n*** Move to: new.go\n@@\n-x\n+x\n*** Delete File: gone.go\n*** Update File: notes.md\n@@\n-x\n+x')"
assert_eq "patch: exit 0" 0 "$RC"
formatted "patch: updated file (path with space)" "my pkg/a.go"
formatted "patch: added file" b.go
formatted "patch: moved file" new.go
assert_eq "patch: file outside the patch untouched" "${UGLY%$'\n'}" "$(cat "$WORK/untouched.go")"
assert_eq "patch: non-Go file untouched" "x:=1" "$(cat "$WORK/notes.md")"
assert_eq "patch: records exactly the Go files written" "$WORK/my pkg/a.go"$'\n'"$WORK/b.go"$'\n'"$WORK/new.go" "$(cat "$DATA/$SID/changed-files")"
assert_eq "patch: one skill reminder" 1 "$(grep -o 'load the golang skill' <<<"$OUT" | wc -l | tr -d ' ')"

new_env
write_file notes.md $'# hi\n'
run_hook format-on-edit.sh "$(patch_json $'*** Update File: notes.md\n@@\n-x\n+x')"
assert_eq "patch without Go files: silent" "0:" "$RC:$OUT$ERR"

# A patch header inside a shell command is not an edit.
new_env
write_file main.go "$UGLY"
run_hook format-on-edit.sh "$(patch_json '*** Update File: main.go' | "$REAL_TOOLS/jq" -c '.tool_name="Bash"')"
assert_eq "other tools: ignored" "${UGLY%$'\n'}" "$(cat "$WORK/main.go")"

new_env
rm "$TOOLPATH/jq"
write_file go.mod "$GO_MOD"
write_file a.go "$UGLY"
write_file b.go "$UGLY"
run_hook format-on-edit.sh "$(patch_json $'*** Update File: a.go\n@@\n-x\n+x\n*** Add File: b.go\n+package main')"
formatted "no jq: first file" a.go
formatted "no jq: second file" b.go
assert_contains "no jq: notice" "$OUT" "mise use -g jq@"

# The Stop hook lints what the patch touched.
new_env
write_file go.mod "$GO_MOD"
write_file main.go $'package main\n\nfunc main() {}\n'
commit_all
write_file main.go $'package main\n\nimport "os"\n\nfunc main() {\n\tos.Remove("x")\n}\n'
run_hook format-on-edit.sh "$(patch_json $'*** Update File: main.go\n@@\n-x\n+x')"
run_hook lint-on-stop.sh "$(stop_json)"
assert_eq "stop: blocks" 2 "$RC"
assert_contains "stop: reports the issue" "$ERR" "errcheck"

finish
