#!/usr/bin/env bash
# PostToolUse hook: format an edited Go file.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
. "$here/common.sh"

input="$(cat)"
have_jq=1
tool_works jq --version || have_jq=0

# Crude JSON string extraction, used only when jq is unavailable.
json_str() { sed -n 's/.*"'"$1"'" *: *"\([^"]*\)".*/\1/p' <<<"$input" | head -1; }

if [ "$have_jq" = 1 ]; then
  file="$(jq -r '.tool_input.file_path // empty' <<<"$input")"
  sid="$(jq -r '.session_id // empty' <<<"$input")"
else
  file="$(json_str file_path)"
  sid="$(json_str session_id)"
fi
case "$file" in
  *.go) ;;
  *) exit 0 ;;
esac
[ -f "$file" ] || exit 0

init_state "$sid"
[ "$have_jq" = 1 ] || notice_once jq "$(fix_hint jq)"
tool_works go version || notice_once go "$(fix_hint go)"
modroot="$(module_root "$file")"
cd "$modroot" || exit 0

if tool_works golangci-lint --version; then
  if find_repo_config "$modroot"; then
    golangci-lint fmt "$file" >/dev/null 2>&1
  else
    golangci-lint fmt --config "${CLAUDE_PLUGIN_ROOT}/config/golangci.yml" "$file" >/dev/null 2>&1
  fi
else
  notice_once golangci-lint "$(fix_hint golangci-lint)"
  gofmt -w "$file" >/dev/null 2>&1
fi

# Record the file for the Stop hook; first edit of the session reminds about the skill.
context=""
if [ ! -e "$STATE/changed-files" ]; then
  context="Go file edited: load the golang skill before further Go work."
fi
printf '%s\n' "$file" >>"$STATE/changed-files"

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
