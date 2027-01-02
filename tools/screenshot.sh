#!/usr/bin/env bash
# Usage: tools/screenshot.sh <absolute path.png> [frames to wait] [option]...
# Options run in order: `sample` fills the lot with things from every side, `later` does so
# with the three later stalls and `last` with shaved ice and plants, `eight` builds all eight on the largest lot, `previews` adds some of the first, `market` builds a likelier one instead, `decorated` the same with
# all four decorations, and
# `unlit` takes its lanterns away. `first` and `dark` buy a
# sensible and a poor first market, and `corner=3` builds the street with the 4th
# thing that tools/replay-nights.sh adds to its empty corner (0 is nothing).
# `night=60` opens it and stops that many
# seconds in (put `seed=7` before it for other people, or `crowd=120` for more),
# and `evenings=2` plays that many, up to the summary of the last, which `go-on`
# leaves. `facing=1` builds a street with a ramen cart that faces away. `zoom=2` shows
# a unit as 2×2 window pixels (1, 2, 4, 6 ...), `plain` leaves out the interface and symbols,
# `cell=x,y` centres the view, `key=R` presses a key, `point=x,y` and `click=x,y`
# use the mouse at a cell, and `tool=bench` points at a tool button. `sixteen`
# fills the toolbar with made-up things. `start-over` asks whether to, and `damaged`
# starts with a saved market that can't be read, and `older` with one that has an older copy.
# `people` shows thirty visitors in every pose instead of the game, others after `seed=7`.
# `lot=20x16` gives the lot another size, and `lanes` fills the largest with a market of
# several lanes. `money=9000` fills the purse.
# `time` prints how long a frame takes from there on, to compare two versions in turns.
# SIZE=1920x1080 before the command sets the window size. Needs xvfb.
set -euo pipefail
: "${1:?usage: tools/screenshot.sh <absolute path.png> [frames] [option]...}"
size="${SIZE:-1280x720}"
xvfb-run -a -s "-screen 0 ${size}x24" "${GODOT:-godot}" --path "$(dirname "$0")/../game" --resolution "$size" \
  --rendering-driver opengl3 --audio-driver Dummy --script res://tests/screenshot.gd -- "$@"
