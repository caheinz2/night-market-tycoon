#!/usr/bin/env bash
# Everything that must pass before a merge: scripts load, tests pass, the game runs.
set -euo pipefail
cd "$(dirname "$0")/../game"
godot="${GODOT:-godot}"
log="$(mktemp)"; trap 'rm -f "$log"' EXIT
# Godot can report a script error and still exit 0, so look for errors too.
run() {
  echo "== $1"; shift
  timeout 300 "$godot" --headless --path . "$@" 2>&1 | tee "$log"
  if grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log"; then echo "FAILED: errors above"; exit 1; fi
}
run "import" --import
run "tests" --script res://tests/run.gd
run "smoke test" --quit-after 120
echo "all checks passed"
