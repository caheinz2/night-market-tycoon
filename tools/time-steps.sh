#!/usr/bin/env bash
# Usage: tools/time-steps.sh
# How long the rules take for one step while the player changes things in a full
# market, on the smallest and the largest lot. No step should take more than
# about 20 ms on the build machine, or the game stops for a moment.
set -euo pipefail
cd "$(dirname "$0")/../game"
godot="${GODOT:-godot}"
log="$(mktemp)"; trap 'rm -f "$log"' EXIT
"$godot" --headless --path . --import > /dev/null 2>&1
"$godot" --headless --path . --script res://tests/time_steps.gd 2>&1 | tee "$log"
if grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log"; then echo "FAILED: errors above"; exit 1; fi
