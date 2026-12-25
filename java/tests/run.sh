#!/usr/bin/env bash
# Run every test_*.sh in parallel; exit non-zero if any fails or none ran.
cd "$(dirname "$0")" || exit 2
logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT
pids=()
names=()
for t in test_*.sh; do
  [ -f "$t" ] || continue
  bash "$t" >"$logs/$t" 2>&1 &
  pids+=("$!")
  names+=("$t")
done
[ "${#pids[@]}" -gt 0 ] || { echo "no test files ran"; exit 1; }
failed=()
for i in "${!pids[@]}"; do
  if wait "${pids[$i]}"; then result=ok; else result=FAIL; failed+=("${names[$i]}"); fi
  cat "$logs/${names[$i]}"
  echo "== ${names[$i]}: $result"
done
if [ "${#failed[@]}" -gt 0 ]; then
  echo "FAILED: ${failed[*]}"
  exit 1
fi
echo "all ${#pids[@]} test files passed"
