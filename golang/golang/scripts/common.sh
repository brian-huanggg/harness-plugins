#!/usr/bin/env bash
# Shared helpers for the golang plugin hooks. Source, don't execute.

NOTICES=""

# init_state <session_id>: per-session state dir under CLAUDE_PLUGIN_DATA.
init_state() {
  STATE="${CLAUDE_PLUGIN_DATA:-/tmp/claude-golang}/${1:-nosession}"
  mkdir -p "$STATE"
}

# tool_works <cmd> [args...]: command exists on PATH and runs successfully.
tool_works() {
  command -v "$1" >/dev/null 2>&1 && "$@" >/dev/null 2>&1
}

# notice_once <key> <message>: queue a notice, at most once per session per key.
notice_once() {
  [ -e "$STATE/notice-$1" ] && return 0
  : >"$STATE/notice-$1"
  NOTICES="${NOTICES:+$NOTICES }$2"
}

# fix_hint <tool>: install hint for a missing or broken tool.
fix_hint() {
  case "$1" in
    golangci-lint) echo "golangci-lint is missing or broken; fix with: mise use -g golangci-lint@latest" ;;
    go) echo "go is missing or broken; fix with: mise use -g go@latest" ;;
    jq) echo "jq is missing or broken; fix with: mise use -g jq@latest" ;;
  esac
}

# patched_files: read an apply_patch envelope on stdin, print each path it writes.
patched_files() {
  sed -n -e 's/\r$//' -e 's/^\*\*\* Add File: //p' -e 's/^\*\*\* Update File: //p' -e 's/^\*\*\* Move to: //p'
}

# find_repo_config <dir>: succeed if a golangci-lint config exists at or above dir (up to the repo root).
find_repo_config() {
  local d="$1" n
  while :; do
    for n in .golangci.yml .golangci.yaml .golangci.toml .golangci.json; do
      [ -f "$d/$n" ] && return 0
    done
    { [ -e "$d/.git" ] || [ "$d" = "/" ]; } && return 1
    d="$(dirname "$d")"
  done
}

# module_root <file-or-dir>: nearest directory containing go.mod, else the start dir.
module_root() {
  local start="$1" d
  [ -d "$start" ] || start="$(dirname "$start")"
  d="$start"
  while [ "$d" != "/" ] && [ ! -f "$d/go.mod" ]; do
    d="$(dirname "$d")"
  done
  if [ -f "$d/go.mod" ]; then echo "$d"; else echo "$start"; fi
}

# json_escape <string>: escape for embedding inside a JSON string (works without jq).
json_escape() {
  printf '%s' "$1" | awk 'BEGIN{ORS=""} {gsub(/\\/,"\\\\"); gsub(/"/,"\\\""); gsub(/\t/,"\\t"); if (NR>1) print "\\n"; print}'
}

# emit_system_message <text>: print a systemMessage hook JSON object on stdout.
emit_system_message() {
  [ -n "$1" ] || return 0
  if [ "${have_jq:-0}" = 1 ]; then
    jq -n --arg m "$1" '{systemMessage: $m}'
  else
    printf '{"systemMessage":"%s"}\n' "$(json_escape "$1")"
  fi
}

# kill_tree <pid>: kill a process and all its descendants.
kill_tree() {
  local c
  for c in $(pgrep -P "$1" 2>/dev/null); do kill_tree "$c"; done
  kill "$1" 2>/dev/null
}

# run_with_timeout <seconds> <outfile> <cmd...>: run cmd with stdout+stderr to outfile.
# Returns the command's status, or 124 if it was killed for running too long.
run_with_timeout() {
  local secs="$1" out="$2" pid watcher rc flag
  shift 2
  flag="$(mktemp)"
  "$@" >"$out" 2>&1 &
  pid=$!
  (
    sleep "$secs"
    echo timeout >"$flag"
    kill_tree "$pid"
  ) >/dev/null 2>&1 &
  watcher=$!
  wait "$pid"
  rc=$?
  { kill "$watcher"; wait "$watcher"; } 2>/dev/null
  pkill -P "$watcher" 2>/dev/null
  if [ -s "$flag" ]; then rc=124; fi
  rm -f "$flag"
  return "$rc"
}
