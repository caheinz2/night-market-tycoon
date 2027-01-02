# Working on the code

- Godot 4.8, GDScript with static types, Compatibility renderer. The project is in `game/`.
- **Rules apart from pictures.** Crowd, money and placement logic goes in plain
  classes with no nodes, so tests can run it without a screen. Nodes draw it and take input.
- Sizes in the view scripts are units: a tile is 64×32, a cell of a model 32×32. New art has
  **two pixels to a unit** (128×64 a tile), which is 1:1 where the view starts at 1080p.
- **The art is painted beforehand**: `python3 tools/art/paint.py` (needs numpy and Pillow) makes
  everything in `game/art/` and `art_places.gd` again, the same each time. Don't change those by
  hand. Run it with `--check` before merging a change to `tools/art/`. To add a thing:
  1. Write its model in `tools/art/things.py`, or `stalls.py` for a stall, with its front at the largest y, and list it in `THINGS` in `paint.py`.
  2. Look at it from every side: `--sheet <file.png>` also shows all things in both sets, enlarged.
  3. Run `godot --headless --path game --import` and commit the `.png` and `.png.import` files.
  4. Get it with `PaintedArt.picture(name, small)`, and use its `detail` when placing it. See `ItemArt`.
- **What stands around the lot** is in `tools/art/homes.py` and `street.py`, listed in `TOWN` in `paint.py`,
  and painted into one picture, `town.png`, so that the game draws it in one go. `Town` says where each
  thing stands: plots are laid out once from a seed, and things across the street are placed by hand.
  Use its `Town.Thing` with an area that no other thing shares, or the drawing order can't be right.
  The landmarks and the train are in `landmarks.py`. The landmarks stand where the view at the start shows them: a test says so.
  What goes on there in the evening is in `TownEvening`, and follows from the night time alone, so that it
  stops with a pause and keeps up at 4×. What moves is drawn by `TownTraffic`, between two layers of what stands.
  When a home's windows are lit is in `Town.Thing`, and the shader in `Surroundings` decides, so nothing is drawn again for it.
  Most of the screen is the surroundings, so measure the time for a frame when you change their shaders
  or add anything wide: what is see-through costs as much as what isn't.
- **The small set**, one pixel to a unit, is for 1280×720 and for zooming out. Look at it at 1:1.
  Give a thing a `small` model of its own when parts of it are thinner than two units or closer
  together than that (slats, ribs, skewers, window bars): fewer, larger and plainer parts, with the same outline.
- **Visitors** are bodies and heads in `tools/art/visitors.py`, all in `people.png`. Its pixels say which
  cloth they are and how light, and `PersonArt` gives everyone a row of colours for that. Who wears what,
  how often and in which colours is in `PersonLook`, which must not touch how people behave.
  What a stall sells needs a picture in `HELD` there, named for the stall; it becomes `held-<stall>.png`.
  `people` in `tools/screenshot.sh` shows thirty of them in every pose. Keep enough light clothes: dark ones sink into the night.
- The ground is in `tools/art/ground.py`. A kind's tiles run on into each other, so noise has to
  start over at the edge of its patch. Keep large areas calm.
- **Lamps light the sides that face them.** The painter saves which way each pixel faces: for things in
  `sides/`, for visitors in the green and blue of `people.png`. `LampWays` says where the light on a spot
  comes from, one way for all lamps together, and `MarketSenses` alone how much there is. The ground keeps
  that as it is. A mirrored picture needs its sides mirrored: see `EveningLight.standing_mirrored`.
- Shadows are shapes that `ShadowView` lays on the ground, so don't paint any. White things take a paler sky
  and lamp than the rest (`PALE_SKY`, `PALE_LAMP`): after changing a light's colour, look at white cloth near closing.
- `time` in `tools/screenshot.sh` measures a frame. Run it in turns with main: other programs change it a lot.
- Only the gate and a stall's one main sign carry writing. The characters are in `tools/art/signs.py`,
  drawn by hand. Only real words that suit their sign. Look at each at the size a player sees, from
  both sides and in both sets: strokes run together when slanted, a roof can cut off the top one,
  and a character that looks like another one has to go.
- From behind, people tell a stall by what is on its counter, so keep its back low and open.
  From the front, a cloth easily hides the vendor. See `tools/art/stalls.py`.
- Whatever is drawn on the lot gets its light from `EveningLight`: give it one of
  its materials, with the node where the thing stands and the picture moved by its
  `offset`. Pictures are painted for early dusk, and glowing pixels have an alpha of 254.
- What a thing does is shown while placing it. When something you can build gets a new effect,
  add it to `ThingEffect` too, and take the numbers from the rules.
- `StallReport` says why a stall did well or badly. When a new rule decides who notices, queues or
  buys, see that its lines stay true. New advice needs a test that follows it in replayed nights.
- What sets a stall apart is data on its `ItemType`, set in the `Catalogue`. Rules ask for that or for
  its kind, never for its id. Parts 12, 13 and 20 of `tools/replay-nights.sh` show whether each still has a
  spot of its own, and part 21 what decorations do for shaved ice and plants.
- Who is around a stall that needs calm is counted for the whole lot at once, at most once a step and only if
  someone asks: see `MarketNight._is_too_crowded`.
- A decoration does one thing, also set as data on its `ItemType`. `Decorations` knows who is near enough, and
  `MarketSenses` what a banner does for a stall. Nobody gets the same from two of them that stand together, and they use
  none of a visitor's random numbers, so evenings without any stay as they are. Parts 15 to 18 of the same table
  show where each beats a lantern or a bench and where it doesn't, and part 19 what ten in one place do.
- Each thing in the `Catalogue` has a line, `about`, that says what it does for the market.
  Keep it true to the rules when they change, and to two lines in the panel. Up to eight
  stalls and eight other things fit in the toolbar; `sixteen` in `tools/screenshot.sh` shows that many.
- The lot has nine possible sizes: see `Land`. Take its size from the layout, never as 12×12, and
  try what you change on the largest one too. What stands around it asks `Neighbourhood.is_free`
  whether a place is free at the current size, and stays where it is when the lot grows.
  Lanes that never move are in `Neighbourhood.LANES`; a test says when one leads nowhere.
- Randomness comes from a seeded `RandomNumberGenerator` passed in, so a night can be replayed.
- Tests are `test_*` methods in `game/tests/test_*.gd`. They return `""` to pass or a message to fail.
  They run in several processes at once and in no fixed order, so a test can't lean on another one.
- What is kept between sittings is in `SavedMarket`. Check what you read: the file may be damaged.
  Raise its `VERSION` with every new key and every new thing in the `Catalogue`, or an older game would
  lose them without a word. Give a new key a default for files without it. A test reminds you.
- `MarketFile` keeps an older copy beside the market. Change files on disk only through its `_put`, `_rename` and
  `_remove`: `test_older_copy.gd` stops after each of those, as a crash or a power cut would.
- The main scene only uses the player's own file when it is the game itself. A test that needs
  one sets `auto_save.file` before adding the scene; to run the game by hand, add `-- save=<path>`.
- `tools/check.sh` should stay under 45 s on a quiet machine. It lists the slowest tests: look there first when it grows.
  Nearly all of it is nights being played, about 0.2 s each on the smallest lot. Before you replay more, see
  whether a test that already plays the same market can look at it too, and use the fewest nights that show the
  effect clearly. What is settled at opening, like who comes when, needs no night at all.
- **No step of the rules may take more than about 20 ms**, or the game stops for a moment just when the player
  has moved something. `tools/time-steps.sh` measures that in full markets. When you add a rule:
  - `_act()`, `_look_around()` and `_choose_stall()` run for everyone, for every stall. Do the cheap test that
    settles most cases first, and work out what only depends on the layout once, in `_take_in_changes()`.
  - Draw the same random numbers whether or not something is near enough to matter.
  - What only a report needs goes in `WeighedLooks`, which does its work on steps with nothing else to do.
  - Ask `WalkMap` for a way only when someone is about to take it or weighs up going there, and say from where:
    after a change it repairs old ways a few at a time. Limit work by counting it, never by the clock, or
    the same seed gives another night on a slower computer.
  - To see that a quicker way changes nothing, compare every position in every step with main, not only the table.
- After changing how people walk, queue or sit, or how changes to the lot are
  taken in, run `tools/fiddle-nights.sh`, the long version of the random-changes test.
- Commit the `.uid` files Godot creates beside scripts. Never commit `.godot/` or `build/`.
- Comments explain why, not what.
- Art and sound must be made for this project or have a licence that allows
  commercial use. List anything from outside in `docs/CREDITS.md` with its source and licence.
- After changing how the crowd behaves or what things cost, run `tools/replay-nights.sh`
  and compare its table with the one from main: where things stand must keep mattering.
- Before merging: `tools/check.sh`, and look at a screenshot when anything visible changed.
