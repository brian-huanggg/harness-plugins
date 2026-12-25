#!/usr/bin/env bash
# Shared helpers for the java plugin hooks. Source, don't execute.

NOTICES=""

# init_state <session_id>: per-session state dir under CLAUDE_PLUGIN_DATA.
init_state() {
  STATE="${CLAUDE_PLUGIN_DATA:-/tmp/claude-java}/${1:-nosession}"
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
    google-java-format) echo "google-java-format is missing or broken; fix with: mise use -g google-java-format@latest" ;;
    checkstyle) echo "checkstyle is missing or broken; it needs JDK 21 or newer. Fix with: mise use -g checkstyle@latest" ;;
    pmd) echo "pmd is missing or broken; it needs PMD 7 and a JDK. Fix with: brew install pmd, or see https://docs.pmd-code.org/latest/" ;;
    jq) echo "jq is missing or broken; fix with: mise use -g jq@latest" ;;
  esac
}

# patched_files: read an apply_patch envelope on stdin, print each path it writes.
patched_files() {
  sed -n -e 's/\r$//' -e 's/^\*\*\* Add File: //p' -e 's/^\*\*\* Update File: //p' -e 's/^\*\*\* Move to: //p'
}

# dirs_to_root <file>: print the file's directory and each parent, up to the repo
# root. Outside a git repo, print only the file's directory.
dirs_to_root() {
  local d top
  d="$(cd "$(dirname "$1")" 2>/dev/null && pwd -P)" || return 0
  top="$(git -C "$d" rev-parse --show-toplevel 2>/dev/null)" || top="$d"
  while :; do
    printf '%s\n' "$d"
    { [ "$d" = "$top" ] || [ "$d" = / ]; } && return 0
    d="$(dirname "$d")"
  done
}

# build_text <build-file>: its content without whole-line // comments.
build_text() { grep -vE '^[[:space:]]*//' "$1" 2>/dev/null; }

# format_style <file>: print "google" or "aosp" if the repo opted in to
# google-java-format for this file; fail otherwise.
format_style() {
  local d f text last=""
  while IFS= read -r d; do
    last="$d"
    for f in "$d/build.gradle.kts" "$d/build.gradle" "$d/pom.xml"; do
      [ -f "$f" ] || continue
      text="$(build_text "$f")"
      grep -q spotless <<<"$text" || continue
      case "$f" in
        */pom.xml) grep -q '<googleJavaFormat' <<<"$text" || continue ;;
        *) grep -q 'googleJavaFormat *(' <<<"$text" || continue ;;
      esac
      if grep -qE '\.aosp\(|<style>AOSP</style>' <<<"$text"; then echo aosp; else echo google; fi
      return 0
    done
  done < <(dirs_to_root "$1")
  [ -n "$last" ] && [ -f "$last/.google-java-format" ] && echo google
}

# uses_spring_boot <file>: a build file at or above the file mentions Spring Boot.
uses_spring_boot() {
  local d f
  while IFS= read -r d; do
    for f in "$d/build.gradle.kts" "$d/build.gradle" "$d/pom.xml"; do
      [ -f "$f" ] && build_text "$f" | grep -qiE 'spring[-.]?boot' && return 0
    done
  done < <(dirs_to_root "$1")
  return 1
}

# find_config <checkstyle|pmd> <file>: print the repo's own config for the file.
# Prints nothing if the repo has none, or "?" if a build file names one that
# cannot be resolved here (a property, a URL, a built-in ruleset).
find_config() {
  local tool="$1" dirs d f n names pom_key gradle_key lines token root
  case "$tool" in
    checkstyle)
      names="config/checkstyle/checkstyle.xml checkstyle.xml .checkstyle.xml"
      pom_key='<configLocation>'
      gradle_key='(configFile|config)( *=|\.set\().*' ;;
    pmd)
      names="config/pmd/ruleset.xml config/pmd/pmd.xml pmd-ruleset.xml pmd.xml ruleset.xml"
      pom_key='<ruleset>'
      gradle_key='(ruleSetFiles|ruleSetConfig|ruleSets)( *=|\.(set|from|setFrom)\().*' ;;
  esac
  dirs="$(dirs_to_root "$2")"
  root="$(tail -1 <<<"$dirs")"
  while IFS= read -r d; do
    # A location named in the build is explicit, so it beats a conventional name.
    for f in "$d/pom.xml" "$d/build.gradle.kts" "$d/build.gradle"; do
      [ -f "$f" ] || continue
      build_text "$f" | grep -qi "$tool" || continue
      case "$f" in
        */pom.xml) lines="$(build_text "$f" | grep "$pom_key")" ;;
        *) lines="$(build_text "$f" | grep -E "$gradle_key" | grep '\.xml')" ;;
      esac
      [ -n "$lines" ] || continue
      token="$(grep -oE "[^\"'<>(), ]+\.xml" <<<"$lines" | head -1 | sed -E 's/^(\$\{[^}]*\}|\$[A-Za-z]+)\///')"
      for n in "$d/$token" "$root/$token" "$token"; do
        [ -n "$token" ] && [ -f "$n" ] && { printf '%s\n' "$n"; return 0; }
      done
      case "$tool:$token" in
        checkstyle:google_checks.xml | checkstyle:sun_checks.xml) echo "/$token" ;;
        *) echo "?" ;;
      esac
      return 0
    done
    for n in $names; do
      [ -f "$d/$n" ] && { printf '%s\n' "$d/$n"; return 0; }
    done
  done <<<"$dirs"
}

# changed_ranges <file>: print "start end" for each run of lines that differs
# from HEAD. An untracked file, or a repo without commits, counts as all changed.
changed_ranges() {
  local d
  d="$(dirname "$1")"
  if git -C "$d" rev-parse -q --verify HEAD >/dev/null 2>&1 &&
    git -C "$d" ls-files --error-unmatch -- "$1" >/dev/null 2>&1; then
    git -C "$d" diff HEAD -U0 --no-color --no-ext-diff --no-textconv -- "$1" 2>/dev/null |
      sed -nE 's/^@@ -[0-9,]+ \+([0-9]+)(,([0-9]+))? @@.*/\1 \3/p' |
      awk '{n = (NF > 1) ? $2 : 1; if (n > 0) print $1, $1 + n - 1}'
  else
    echo "1 999999999"
  fi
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
  "$@" >"$out" 2>&1 </dev/null &
  pid=$!
  (
    # The trap comes first, so a kill at any point takes the sleep down too.
    trap 'kill $!; exit' TERM
    sleep "$secs" &
    wait $!
    echo timeout >"$flag"
    kill_tree "$pid"
  ) >/dev/null 2>&1 &
  watcher=$!
  wait "$pid" 2>/dev/null
  rc=$?
  { kill "$watcher"; wait "$watcher"; } 2>/dev/null
  if [ -s "$flag" ]; then rc=124; fi
  rm -f "$flag"
  return "$rc"
}
