#!/usr/bin/env bash
# Test helpers. Tests call the plugin scripts as Claude Code and Codex do: hook
# JSON on stdin, CLAUDE_PLUGIN_ROOT/CLAUDE_PLUGIN_DATA in temp dirs. Java tools
# are stubs with the real output format; test_real_tools.sh runs the real ones.

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_SRC="$(cd "$TESTS_DIR/../java" && pwd)"

# Isolate git from the developer's global/system config and hooks.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

PASS=0
FAIL=0
TMP="$(cd "$(mktemp -d)" && pwd -P)"
trap 'rm -rf "${TMP:?}"' EXIT

# jq from a real binary: a mise shim fails without a configured version.
REAL_JQ=""
for dir in $(tr ':' ' ' <<<"$PATH"); do
  case "$dir" in */mise/shims) continue ;; esac
  [ -x "$dir/jq" ] && "$dir/jq" --version >/dev/null 2>&1 && { REAL_JQ="$dir/jq"; break; }
done
[ -n "$REAL_JQ" ] || REAL_JQ="$(mise x jq@1.8.2 -- which jq 2>/dev/null)"
[ -x "$REAL_JQ" ] || { echo "no working jq found" >&2; exit 2; }

BASE_TOOLS="$TMP/base-tools"
mkdir -p "$BASE_TOOLS"
for t in git bash sh env cat grep sed awk sort uniq dirname basename mkdir rm cp mv ls tr head tail wc date sleep mktemp pwd cut pgrep kill touch; do
  p="$(command -v "$t" || true)"
  case "$p" in /*) ln -s "$p" "$BASE_TOOLS/$t" ;; esac
done
ln -s "$REAL_JQ" "$BASE_TOOLS/jq"

ENV_N=0
# new_env: fresh sandbox. Sets SANDBOX, WORK (git repo), ROOT (plugin copy), DATA, SID, TOOLPATH, LOG.
new_env() {
  ENV_N=$((ENV_N + 1))
  SANDBOX="$TMP/env-$ENV_N"
  WORK="$SANDBOX/repo"
  ROOT="$SANDBOX/plugin"
  DATA="$SANDBOX/data"
  SID="sess-$ENV_N"
  TOOLPATH="$SANDBOX/bin"
  LOG="$SANDBOX/calls.log"
  mkdir -p "$WORK" "$DATA" "$TOOLPATH"
  cp -R "$PLUGIN_SRC" "$ROOT"
  cp -P "$BASE_TOOLS"/* "$TOOLPATH"/
  : >"$LOG"
  git -C "$WORK" init -q
  git -C "$WORK" config user.email t@example.com
  git -C "$WORK" config user.name t
  stub_tools
}

# stub_tools: formatter rewrites UGLY; checkstyle flags CSBAD; pmd flags PMDBAD.
stub_tools() {
  cat >"$TOOLPATH/google-java-format" <<STUB
#!/bin/sh
[ "\$1" = --version ] && exit 0
echo "google-java-format \$*" >>"$LOG"
for a in "\$@"; do
  case "\$a" in -*) ;; *) sed 's/UGLY/PRETTY/' "\$a" >"\$a.tmp" && mv "\$a.tmp" "\$a" ;; esac
done
STUB
  cat >"$TOOLPATH/checkstyle" <<STUB
#!/bin/sh
[ "\$1" = --version ] && exit 0
echo "checkstyle \$*" >>"$LOG"
shift 4
echo "Starting audit..."
for f in "\$@"; do
  grep -n CSBAD "\$f" | cut -d: -f1 | while read -r n; do echo "[ERROR] \$f:\$n:3: Bad style. [StubRule]"; done
done
echo "Audit done."
STUB
  cat >"$TOOLPATH/pmd" <<STUB
#!/bin/sh
[ "\$1" = --version ] && exit 0
echo "pmd \$*" >>"$LOG"
for list in "\$@"; do :; done
while read -r f; do
  grep -n PMDBAD "\$f" | cut -d: -f1 | while read -r n; do printf '%s:%s:\tStubPmdRule:\tBad code.\n' "\$f" "\$n"; done
done <"\$list"
grep -q PMDBAD \$(cat "\$list") && exit 4
exit 0
STUB
  chmod +x "$TOOLPATH/google-java-format" "$TOOLPATH/checkstyle" "$TOOLPATH/pmd"
}

# replace_tool <name> <script body>: swap a tool for a custom stub.
replace_tool() {
  rm -f "${TOOLPATH:?}/$1"
  printf '#!/bin/sh\n%s\n' "$2" >"$TOOLPATH/$1"
  chmod +x "$TOOLPATH/$1"
}

# write_file <relpath> <content>
write_file() {
  mkdir -p "$(dirname "$WORK/$1")"
  printf '%s' "$2" >"$WORK/$1"
}

commit_all() {
  git -C "$WORK" add -A && git -C "$WORK" -c core.hooksPath=/dev/null -c commit.gpgsign=false commit -q -m fixture
}

# run_hook <script> <json>; sets RC, OUT, ERR.
run_hook() {
  (
    cd "$WORK" || exit 99
    PATH="$TOOLPATH" CLAUDE_PLUGIN_ROOT="$ROOT" CLAUDE_PLUGIN_DATA="$DATA" \
      bash "$ROOT/scripts/$1" <<<"$2" >"$SANDBOX/out" 2>"$SANDBOX/err"
  )
  RC=$?
  OUT="$(cat "$SANDBOX/out")"
  ERR="$(cat "$SANDBOX/err")"
}

# edit_json <relpath>: PostToolUse input as Claude Code sends it.
edit_json() {
  "$REAL_JQ" -nc --arg sid "$SID" --arg cwd "$WORK" --arg f "$WORK/$1" \
    '{session_id:$sid,cwd:$cwd,hook_event_name:"PostToolUse",tool_name:"Write",tool_input:{file_path:$f}}'
}

# patch_json <patch body>: PostToolUse input as Codex sends it.
patch_json() {
  "$REAL_JQ" -nc --arg sid "$SID" --arg cwd "$WORK" --arg patch $'*** Begin Patch\n'"$1"$'\n*** End Patch' \
    '{session_id:$sid,cwd:$cwd,hook_event_name:"PostToolUse",tool_name:"apply_patch",tool_input:{command:$patch}}'
}

# agent_edit <relpath> <content>: write the file, then fire the edit hook.
agent_edit() {
  write_file "$1" "$2"
  run_hook format-on-edit.sh "$(edit_json "$1")"
}

run_stop() {
  run_hook lint-on-stop.sh "{\"session_id\":\"$SID\",\"cwd\":\"$WORK\",\"hook_event_name\":\"Stop\",\"stop_hook_active\":false}"
}

ok() { PASS=$((PASS + 1)); echo "  ok   $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL $1"; [ -z "${2:-}" ] || sed 's/^/       /' <<<"$2"; }
assert_eq() { # name expected actual
  if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "expected: $2"$'\n'"actual:   $3"; fi
}
assert_contains() { # name haystack needle
  case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "missing: $3"$'\n'"in: $2" ;; esac
}
assert_not_contains() {
  case "$2" in *"$3"*) bad "$1" "unexpected: $3"$'\n'"in: $2" ;; *) ok "$1" ;; esac
}
finish() {
  echo "passed=$PASS failed=$FAIL"
  [ "$FAIL" -eq 0 ]
}
