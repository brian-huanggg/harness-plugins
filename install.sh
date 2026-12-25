#!/usr/bin/env bash
# Install harness-plugins into Claude Code and Codex through their own plugin commands.
set -euo pipefail

SOURCE="${HARNESS_PLUGINS_SOURCE:-brian-huanggg/harness-plugins}"
MARKETPLACE=harness-plugins
DEFAULT_PLUGINS=(router spec implement review)
# The ChatGPT desktop app bundles the Codex CLI without putting it on PATH.
CHATGPT_CODEX="${CHATGPT_CODEX:-/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex}"

usage() {
  cat <<'USAGE'
Usage: install.sh [--claude] [--codex] [plugin...]

Installs into every agent found on this machine, or only the ones you name.
Default plugins: router spec implement review
Also available:  golang java
USAGE
}

find_cli() {
  command -v "$1" && return 0
  [ "$1" = codex ] && [ -x "$CHATGPT_CODEX" ] && echo "$CHATGPT_CODEX"
}

# install_into <claude|codex> <plugin...>
# stdin is closed off so the CLIs cannot swallow the script under `curl | bash`.
install_into() {
  local agent="$1" cli verb=install plugin
  shift
  cli="$(find_cli "$agent")" || { echo "$agent: command not found" >&2; return 1; }
  [ "$agent" = codex ] && verb=add
  echo "==> $agent ($cli)"
  "$cli" plugin marketplace add "$SOURCE" </dev/null || return 1
  for plugin in "$@"; do
    "$cli" plugin "$verb" "$plugin@$MARKETPLACE" </dev/null || return 1
  done
}

main() {
  local agents=() plugins=() failed=0 agent
  while [ $# -gt 0 ]; do
    case "$1" in
      --claude | --codex) agents+=("${1#--}") ;;
      -h | --help) usage; return 0 ;;
      -*) echo "unknown option: $1" >&2; usage >&2; return 2 ;;
      *) plugins+=("$1") ;;
    esac
    shift
  done
  [ "${#plugins[@]}" -gt 0 ] || plugins=("${DEFAULT_PLUGINS[@]}")
  if [ "${#agents[@]}" -eq 0 ]; then
    for agent in claude codex; do
      if find_cli "$agent" >/dev/null; then agents+=("$agent"); fi
    done
  fi
  [ "${#agents[@]}" -gt 0 ] || { echo "Neither Claude Code nor Codex was found." >&2; return 1; }

  for agent in "${agents[@]}"; do
    install_into "$agent" "${plugins[@]}" || { echo "$agent: install failed" >&2; failed=1; }
  done
  [ "$failed" -eq 0 ] || return 1
  echo "Done. Start a new session to use the plugins; restart the ChatGPT desktop app if it is open."
  case " ${agents[*]} : ${plugins[*]} " in
    *" codex "*:*" golang "*) echo "Codex skips the golang hooks until you review and trust them: run codex, then /hooks." ;;
  esac
}

main "$@"
