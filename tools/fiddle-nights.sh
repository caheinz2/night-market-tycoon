#!/usr/bin/env bash
# Usage: tools/fiddle-nights.sh [nights, 60] [first seed, 0]
# Changes the lot at random during many nights and checks that nobody gets
# stuck, first on the smallest lot and then on the largest with its largest crowd.
# tools/check.sh does the first 5 and the first 1; run this after changing how people
# walk, queue or sit, or how changes to the lot are taken in.
set -euo pipefail
cd "$(dirname "$0")/../game"
godot="${GODOT:-godot}"
log="$(mktemp)"; trap 'rm -f "$log"' EXIT
# Godot can report a script error and still exit 0, so look for errors too.
run() {
  local status=0
  timeout 900 "$godot" --headless --path . "$@" 2>&1 | tee "$log" || status=$?
  if [ $status -ne 0 ] || grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log"; then
    echo "FAILED: see above (exit code $status)"; exit 1
  fi
}
run --import >&2
run --script res://tests/fiddle_nights.gd -- "$@"
