# The art trial (#41)

One corner of the market drawn in several ways. Nothing in the game uses this.
It needs Python with numpy and Pillow, and the pictures are in `docs/pictures/art-trial/`.

    godot --path game --resolution 1920x1080 --script "$PWD/tools/art-trial/today.gd" -- <folder> 2
    python3 tools/art-trial/draw.py <folder> <folder>

The first line draws today's game and saves its light at 19:40, which the second starts from.

- `today.gd` holds the layout: who and what stands where. `corner.py` repeats its numbers.
- `painter.py` traces small models made of simple solids, one ray to a pixel, at any scale.
- `materials.py` has wood, cloth, tiles and earth, `people.py` the visitors, `corner.py` the things.
- `looks.py` turns that into a picture: `game_light` for versions 1 and 2, `lamp_light` for 3.
- `sheet.py` puts enlarged details side by side.
- `sprites.py` and `measure.gd` measure what each way would cost in the game.
