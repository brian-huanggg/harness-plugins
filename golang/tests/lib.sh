#!/usr/bin/env bash
# Test helpers. Tests call the plugin executables exactly as Claude Code does:
# hook JSON on stdin, CLAUDE_PLUGIN_ROOT/CLAUDE_PLUGIN_DATA in temp dirs.

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_SRC="$(cd "$TESTS_DIR/../golang" && pwd)"

# Isolate git from the developer's global/system config and hooks.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

PASS=0
FAIL=0
CLEANUP_DIRS=()
cleanup_dirs() { [ "${#CLEANUP_DIRS[@]}" -gt 0 ] && rm -rf "${CLEANUP_DIRS[@]}"; return 0; }
trap cleanup_dirs EXIT
FAILED_NAMES=()

# Resolve a real golangci-lint binary, bypassing broken mise shims.
resolve_real_tools() {
  local bin
  if bin="$(mise x golangci-lint@2.15.0 -- which golangci-lint 2>/dev/null)" && [ -x "$bin" ]; then
    :
  else
    bin="$(command -v golangci-lint || true)"
  fi
  [ -n "$bin" ] || { echo "no real golangci-lint found" >&2; exit 2; }
  REAL_TOOLS="$(mktemp -d)"
  CLEANUP_DIRS+=("$REAL_TOOLS")
  # One lint cache per test file: no cross-run sharing under concurrent suites.
  GOLANGCI_LINT_CACHE="$(mktemp -d)"
  export GOLANGCI_LINT_CACHE
  CLEANUP_DIRS+=("$GOLANGCI_LINT_CACHE")
  echo "golangci-lint: $("$bin" --version 2>&1 | head -1)"
  ln -s "$bin" "$REAL_TOOLS/golangci-lint"
  local t p
  for t in go gofmt jq git bash sh env cat grep sed awk sort uniq dirname basename mkdir rm cp mv ls tr head tail wc date sleep mktemp readlink pwd tee cut xargs find pkill pgrep kill touch rev; do
    p="$(command -v "$t" || true)"
    [ -n "$p" ] && [ ! -e "$REAL_TOOLS/$t" ] && ln -s "$p" "$REAL_TOOLS/$t"
  done
  # Never link mise shims: resolve real binaries and prove each one runs.
  local real_go goroot
  real_go="$(real_tool go)" || { echo "no working go found" >&2; exit 2; }
  goroot="$("$real_go" env GOROOT 2>/dev/null)"
  for t in go gofmt jq; do
    case "$t" in
      go) p="$real_go" ;;
      # gofmt ships in GOROOT/bin; mise has no gofmt tool, so its shim cannot resolve.
      gofmt) p="$goroot/bin/gofmt"; probe_tool gofmt "$p" || p="$(real_tool gofmt || true)" ;;
      *) p="$(real_tool "$t" || true)" ;;
    esac
    probe_tool "$t" "$p" || { echo "no working $t found (got: ${p:-none})" >&2; exit 2; }
    rm -f "$REAL_TOOLS/$t"
    ln -s "$p" "$REAL_TOOLS/$t"
  done
}

# is_shim PATH: true for mise shims, which fail without a configured version.
is_shim() { case "$1" in */mise/shims/*) return 0 ;; esac; return 1; }

# probe_tool NAME PATH: PATH is a non-shim executable that really runs.
probe_tool() {
  local name="$1" p="$2"
  [ -n "$p" ] && [ -x "$p" ] && ! is_shim "$p" || return 1
  case "$name" in
    go) "$p" version >/dev/null 2>&1 ;;
    gofmt) [ "$(printf 'package main\nfunc main(){}\n' | "$p" 2>/dev/null)" = "$(printf 'package main\n\nfunc main() {}')" ] ;;
    jq) [ "$(printf '{"a":1}' | "$p" -c .a 2>/dev/null)" = 1 ] ;;
    *) return 0 ;;
  esac
}

# real_tool NAME: print a working non-shim path for NAME, or fail.
# Tries PATH entries (skipping shims), then mise installs.
real_tool() {
  local name="$1" p dir
  local IFS=:
  for dir in $PATH; do
    p="$dir/$name"
    probe_tool "$name" "$p" && { echo "$p"; return 0; }
  done
  unset IFS
  p="$(mise which "$name" 2>/dev/null || true)"
  probe_tool "$name" "$p" && { echo "$p"; return 0; }
  return 1
}

# new_env: fresh sandbox. Sets WORK (git repo), ROOT (plugin root copy), DATA, SID.
new_env() {
  SANDBOX="$(mktemp -d)"
  CLEANUP_DIRS+=("$SANDBOX")
  WORK="$SANDBOX/repo"
  ROOT="$SANDBOX/plugin"
  DATA="$SANDBOX/data"
  mkdir -p "$WORK" "$DATA"
  cp -R "$PLUGIN_SRC" "$ROOT"
  SID="sess-$RANDOM"
  git -C "$WORK" init -q
  git -C "$WORK" config user.email t@example.com
  git -C "$WORK" config user.name t
  # Per-env copy of the tool symlinks, so tests may delete or replace tools freely.
  TOOLPATH="$SANDBOX/bin"
  mkdir -p "$TOOLPATH"
  cp -P "$REAL_TOOLS"/* "$TOOLPATH"/
}

# install_lint_logger: shadow golangci-lint with a stub that logs the real cwd of each
# `run` to $LINT_LOG, then execs the real binary. Call after new_env.
install_lint_logger() {
  LINT_LOG="$SANDBOX/calls.log"
  local stubs="$SANDBOX/stubs"
  mkdir -p "$stubs"
  cat >"$stubs/golangci-lint" <<STUB
#!/bin/sh
[ "\$1" = run ] && echo "\$(pwd -P)" >>"$LINT_LOG"
exec "$REAL_TOOLS/golangci-lint" "\$@"
STUB
  chmod +x "$stubs/golangci-lint"
  TOOLPATH="$stubs:$TOOLPATH"
  : >"$LINT_LOG"
}

# write_file <relpath> <content>
write_file() {
  mkdir -p "$(dirname "$WORK/$1")"
  printf '%s' "$2" >"$WORK/$1"
}

commit_all() {
  git -C "$WORK" add -A && git -C "$WORK" -c core.hooksPath=/dev/null -c commit.gpgsign=false commit -q -m "${1:-fixture}"
}

# run_hook <script> <json>; sets RC, OUT, ERR. PATH is controlled via TOOLPATH.
run_hook() {
  local script="$1" json="$2" o e
  o="$(mktemp)"; e="$(mktemp)"
  (
    cd "$WORK" || exit 99
    PATH="$TOOLPATH" CLAUDE_PLUGIN_ROOT="$ROOT" CLAUDE_PLUGIN_DATA="$DATA" \
      "$ROOT/scripts/$script" <<<"$json" >"$o" 2>"$e"
  )
  RC=$?
  OUT="$(cat "$o")"; ERR="$(cat "$e")"
  rm -f "$o" "$e"
}

edit_json() {
  printf '{"session_id":"%s","cwd":"%s","hook_event_name":"PostToolUse","tool_name":"Write","tool_input":{"file_path":"%s"}}' "$SID" "$WORK" "$WORK/$1"
}

stop_json() {
  printf '{"session_id":"%s","cwd":"%s","hook_event_name":"Stop","stop_hook_active":false}' "$SID" "$WORK"
}

assert_eq() { # name expected actual
  if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "expected: $2"$'\n'"actual:   $3"; fi
}
assert_contains() { # name haystack needle
  case "$2" in *"$3"*) ok "$1";; *) bad "$1" "missing: $3"$'\n'"in: $2";; esac
}
assert_not_contains() {
  case "$2" in *"$3"*) bad "$1" "unexpected: $3"$'\n'"in: $2";; *) ok "$1";; esac
}
ok() { PASS=$((PASS+1)); echo "  ok   $1"; }
bad() { FAIL=$((FAIL+1)); FAILED_NAMES+=("$1"); echo "  FAIL $1"; [ -n "${2:-}" ] && echo "$2" | sed 's/^/       /'; }

finish() {
  echo "passed=$PASS failed=$FAIL"
  [ "$FAIL" -eq 0 ]
}

# agent_edit <relpath> <content>: write the file then fire the format hook, like the agent editing it.
agent_edit() {
  write_file "$1" "$2"
  run_hook format-on-edit.sh "$(edit_json "$1")"
}
GO_MOD=$'module example.com/m\n\ngo 1.22\n'
