#!/usr/bin/env bash
# PostToolUse hook: format the Java files an edit touched, if the repo opted in.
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

java_files=()
while IFS= read -r file; do
  case "$file" in *.java) ;; *) continue ;; esac
  case "$file" in /*) ;; *) file="${cwd:-$PWD}/$file" ;; esac
  [ -f "$file" ] && java_files+=("$file")
done <<<"$files"
[ "${#java_files[@]}" -gt 0 ] || exit 0

init_state "$sid"
[ "$have_jq" = 1 ] || notice_once jq "$(fix_hint jq)"

# The first Java edit, and the first in a Spring Boot module, remind about the skill.
context=""
google=()
aosp=()
for file in "${java_files[@]}"; do
  if [ ! -e "$STATE/reminded-java" ]; then
    : >"$STATE/reminded-java"
    context="Java file edited: load the java skill before further Java work."
  fi
  if [ ! -e "$STATE/reminded-spring" ] && uses_spring_boot "$file"; then
    : >"$STATE/reminded-spring"
    context="${context:+$context }This module builds with Spring Boot: load the spring skill too."
  fi
  case "$(format_style "$file")" in
    google) google+=("$file") ;;
    aosp) aosp+=("$file") ;;
  esac
  # Record the file for the Stop hook.
  printf '%s\n' "$file" >>"$STATE/changed-files"
done

# Imports are often added one edit before the code that uses them, so keep unused ones.
if [ $((${#google[@]} + ${#aosp[@]})) -gt 0 ]; then
  if tool_works google-java-format --version; then
    [ "${#google[@]}" -eq 0 ] || google-java-format --replace --skip-removing-unused-imports "${google[@]}" >/dev/null 2>&1
    [ "${#aosp[@]}" -eq 0 ] || google-java-format --aosp --replace --skip-removing-unused-imports "${aosp[@]}" >/dev/null 2>&1
  else
    notice_once google-java-format "$(fix_hint google-java-format)"
  fi
fi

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
