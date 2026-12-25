#!/usr/bin/env bash
# install.sh against stub CLIs that log their arguments.
set -u
cd "$(dirname "$0")/.." || exit 2
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT
export LOG="$SANDBOX/log"
fail=0

check() { # name expected actual
  if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FAIL $1"; printf 'expected:\n%s\nactual:\n%s\n' "$2" "$3"; fail=1; fi
}
stub() { # path: logs "<name> <args>", drains stdin, fails when an argument contains "bad"
  mkdir -p "$(dirname "$1")"
  printf '#!/bin/sh\ncat >/dev/null\necho "%s $*" >>"$LOG"\ncase "$*" in *bad*) exit 1;; esac\n' "$2" >"$1"
  chmod +x "$1"
}
run() { # bindir args...: runs through stdin like curl | bash
  local bin="$1"; shift
  : >"$LOG"
  PATH="$SANDBOX/$bin:/usr/bin:/bin" CHATGPT_CODEX="$SANDBOX/app/codex" bash -s -- "$@" <install.sh >"$SANDBOX/out" 2>&1
  RC=$?
}
stub "$SANDBOX/both/claude" claude
stub "$SANDBOX/both/codex" codex
stub "$SANDBOX/claude-only/claude" claude
mkdir -p "$SANDBOX/none"

echo "install.sh"
run both
check "both agents, default plugins" "claude plugin marketplace add brian-huanggg/harness-plugins
claude plugin install router@harness-plugins
claude plugin install spec@harness-plugins
claude plugin install implement@harness-plugins
claude plugin install review@harness-plugins
codex plugin marketplace add brian-huanggg/harness-plugins
codex plugin add router@harness-plugins
codex plugin add spec@harness-plugins
codex plugin add implement@harness-plugins
codex plugin add review@harness-plugins" "$(cat "$LOG")"
check "both: exit 0" 0 "$RC"

run both golang --codex
check "one agent, chosen plugin" "codex plugin marketplace add brian-huanggg/harness-plugins
codex plugin add golang@harness-plugins" "$(cat "$LOG")"
check "golang on codex: mentions hook trust" 1 "$(grep -c '/hooks' "$SANDBOX/out")"
run both --claude golang
check "golang on claude: no hook trust note" 0 "$(grep -c '/hooks' "$SANDBOX/out")"

run claude-only spec
check "only the installed agent" "claude plugin marketplace add brian-huanggg/harness-plugins
claude plugin install spec@harness-plugins" "$(cat "$LOG")"
run claude-only --codex
check "named but missing agent: fails" 1 "$RC"

run none
check "no agent: fails" 1 "$RC"
run both --nope
check "unknown option: exit 2, runs nothing" "2:" "$RC:$(cat "$LOG")"

run both bad
check "failed plugin: exit 1, other agent still tried" "1:2" "$RC:$(grep -c 'bad@' "$LOG")"

stub "$SANDBOX/app/codex" bundled-codex
run none spec
check "falls back to the CLI inside ChatGPT.app" "bundled-codex plugin marketplace add brian-huanggg/harness-plugins
bundled-codex plugin add spec@harness-plugins" "$(cat "$LOG")"

exit "$fail"
