#!/usr/bin/env bash
# Stop hook: lint packages the agent edited; block the stop on new issues.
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

# Failure policy: tooling problems never block; one notice per session per tool.
[ "$have_jq" = 1 ] || notice_once jq "$(fix_hint jq)"
usable=1
tool_works go version || { notice_once go "$(fix_hint go)"; usable=0; }
tool_works golangci-lint --version || { notice_once golangci-lint "$(fix_hint golangci-lint)"; usable=0; }
if [ "$usable" = 0 ]; then
  emit_system_message "$NOTICES"
  exit 0
fi

# Group edited files by nearest go.mod: "<modroot>\t<pkgdir>" unique lines.
groups="$(
  sort -u "$STATE/changed-files" | while IFS= read -r f; do
    [ -f "$f" ] || continue
    printf '%s\t%s\n' "$(module_root "$f")" "$(dirname "$f")"
  done | sort -u
)"
[ -n "$groups" ] || exit 0

report=""
timed_out=0
while IFS= read -r modroot; do
  [ -n "$modroot" ] || continue
  pkgs=()
  while IFS=$'\t' read -r m d; do
    [ "$m" = "$modroot" ] || continue
    rel="${d#"$modroot"}"
    rel="${rel#/}"
    pkgs+=("./${rel}")
  done <<<"$groups"

  args=(run --new-from-rev=HEAD --output.text.path=stdout --show-stats=false)
  find_repo_config "$modroot" || args+=(--config "${CLAUDE_PLUGIN_ROOT}/config/golangci.yml")
  outfile="$(mktemp)"
  (cd -P "$modroot" && run_with_timeout "${GOLANG_LINT_TIMEOUT:-120}" "$outfile" golangci-lint "${args[@]}" "${pkgs[@]}")
  rc=$?
  out="$(cat "$outfile")"
  rm -f "$outfile"
  if [ "$rc" -eq 124 ]; then
    notice_once timeout "golangci-lint timed out after ${GOLANG_LINT_TIMEOUT:-120}s; lint skipped. Narrow the edited packages or raise the limit with GOLANG_LINT_TIMEOUT."
    timed_out=1
    break
  fi
  if [ "$rc" -eq 1 ] && [ -n "$out" ]; then
    report="${report}${out}"$'\n'
  fi
done < <(cut -f1 <<<"$groups" | sort -u)

# List every //nolint added this turn: added lines vs HEAD (whole file if untracked).
nolints=""
while IFS= read -r f; do
  [ -f "$f" ] || continue
  d="$(dirname "$f")"
  if git -C "$d" ls-files --error-unmatch -- "$f" >/dev/null 2>&1; then
    added="$(git -C "$d" diff HEAD -U0 --no-color -- "$f" 2>/dev/null | grep '^+[^+]' | grep '//nolint' | sed 's/^+//' || true)"
  else
    added="$(grep '//nolint' "$f" || true)"
  fi
  [ -n "$added" ] && nolints="${nolints}${f}:"$'\n'"$(sed 's/^[[:space:]]*/    /' <<<"$added")"$'\n'
done < <(sort -u "$STATE/changed-files")
nolint_report=""
[ -n "$nolints" ] && nolint_report=$'//nolint added this turn:\n'"$nolints"

MAX_BLOCKS=3
if [ -n "$report" ]; then
  blocks="$(cat "$STATE/blocks" 2>/dev/null || echo 0)"
  if [ "$blocks" -ge "$MAX_BLOCKS" ]; then
    echo 0 >"$STATE/blocks"
    emit_system_message "golang: stopping with lint issues unresolved after 3 blocked stops. The code still has lint issues.${NOTICES:+ $NOTICES}"
    exit 0
  fi
  echo $((blocks + 1)) >"$STATE/blocks"
  # Exit 2: Claude Code reads only stderr, so tooling notices ride along there (stdout JSON is ignored).
  printf 'New lint issues in files you edited. Fix them before finishing:\n%s%s' "$report" "${nolint_report:+$'\n'$nolint_report}" >&2
  [ -n "$NOTICES" ] && printf '\ngolang: %s\n' "$NOTICES" >&2
  exit 2
fi
[ "$timed_out" = 1 ] || echo 0 >"$STATE/blocks"
msg="${NOTICES}"
[ -n "$nolint_report" ] && msg="${msg:+$msg
}golang: $nolint_report"
emit_system_message "$msg"
exit 0
