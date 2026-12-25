#!/usr/bin/env bash
# PostToolUse hook: format the Go files an edit touched.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
. "$here/common.sh"

input="$(cat)"
have_jq=1
tool_works jq --version || have_jq=0

# Crude JSON string extraction, used only when jq is unavailable.
json_str() { sed -n 's/.*"'"$1"'" *: *"\([^"]*\)".*/\1/p' <<<"$input" | head -1; }

# Claude Code sends one absolute path in tool_input.file_path. Codex sends an
# apply_patch envelope in tool_input.command, naming any number of files
# relative to cwd.
patch=""
if [ "$have_jq" = 1 ]; then
  sid="$(jq -r '.session_id // empty' <<<"$input")"
  cwd="$(jq -r '.cwd // empty' <<<"$input")"
  files="$(jq -r '.tool_input.file_path? // empty' <<<"$input")"
  [ -n "$files" ] || patch="$(jq -r 'select(.tool_name == "apply_patch") | .tool_input.command? // empty' <<<"$input")"
else
  sid="$(json_str session_id)"
  cwd="$(json_str cwd)"
  files="$(json_str file_path)"
  if [ -z "$files" ] && [ "$(json_str tool_name)" = apply_patch ]; then
    patch="$(awk '{gsub(/\\n/, "\n"); print}' <<<"$input")"
  fi
fi
[ -z "$patch" ] || files="$(patched_files <<<"$patch")"

go_files=""
while IFS= read -r file; do
  case "$file" in *.go) ;; *) continue ;; esac
  case "$file" in /*) ;; *) file="${cwd:-$PWD}/$file" ;; esac
  [ -f "$file" ] && go_files="${go_files}${file}"$'\n'
done <<<"$files"
[ -n "$go_files" ] || exit 0

init_state "$sid"
[ "$have_jq" = 1 ] || notice_once jq "$(fix_hint jq)"
tool_works go version || notice_once go "$(fix_hint go)"
have_lint=1
tool_works golangci-lint --version || { have_lint=0; notice_once golangci-lint "$(fix_hint golangci-lint)"; }

# First edit of the session reminds about the skill.
context=""
if [ ! -e "$STATE/changed-files" ]; then
  context="Go file edited: load the golang skill before further Go work."
fi

while IFS= read -r file; do
  [ -n "$file" ] || continue
  modroot="$(module_root "$file")"
  cd "$modroot" || continue
  if [ "$have_lint" = 0 ]; then
    gofmt -w "$file" >/dev/null 2>&1
  elif find_repo_config "$modroot"; then
    golangci-lint fmt "$file" >/dev/null 2>&1
  else
    golangci-lint fmt --config "${CLAUDE_PLUGIN_ROOT}/config/golangci.yml" "$file" >/dev/null 2>&1
  fi
  # Record the file for the Stop hook.
  printf '%s\n' "$file" >>"$STATE/changed-files"
done <<<"$go_files"

if [ "$have_jq" = 0 ]; then
  parts=""
  [ -n "$NOTICES" ] && parts="\"systemMessage\":\"$(json_escape "$NOTICES")\""
  [ -n "$context" ] && parts="${parts:+$parts,}\"hookSpecificOutput\":{\"hookEventName\":\"PostToolUse\",\"additionalContext\":\"$(json_escape "$context")\"}"
  [ -n "$parts" ] && printf '{%s}\n' "$parts"
  exit 0
fi
if [ -n "$NOTICES" ] || [ -n "$context" ]; then
  jq -n --arg m "$NOTICES" --arg c "$context" '
    (if $m != "" then {systemMessage: $m} else {} end)
    + (if $c != "" then {hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $c}} else {} end)'
fi
exit 0
