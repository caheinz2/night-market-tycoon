#!/usr/bin/env bash
# Everything that must pass before a merge: scripts load, tests pass, the game runs.
# The tests are shared out over a few processes; CHECK_JOBS=1 runs them in one.
set -euo pipefail
cd "$(dirname "$0")/../game"
godot="${GODOT:-godot}"
# Others may be using this machine, so leave a core free and take three at most.
jobs=$(( $(nproc) - 1 )); jobs=$(( jobs > 3 ? 3 : jobs < 1 ? 1 : jobs ))
jobs="${CHECK_JOBS:-$jobs}"
work="$(mktemp -d)"
pids=()
trap '[ ${#pids[@]} -eq 0 ] || kill "${pids[@]}" 2>/dev/null || true; rm -rf "$work"' EXIT

# Godot can report a script error and still exit 0, so look for errors too.
run() {
  echo "== $1"; shift
  local status=0
  timeout 300 "$godot" --headless --path . "$@" > "$work/log" 2>&1 || status=$?
  if [ $status -ne 0 ] || grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$work/log"; then
    grep -vE '^.{0,6}\[ *[0-9]+% \]|\[ DONE \]' "$work/log" || true
    echo "FAILED: see above (exit code $status)"; exit 1
  fi
}

run "import" --import

echo "== tests, in $jobs processes"
mkdir "$work/claims"
for i in $(seq "$jobs"); do
  # A fixed frame rate keeps a busy machine from changing what the tests see.
  timeout 300 "$godot" --headless --fixed-fps 60 --path . --script res://tests/run.gd -- "$work/claims" > "$work/tests-$i.log" 2>&1 &
  pids+=($!)
done
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=$?; done
pids=()
awk -f ../tools/test-report.awk "$work"/tests-*.log || status=1
if [ $status -ne 0 ]; then echo "FAILED: see above (exit code $status)"; exit 1; fi

# The game itself, but not with the market of whoever plays on this machine.
run "smoke test" --fixed-fps 60 --quit-after 120 -- "save=$work/market.json"
[ -s "$work/market.json" ] || { echo "FAILED: the game didn't save its market"; exit 1; }
echo "all checks passed in $SECONDS s"
