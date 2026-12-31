#!/usr/bin/env bash
# Usage: tools/screenshot.sh <absolute path.png> [frames to wait]. Needs xvfb.
set -euo pipefail
: "${1:?usage: tools/screenshot.sh <absolute path.png> [frames]}"
xvfb-run -a -s "-screen 0 1280x720x24" "${GODOT:-godot}" --path "$(dirname "$0")/../game" \
  --rendering-driver opengl3 --audio-driver Dummy --script res://tests/screenshot.gd -- "$@"
