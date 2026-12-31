#!/usr/bin/env bash
# Usage: tools/screenshot.sh <absolute path.png> [frames to wait] [sample] [zoom=1..4] [cell=x,y]
# `sample` fills the lot with every item; `cell` centres the view. Needs xvfb.
set -euo pipefail
: "${1:?usage: tools/screenshot.sh <absolute path.png> [frames] [sample] [zoom=N] [cell=x,y]}"
xvfb-run -a -s "-screen 0 1280x720x24" "${GODOT:-godot}" --path "$(dirname "$0")/../game" \
  --rendering-driver opengl3 --audio-driver Dummy --script res://tests/screenshot.gd -- "$@"
