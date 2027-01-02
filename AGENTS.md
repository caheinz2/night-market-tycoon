# Working on the code

- Godot 4.8, GDScript with static types, Compatibility renderer. The project is in `game/`.
- **Rules apart from pictures.** Crowd, money and placement logic goes in plain
  classes with no nodes, so tests can run it without a screen. Nodes draw it and take input.
- Sizes in the view scripts are art pixels: a tile is 64×32, a cell of a model 32×32.
  Models that start with `SolidModel.small` are older art at double size, to be redrawn.
- Japanese text comes from `SignArt`, drawn by hand. Only real words that suit their
  sign; list new ones in `test_signs.gd`. Look at each at 2×: slanted, thin strokes
  run together, and a character that looks like another one has to go.
- What stands behind a counter is easily hidden by a cloth in front of it. See `StallArt`.
- Whatever is drawn on the lot gets its light from `EveningLight`: give it one of
  its materials, with the node where the thing stands and the picture moved by its
  `offset`. Pictures are painted for early dusk, and glowing pixels have an alpha of 254.
- What a thing does is shown while placing it. When something you can build gets a new effect,
  add it to `ThingEffect` too, and take the numbers from the rules.
- `StallReport` says why a stall did well or badly. When a new rule decides who notices, queues or
  buys, see that its lines stay true. New advice needs a test that follows it in replayed nights.
- Each thing in the `Catalogue` has a line, `about`, that says what it does for the market.
  Keep it true to the rules when they change, and to two lines in the panel. Up to eight
  stalls and eight other things fit in the toolbar; `sixteen` in `tools/screenshot.sh` shows that many.
- Randomness comes from a seeded `RandomNumberGenerator` passed in, so a night can be replayed.
- Tests are `test_*` methods in `game/tests/test_*.gd`. They return `""` to pass or a message to fail.
  They run in several processes at once and in no fixed order, so a test can't lean on another one.
- What is kept between sittings is in `SavedMarket`. Check what you read: the file may be damaged.
  Raise its `VERSION` with every new key and every new thing in the `Catalogue`, or an older game would
  lose them without a word. Give a new key a default for files without it. A test reminds you.
- The main scene only uses the player's own file when it is the game itself. A test that needs
  one sets `auto_save.file` before adding the scene; to run the game by hand, add `-- save=<path>`.
- `tools/check.sh` should stay under 45 s on a quiet machine. It lists the slowest tests: look there first when it grows.
- After changing how people walk, queue or sit, or how changes to the lot are
  taken in, run `tools/fiddle-nights.sh`, the long version of the random-changes test.
- Commit the `.uid` files Godot creates beside scripts. Never commit `.godot/` or `build/`.
- Comments explain why, not what.
- Art and sound must be made for this project or have a licence that allows
  commercial use. List anything from outside in `docs/CREDITS.md` with its source and licence.
- After changing how the crowd behaves or what things cost, run `tools/replay-nights.sh`
  and compare its table with the one from main: where things stand must keep mattering.
- Before merging: `tools/check.sh`, and look at a screenshot when anything visible changed.
