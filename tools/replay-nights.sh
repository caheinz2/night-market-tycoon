#!/usr/bin/env bash
# Usage: tools/replay-nights.sh [nights per layout, 30] [first seed, 1]
# Plays sample layouts over the same seeds without a screen and prints a table.
# The layouts are in game/tests/sample_nights.gd.
set -euo pipefail
cd "$(dirname "$0")/../game"
godot="${GODOT:-godot}"
[ -d .godot ] || "$godot" --headless --path . --import >/dev/null
"$godot" --headless --path . --script res://tests/replay_nights.gd -- "$@"
