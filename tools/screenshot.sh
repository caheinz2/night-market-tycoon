#!/usr/bin/env bash
# Usage: tools/screenshot.sh <absolute path.png> [frames to wait] [option]...
# Options run in order: `sample` fills the lot with every item, `previews` adds
# some of those, `market` builds a likelier one instead, `night=60` opens it and
# stops that many seconds in (put `seed=7` before it for another crowd), `zoom=1..4`, `cell=x,y` centres the view, `key=R` presses a
# key, `point=x,y` and `click=x,y` use the mouse at a cell. Needs xvfb.
set -euo pipefail
: "${1:?usage: tools/screenshot.sh <absolute path.png> [frames] [option]...}"
xvfb-run -a -s "-screen 0 1280x720x24" "${GODOT:-godot}" --path "$(dirname "$0")/../game" \
  --rendering-driver opengl3 --audio-driver Dummy --script res://tests/screenshot.gd -- "$@"
