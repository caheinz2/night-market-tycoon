#!/usr/bin/env bash
# Usage: tools/fiddle-nights.sh [nights, 60] [first seed, 0]
# Changes the lot at random during many nights and checks that nobody gets
# stuck. tools/check.sh does the first 8; run this after changing how people
# walk, queue or sit, or how changes to the lot are taken in.
set -euo pipefail
cd "$(dirname "$0")/../game"
godot="${GODOT:-godot}"
log="$(mktemp)"; trap 'rm -f "$log"' EXIT
# Godot can report a script error and still exit 0 or never stop, so look for errors too.
"$godot" --headless --path . --import > /dev/null 2>&1
timeout 900 "$godot" --headless --path . --script res://tests/fiddle_nights.gd -- "$@" 2>&1 | tee "$log"
if grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log"; then echo "FAILED: errors above"; exit 1; fi
