# Night Market Tycoon

*(working title)* A cosy tycoon game about laying out a night market in a 1960s
Tokyo suburb. Made with Godot 4.8 and GDScript.

**To play:** download the zip from the latest release, unzip it and run
`NightMarketTycoon.exe`. Windows may warn that the app is unsigned: choose
*More info*, then *Run anyway*.

The market saves by itself. On Windows it is kept in `%APPDATA%\NightMarketTycoon`.
Beside it is an older copy, from the evening before, which the game goes back to if the
newest file is damaged.

This is also an experiment: an AI project manager plans the work, AI builders do
it one issue at a time, and the owner plays each milestone and reacts.

| | |
|---|---|
| `docs/VISION.md` | What the game is. Only the owner changes it |
| `docs/ROADMAP.md` | Milestones, kept by the project manager |
| `docs/DECISIONS.md` | Decisions made along the way, and why |
| `docs/EXPERIMENT.md` | How the AI-run project is going |
| `AGENTS.md` | How to work on the code |

`tools/check.sh` runs the checks, `tools/build-windows.sh` makes the Windows
build, and `tools/screenshot.sh <file.png>` takes a picture of the game.
`tools/replay-nights.sh` measures how sample layouts do over many nights, and
`tools/fiddle-nights.sh` looks for visitors who get stuck when the lot keeps changing.
`tools/time-steps.sh` measures how long the rules take while things are changed in a full market.
