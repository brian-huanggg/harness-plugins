#!/usr/bin/env bash
# Run every test_*.sh; exit non-zero if any fails or none ran.
cd "$(dirname "$0")" || exit 2
failed=()
ran=0
for t in test_*.sh; do
  [ -f "$t" ] || continue
  ran=$((ran+1))
  log="$(mktemp)"
  bash "$t" 2>&1 | tee "$log"
  rc=${PIPESTATUS[0]}
  totals="$(grep -E '^passed=[0-9]+ failed=[0-9]+' "$log" | tail -1)"
  rm -f "$log"
  if [ "$rc" -ne 0 ]; then failed+=("$t"); echo "== $t: FAIL ${totals:-no totals}"; else echo "== $t: ok ${totals}"; fi
done
if [ "$ran" -eq 0 ]; then
  echo "no test files ran"
  exit 1
fi
if [ "${#failed[@]}" -gt 0 ]; then
  echo "FAILED: ${failed[*]}"
  exit 1
fi
echo "all $ran test files passed"
