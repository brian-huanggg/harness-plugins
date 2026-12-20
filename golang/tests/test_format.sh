#!/usr/bin/env bash
set -u
source "$(dirname "$0")/lib.sh"
resolve_real_tools

echo "format-on-edit"

# Slice 1: unformatted .go file is formatted after edit using the bundled config.
new_env
write_file go.mod $'module example.com/m\n\ngo 1.22\n'
write_file main.go $'package main\n\nfunc main() {\nx:=1\n_ = x\n}\n'
run_hook format-on-edit.sh "$(edit_json main.go)"
assert_eq "format: exit 0" 0 "$RC"
assert_contains "format: file is gofmt-formatted" "$(cat "$WORK/main.go")" $'\tx := 1'

# Slice 1b: bundled config runs goimports, not just gofmt: unused import dropped, missing one added.
new_env
write_file go.mod $'module example.com/m\n\ngo 1.22\n'
write_file main.go $'package main\n\nimport (\n\t"os"\n\t"fmt"\n)\n\nfunc main() {\n\tfmt.Println(strings.ToUpper("x"))\n}\n'
run_hook format-on-edit.sh "$(edit_json main.go)"
assert_eq "bundled goimports: imports fixed" $'package main\n\nimport (\n\t"fmt"\n\t"strings"\n)\n\nfunc main() {\n\tfmt.Println(strings.ToUpper("x"))\n}' "$(cat "$WORK/main.go")"

# Slice 2: repo's own config wins (gofumpt formatter groups/strips per gofumpt rules).
new_env
write_file go.mod $'module example.com/m\n\ngo 1.22\n'
write_file .golangci.yml $'version: "2"\nformatters:\n  enable:\n    - gofumpt\n'
# gofumpt removes the empty line at start of a function body; plain gofmt keeps it.
write_file main.go $'package main\n\nfunc main() {\n\n\tprintln("x")\n}\n'
run_hook format-on-edit.sh "$(edit_json main.go)"
assert_eq "repo config: gofumpt applied" $'package main\n\nfunc main() {\n\tprintln("x")\n}' "$(cat "$WORK/main.go")"

# Slice 3: golangci-lint missing -> gofmt fallback, one notice per session naming tool + fix.
new_env
rm "$TOOLPATH/golangci-lint"
write_file go.mod $'module example.com/m\n\ngo 1.22\n'
write_file main.go $'package main\n\nfunc main() {\nx:=1\n_ = x\n}\n'
run_hook format-on-edit.sh "$(edit_json main.go)"
assert_eq "fallback: exit 0" 0 "$RC"
assert_contains "fallback: gofmt formatted" "$(cat "$WORK/main.go")" $'\tx := 1'
assert_contains "fallback: notice names tool" "$OUT" "golangci-lint"
assert_contains "fallback: notice gives fix" "$OUT" "mise use -g golangci-lint@"
write_file main.go $'package main\n\nfunc main() {\ny:=1\n_ = y\n}\n'
run_hook format-on-edit.sh "$(edit_json main.go)"
assert_not_contains "fallback: notice only once per session" "$OUT" "mise use -g golangci-lint@"
assert_contains "fallback: still formats second time" "$(cat "$WORK/main.go")" $'\ty := 1'

# Slice 4: first .go edit of a session adds one-line skill reminder; second does not.
new_env
write_file go.mod $'module example.com/m\n\ngo 1.22\n'
write_file a.go $'package main\n'
write_file b.go $'package main\n'
run_hook format-on-edit.sh "$(edit_json a.go)"
assert_eq "context: first edit reminds" "Go file edited: load the golang skill before further Go work." "$(jq -r '.hookSpecificOutput.additionalContext' <<<"$OUT")"
run_hook format-on-edit.sh "$(edit_json b.go)"
assert_eq "context: second edit silent" "" "$OUT"

# Slice 5: non-Go edit produces no output and no context.
new_env
write_file notes.md $'# hi\n'
run_hook format-on-edit.sh "$(edit_json notes.md)"
assert_eq "non-go: exit 0" 0 "$RC"
assert_eq "non-go: silent" "" "$OUT"

# Slice 6: broken mise shim for golangci-lint behaves like missing.
new_env
rm "$TOOLPATH/golangci-lint"
printf '#!/bin/sh\necho "mise ERROR No version is set for shim: golangci-lint" >&2\nexit 1\n' >"$TOOLPATH/golangci-lint"
chmod +x "$TOOLPATH/golangci-lint"
write_file go.mod $'module example.com/m\n\ngo 1.22\n'
write_file main.go $'package main\n\nfunc main() {\nx:=1\n_ = x\n}\n'
run_hook format-on-edit.sh "$(edit_json main.go)"
assert_eq "shim: exit 0" 0 "$RC"
assert_contains "shim: notice" "$OUT" "mise use -g golangci-lint@"
assert_contains "shim: gofmt fallback" "$(cat "$WORK/main.go")" $'\tx := 1'

# Slice 7: jq missing -> one notice naming jq, never blocks, still formats.
new_env
rm "$TOOLPATH/jq"
write_file go.mod $'module example.com/m\n\ngo 1.22\n'
write_file main.go $'package main\n\nfunc main() {\nx:=1\n_ = x\n}\n'
run_hook format-on-edit.sh "$(edit_json main.go)"
assert_eq "no jq: exit 0" 0 "$RC"
assert_contains "no jq: notice names jq" "$OUT" "mise use -g jq@"
assert_contains "no jq: still formats" "$(cat "$WORK/main.go")" $'\tx := 1'
run_hook format-on-edit.sh "$(edit_json main.go)"
assert_eq "no jq: notice once" "" "$OUT"

# Slice 8: no jq on first edit: context line still appears next to the notice, as valid JSON.
new_env
rm "$TOOLPATH/jq"
write_file go.mod $'module example.com/m\n\ngo 1.22\n'
write_file main.go $'package main\n'
run_hook format-on-edit.sh "$(edit_json main.go)"
assert_contains "no jq first edit: notice" "$OUT" "mise use -g jq@"
assert_contains "no jq first edit: context kept" "$OUT" "load the golang skill"
if "$REAL_TOOLS/jq" -e '(.systemMessage | contains("jq")) and (.hookSpecificOutput.additionalContext | contains("golang skill")) and (.hookSpecificOutput.hookEventName == "PostToolUse")' <<<"$OUT" >/dev/null 2>&1; then
  ok "no jq first edit: valid JSON with both fields"
else
  bad "no jq first edit: valid JSON with both fields" "$OUT"
fi
assert_eq "no jq first edit: single line" 1 "$(wc -l <<<"$OUT" | tr -d ' ')"

# Slice 9: go missing / broken: one notice per session across repeated edits and the stop hook.
for mode in missing broken; do
  new_env
  rm "$TOOLPATH/go"
  [ "$mode" = broken ] && { printf '#!/bin/sh\necho "mise ERROR No version is set for shim: go" >&2\nexit 1\n' >"$TOOLPATH/go"; chmod +x "$TOOLPATH/go"; }
  write_file go.mod $'module example.com/m\n\ngo 1.22\n'
  write_file a.go $'package main\n'
  commit_all
  agent_edit a.go $'package main\n\nfunc a() {}\n'
  assert_eq "go $mode: exit 0" 0 "$RC"
  assert_eq "go $mode: first edit has exactly one notice" 1 "$(grep -o 'mise use -g go@' <<<"$OUT" | wc -l | tr -d ' ')"
  assert_eq "go $mode: file still formatted" $'package main\n\nfunc a() {}' "$(cat "$WORK/a.go")"
  agent_edit a.go $'package main\n\nfunc b() {}\n'
  assert_eq "go $mode: second edit silent" "" "$OUT"
  run_hook lint-on-stop.sh "$(stop_json)"
  assert_eq "go $mode: stop exit 0" 0 "$RC"
  assert_eq "go $mode: stop repeats nothing" "" "$OUT$ERR"
done

finish
