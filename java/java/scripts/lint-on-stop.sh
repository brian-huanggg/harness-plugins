#!/usr/bin/env bash
# Stop hook: run Checkstyle and PMD on Java files the agent edited; block the
# stop on findings in lines changed since HEAD.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
. "$here/common.sh"

input="$(cat)"
have_jq=1
tool_works jq --version || have_jq=0
if [ "$have_jq" = 1 ]; then
  sid="$(jq -r '.session_id // empty' <<<"$input")"
else
  sid="$(sed -n 's/.*"session_id" *: *"\([^"]*\)".*/\1/p' <<<"$input" | head -1)"
fi
init_state "$sid"

[ -s "$STATE/changed-files" ] || exit 0

tmp="$(mktemp -d)" || exit 0
trap 'rm -rf "$tmp"' EXIT

# ranges: "<path as linters print it>\t<path to show>\t<start>\t<end>".
: >"$tmp/ranges"
while IFS= read -r f; do
  [ -f "$f" ] || continue
  ranges="$(changed_ranges "$f")"
  [ -n "$ranges" ] || continue
  real="$(cd "$(dirname "$f")" && pwd -P)/$(basename "$f")"
  printf '%s\n' "$real" >>"$tmp/files"
  while read -r start end; do
    printf '%s\t%s\t%s\t%s\n' "$real" "$f" "$start" "$end" >>"$tmp/ranges"
  done <<<"$ranges"
done < <(sort -u "$STATE/changed-files")
[ -s "$tmp/files" ] || { echo 0 >"$STATE/blocks"; exit 0; }
sort -u -o "$tmp/files" "$tmp/files"

[ "$have_jq" = 1 ] || notice_once jq "$(fix_hint jq)"

# on_changed_lines: keep findings that start with "<path>:<line>:" on a changed line.
on_changed_lines() {
  awk -F'\t' '
    NR == FNR { n++; path[n] = $1; show[n] = $2; from[n] = $3; to[n] = $4; next }
    {
      line = $0
      sub(/^\[[A-Z]+\] /, "", line)
      for (i = 1; i <= n; i++) {
        if (index(line, path[i] ":") != 1) continue
        rest = substr(line, length(path[i]) + 2)
        if (!match(rest, /^[0-9]+:/)) continue
        num = substr(rest, 1, RLENGTH - 1) + 0
        if (num < from[i] || num > to[i]) continue
        gsub(/\t/, " ", rest)
        print show[i] ":" rest
        next
      }
    }' "$tmp/ranges" -
}

LIMIT="${JAVA_LINT_TIMEOUT:-120}"
report=""
timed_out=0
# Checkstyle translates its messages; linter_failed matches the English ones.
export JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:+$JAVA_TOOL_OPTIONS }-Duser.language=en -Duser.country=US"

# run_linter <checkstyle|pmd>: lint each group of files sharing a config.
# Tooling problems never block; they give one notice per session per tool.
run_linter() {
  local tool="$1" config f rc left out
  if ! tool_works "$tool" --version; then
    notice_once "$tool" "$(fix_hint "$tool")"
    return
  fi
  while IFS= read -r f; do
    printf '%s\t%s\n' "$(find_config "$tool" "$f")" "$f"
  done <"$tmp/files" >"$tmp/$tool.groups"

  while IFS= read -r config; do
    awk -F'\t' -v c="$config" '$1 == c {print $2}' "$tmp/$tool.groups" >"$tmp/list"
    if [ "$config" = "?" ]; then
      notice_once "$tool-config" "$tool skipped: the build names a $tool config this hook cannot resolve. Put it at $(config_path "$tool") to lint on stop."
      continue
    fi
    left=$((LIMIT - SECONDS))
    [ "$left" -gt 0 ] || { on_timeout "$tool"; return; }
    "run_$tool" "$left" "${config:-$here/../config/$tool.xml}"
    rc=$?
    [ "$rc" -ne 124 ] || { on_timeout "$tool"; return; }
    out="$(on_changed_lines <"$tmp/out")"
    [ -z "$out" ] || report="${report}${out}"$'\n'
    if linter_failed "$tool" "$rc"; then
      notice_once "$tool-failed" "$tool failed (exit $rc), so its findings may be incomplete: $(grep -v '^[[:space:]]*$' "$tmp/out" | grep -vE '^(Starting audit|Audit done|Picked up )|^[[:space:]]+at ' | head -1 | cut -c1-300)"
    fi
  done < <(cut -f1 "$tmp/$tool.groups" | sort -u)
}

config_path() { case "$1" in checkstyle) echo config/checkstyle/checkstyle.xml ;; pmd) echo config/pmd/ruleset.xml ;; esac; }

on_timeout() {
  timed_out=1
  notice_once timeout "$1 timed out: Java lint has ${LIMIT}s in total. Lint is incomplete. Raise the limit with JAVA_LINT_TIMEOUT."
}

run_checkstyle() {
  local files=() f
  while IFS= read -r f; do files+=("$f"); done <"$tmp/list"
  # Gradle defines config_loc for configs that load files next to themselves.
  printf 'config_loc=%s\nbasedir=%s\n' "$(dirname "$2")" "$(dirs_to_root "${files[0]}" | tail -1)" >"$tmp/properties"
  run_with_timeout "$1" "$tmp/out" checkstyle -c "$2" -p "$tmp/properties" "${files[@]}"
}

run_pmd() {
  run_with_timeout "$1" "$tmp/out" pmd check --no-cache --no-progress -f text -R "$2" --file-list "$tmp/list"
}

# linter_failed <tool> <rc>: the exit status means the tool broke, not that it found issues.
linter_failed() {
  case "$1" in
    # Checkstyle exits with its error count, so a completed audit is the only sign of success.
    checkstyle) ! grep -q '^Audit done' "$tmp/out" ;;
    pmd) [ "$2" -ne 0 ] && [ "$2" -ne 4 ] ;;
  esac
}

run_linter checkstyle
run_linter pmd

# List every suppression on a changed line.
suppressions="$(
  while IFS=$'\t' read -r real show start end; do
    awk -v s="$start" -v e="$end" -v p="$show" '
      NR > e { exit }
      NR >= s && /@SuppressWarnings|@SuppressFBWarnings|CHECKSTYLE[:.](OFF|SUPPRESS)|NOPMD/ {
        sub(/^[ \t]+/, ""); print p ":" NR ": " $0
      }' "$real"
  done <"$tmp/ranges"
)"
suppression_report=""
[ -n "$suppressions" ] && suppression_report=$'Lint suppressions added since HEAD:\n'"$suppressions"$'\n'

MAX_BLOCKS=3
if [ -n "$report" ]; then
  blocks="$(cat "$STATE/blocks" 2>/dev/null || echo 0)"
  if [ "$blocks" -ge "$MAX_BLOCKS" ]; then
    echo 0 >"$STATE/blocks"
    emit_system_message "java: stopping with lint issues unresolved after 3 blocked stops. The code still has lint issues.${NOTICES:+ $NOTICES}"
    exit 0
  fi
  echo $((blocks + 1)) >"$STATE/blocks"
  # Exit 2: only stderr is read, so tooling notices ride along there.
  printf 'New lint issues on lines you changed. Fix them before finishing:\n%s%s' "$report" "${suppression_report:+$'\n'$suppression_report}" >&2
  [ -n "$NOTICES" ] && printf '\njava: %s\n' "$NOTICES" >&2
  exit 2
fi
[ "$timed_out" = 1 ] || echo 0 >"$STATE/blocks"
msg="$NOTICES"
[ -n "$suppression_report" ] && msg="${msg:+$msg
}java: $suppression_report"
emit_system_message "$msg"
exit 0
