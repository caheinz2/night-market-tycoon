#!/usr/bin/env bash
# Usage: tools/replay-nights.sh [nights per layout, 30] [first seed, 1]
# Plays sample layouts over the same seeds without a screen and prints a table,
# then a few of them for five evenings in a row.
# The layouts are in game/tests/sample_nights.gd.
set -euo pipefail
cd "$(dirname "$0")/../game"
godot="${GODOT:-godot}"
log="$(mktemp)"; trap 'rm -f "$log"' EXIT
# Godot can report a script error and still exit 0, so look for errors too.
run() {
  "$godot" --headless --path . "$@" 2>&1 | tee "$log"
  if grep -qE 'SCRIPT ERROR|Parse Error|^ERROR:' "$log"; then echo "FAILED: errors above, so don't trust the table"; exit 1; fi
}
# Always, as switching branches leaves an old list of classes behind.
run --import >&2
run --script res://tests/replay_nights.gd -- "$@"
