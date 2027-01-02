# The art trial (#41)

**The game's own art is made by `tools/art/` since #42**, which took over the painter, the materials, the lantern and the bench. The stalls and the people followed in #45. The visitors followed in #33 (`tools/art/visitors.py`). What is left here is the lamplight (`lamp_light` in `tools/art/looks.py`, #46).

One corner of the market drawn in several ways. Nothing in the game uses this.
It needs Python with numpy and Pillow, and the pictures are in `docs/pictures/art-trial/`.

    godot --path game --resolution 1920x1080 --script "$PWD/tools/art-trial/today.gd" -- <folder> 2
    python3 tools/art-trial/draw.py <folder> <folder>

`<folder>` has to exist and be an absolute path. The first line draws the game, without its ground since #42, and saves its light at 19:40, which the second starts from. They write `today.png`, `1.png`, `2.png` and so on, which were given longer names here.

- `today.gd` draws the people from before #33, so it only runs on commit 7a1d534 or older. It holds the layout: who and what stands where. `corner.py` repeats its numbers.
- `tools/art/painter.py` traces small models made of simple solids, one ray to a pixel, at any scale.
- `tools/art/materials.py` has wood, cloth and tiles, `people.py` people and `stalls.py` the stalls; `corner_ground.py` has the trial's ground and `corner.py` the rest.
- `tools/art/looks.py` turns that into a picture: `game_light` for versions 1 and 2, `lamp_light` for 3.
- `sheet.py` puts enlarged details side by side: `python3 sheet.py out.png 3 640 350 320 240 2 today.png 1.png 2.png 3.png`.
- `sprites.py` and `measure.gd` measure what each way would cost in the game.
