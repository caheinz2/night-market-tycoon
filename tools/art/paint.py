"""Paints the game's art: python3 tools/art/paint.py

Writes every picture to game/art/ twice, full size and half size in small/, and
where each one goes to game/scripts/view/art_places.gd and, for the visitors,
art_people.gd. Needs Python with numpy and Pillow.
With nothing changed, the same pictures come out again.

    --check            only say whether the files are what the tool would make
    --faces <folder>   also save, outside the game, which way each pixel faces:
                       x, y and z as red, green and blue, with -1 to 1 as 0 to 255
    --sheet <file>     also put everything in one picture, to look at
"""
import argparse
import multiprocessing
import pathlib
import sys
import numpy as np
from PIL import Image
import ground
import homes
import landmarks
import looks
import stalls
import street
import things
import visitors
from materials import Materials
from painter import Painter

GAME = pathlib.Path(__file__).parents[2] / "game"
ART, PLACES = GAME / "art", GAME / "scripts/view/art_places.gd"
PEOPLE = PLACES.with_name("art_people.gd")
FULL, SMALL = 2, 1  # Pixels to a unit.
GLOW = 254  # The alpha that EveningLight takes for a light of its own.
CELL = 32


class Thing:
    """Something to paint. `model` draws it with its front at the largest y, on `size` units of
    ground. `small` is a simpler model for the half-size set, where the same one falls apart.
    `facings` are those of Facing in the game; None is for what looks the same from all sides.
    `vent` is where smoke leaves it."""

    def __init__(self, name, model, small=None, size=(CELL, CELL), facings=None, tall=70, margin=1, vent=None):
        self.name, self.model, self.small = name, model, small or model
        self.size, self.facings, self.tall, self.margin, self.vent = size, facings, tall, margin, vent


THINGS = [
    Thing("bench", things.bench, things.small_bench, facings=(0, 1, 2, 3)),
    Thing("lantern", things.lantern, things.small_lantern, margin=3),  # Room to sway.
    Thing("yakitori", stalls.yakitori, size=(64, CELL), facings=(0, 1, 2, 3), vent=(20, 25, 54)),
    Thing("ramen", stalls.ramen, size=(64, CELL), facings=(0, 1, 2, 3), tall=90, vent=(51, 5, 85)),
    Thing("goldfish", stalls.goldfish, size=(64, CELL), facings=(0, 1, 2, 3)),
    Thing("taiyaki", stalls.taiyaki, size=(64, CELL), facings=(0, 1, 2, 3), tall=90, vent=(20, 22, 30)),
    Thing("shooting", stalls.shooting, size=(64, CELL), facings=(0, 1, 2, 3), tall=90),
    Thing("toys", stalls.toys, size=(64, CELL), facings=(0, 1, 2, 3), tall=80),
    Thing("gate", stalls.gate, size=(64, CELL), facings=(0,), tall=90),
]

ALL_SIDES, BOTH_WAYS = (0, 1, 2, 3), (0, 1)
# What stands around the lot. All of it is in one picture, so that the game can draw it in one go.
TOWN = [
    Thing("old", homes.old, size=(96, 64), facings=ALL_SIDES, tall=100),
    Thing("tall", homes.tall, size=(96, 64), facings=ALL_SIDES, tall=110),
    Thing("tin", homes.tin, size=(64, 64), facings=ALL_SIDES),
    Thing("row", homes.row, size=(128, 64), facings=ALL_SIDES, tall=80),
    Thing("hip", homes.hip, size=(96, 64), facings=ALL_SIDES, tall=85),
    Thing("narrow", homes.narrow, size=(64, 64), facings=ALL_SIDES, tall=95),
    Thing("station", street.station, size=(224, 64), facings=(0,)),
    Thing("platform", street.platform, size=(64, CELL), facings=(0,), tall=40),
    Thing("platform-roof", street.platform_roof, size=(64, CELL), facings=(0,)),
    Thing("railing", street.railing, facings=(0,), tall=40),
    Thing("pole", street.pole, facings=BOTH_WAYS, tall=120),
    Thing("lamp-pole", street.lamp_pole, facings=ALL_SIDES, tall=120),
    Thing("bicycle", street.bicycle, facings=ALL_SIDES, tall=40),
    Thing("dustbin", street.dustbin, facings=BOTH_WAYS, tall=40),
    Thing("bucket", street.bucket, tall=40),
    Thing("fence", things.fence, things.small_fence, facings=BOTH_WAYS),
    Thing("hedge", street.hedge, facings=ALL_SIDES, tall=40),
    Thing("boards", street.board_fence, facings=ALL_SIDES, tall=40),
    Thing("laundry", street.laundry, size=(64, CELL), facings=BOTH_WAYS, tall=50),
    Thing("pipes", street.pipes, size=(64, 64), facings=BOTH_WAYS),
    Thing("beds", street.beds, facings=BOTH_WAYS, tall=40),
    Thing("pots", street.pots, tall=40),
    Thing("pump", street.pump, tall=50),
    Thing("crates", street.crates, tall=40),
    Thing("tree", street.tree, tall=80),
    Thing("big-tree", street.big_tree, size=(64, 64), tall=130),
    Thing("pine", street.pine, tall=80),
    Thing("bush", street.bush, tall=40),
    Thing("reeds", street.reeds, tall=40),
    Thing("bathhouse", landmarks.bathhouse, size=(128, 64), facings=(1,), tall=130),
    Thing("tobacco", landmarks.tobacco, size=(64, 64), facings=(1,)),
    Thing("post-box", landmarks.post_box, facings=(1,), tall=50),
    Thing("truck", landmarks.truck, size=(64, CELL), facings=(0,), tall=50),
    Thing("train-front", landmarks.train_front, size=(landmarks.CAR, CELL), facings=(0,), tall=80),
    Thing("train-car", landmarks.train_car, size=(landmarks.CAR, CELL), facings=(0,), tall=80),
    Thing("mast", landmarks.mast, facings=(0,), tall=110),
    Thing("cyclist", landmarks.cyclist, facings=(0, 2), tall=50),
    Thing("cyclist-later", landmarks.cyclist_later, facings=(0, 2), tall=50),
]
TOWN_WIDTH = 1024  # Of their picture, in units.


def paint_thing(thing, facing, scale):
    """Its picture, its faces, and where its corner and its smoke go from the middle of its first cell."""
    w, d = thing.size
    turns = (facing - 1) % 4 if facing is not None else 0
    reach = w + d
    left_top = (-reach, -thing.tall)
    p = Painter(2 * reach * scale, (reach + thing.tall + 8) * scale, scale, left_top)
    # Turned clockwise, and back to where its smallest x and y are 0.
    p.begin([(0, 0), (d, 0), (w, d), (0, w)][turns], 90 * turns)
    vent = None
    if thing.vent:
        x, y, z = p.world(thing.vent)
        vent = (round(x - y), round((x + y) / 2 - z) - CELL // 2)
    (thing.model if scale == FULL else thing.small)(Materials(p))
    color, there = looks.painted(p) * looks.DUSK ** ~p.glow[..., None], p.depth > -1e8
    rows, columns = np.flatnonzero(there.any(1)), np.flatnonzero(there.any(0))
    if rows[0] == 0 or columns[0] == 0 or rows[-1] == p.h - 1 or columns[-1] == p.w - 1:
        sys.exit(f"{thing.name} doesn't fit: give it a larger `tall`")
    # Whole units, so that the two sets cover the same spots.
    low = [int(a[0] // scale - thing.margin) * scale for a in (rows, columns)]
    high = [int(a[-1] // scale + 1 + thing.margin) * scale for a in (rows, columns)]
    cut = (slice(max(0, low[0]), high[0]), slice(max(0, low[1]), high[1]))
    alpha = np.where(there, np.where(p.glow, GLOW, 255), 0)
    place = (left_top[0] + cut[1].start // scale, left_top[1] + cut[0].start // scale - CELL // 2)
    return _pixels(color, alpha)[cut], _pixels((p.normal + 1) / 2, there * 255)[cut], place, vent


def paint_town(scale):
    """One picture of everything in TOWN, its faces, and by name where each is in it, its size, where
    its corner goes and how far it reaches along the two slants (see _slants), all in units."""
    todo = [(thing, facing, scale) for thing in TOWN for facing in thing.facings or (None,)]
    with multiprocessing.Pool(max(1, multiprocessing.cpu_count() - 1)) as pool:
        painted = pool.starmap(paint_thing, todo, 1)
    made = {thing.name if facing is None else f"{thing.name}-{facing}": of[:3] for (thing, facing, _), of in zip(todo, painted)}
    x, y, tall, places = 0, 0, 0, {}
    for name in sorted(made, key=lambda name: (-made[name][0].shape[0], name)):
        h, w = (n // scale for n in made[name][0].shape[:2])
        if x + w > TOWN_WIDTH:
            x, y, tall = 0, y + tall, 0
        tall = max(tall, h)
        places[name] = [x, y, w, h, *made[name][2], *_slants(made[name][0], scale)]
        x += w
    sheet = np.zeros(((y + tall) * scale, TOWN_WIDTH * scale, 4), np.uint8)
    all_faces = sheet.copy()
    for name, (x, y, w, h, *_) in places.items():
        at = slice(y * scale, (y + h) * scale), slice(x * scale, (x + w) * scale)
        sheet[at], all_faces[at] = made[name][:2]
    return sheet, all_faces, {name: places[name] for name in made}


def _slants(picture, scale):
    """The least and the most of y + x / 2 and of y - x / 2 where there is anything. What stands on the map
    fills a diamond more than a rectangle, and the game needn't draw the empty corners."""
    rows, columns = np.nonzero(picture[..., 3])
    found = []
    for way in (0.5, -0.5):
        corners = [(rows + r) + way * (columns + c) for r in (0, 1) for c in (0, 1)]
        found += [int(np.floor(min(a.min() for a in corners) / scale)), int(np.ceil(max(a.max() for a in corners) / scale))]
    return found


def paint_sheet(tiles, columns, m):
    h, w = tiles[0].h, tiles[0].w
    rows = -(-len(tiles) // columns)
    out = np.zeros((rows * h, columns * w, 4), np.uint8)
    faces = out.copy()
    for i, tile in enumerate(tiles):
        at = (slice(i // columns * h, (i // columns + 1) * h), slice(i % columns * w, (i % columns + 1) * w))
        alpha = tile.keep.reshape(h, w) * 255
        out[at] = _pixels(tile.color().reshape(h, w, 3) * looks.DUSK, alpha)
        faces[at] = _pixels((tile.normal.reshape(h, w, 3) + 1) / 2, alpha)
    return out, faces


def _pixels(color, alpha):
    pixels = np.dstack([np.clip(color * 255 + 0.5, 0, 255), alpha]).astype(np.uint8)
    pixels[pixels[..., 3] == 0] = 0
    return pixels


def _on_diamond(tiles):
    for tile in tiles:
        tile.keep = tile.keep & (tile.inside_x >= 0) & (tile.inside_x < CELL) & (tile.inside_y >= 0) & (tile.inside_y < CELL)
    return tiles


def paint_all(scale, slots):
    """Pictures by name, the places of those that stand and of their smoke, and where the visitors and
    the things around the lot are in theirs."""
    m = Materials(Painter(1, 1, scale, (0, 0)))
    made = {
        "ground": paint_sheet(ground.tiles(m) + ground.grass_edges(m), ground.COLUMNS, m),
        "path": paint_sheet(_on_diamond(ground.path_tiles(m)), 4, m),
    }
    places, vents = {}, {}
    for thing in THINGS:
        for facing in thing.facings or (None,):
            name = thing.name if facing is None else f"{thing.name}-{facing}"
            picture, faces, places[name], vent = paint_thing(thing, facing, scale)
            made[name] = picture, faces
            if vent:
                vents[name] = vent
    for name in visitors.HELD:
        color, there, normal, place = visitors.paint_held(name, scale)
        made[f"held-{name}"] = _pixels(color, there * 255), _pixels((normal + 1) / 2, there * 255)
        places[f"held-{name}"] = place
    sheet, faces, people = visitors.pack(visitors.paint_all(slots, scale))
    made["people"] = sheet, faces
    *made["town"], town = paint_town(scale)
    return made, places, vents, people, town


def write_places(places, vents, towns):
    """`places` and `towns` by set."""
    lines = ["class_name ArtPlaces", "extends RefCounted", "## Made by tools/art/paint.py: don't change it here.", "",
             "## Where the top left of each picture goes, in units from the middle of the thing's first cell."]
    for name, of in (places | {"VENTS": vents}).items():
        if name == "VENTS":
            lines += ["## Where smoke leaves it, counted in the same way."]
        lines += [f"const {name}: Dictionary[String, Vector2] = {{"]
        lines += [f'\t"{key}": Vector2({x}, {y}),' for key, (x, y) in of.items()] + ["}"]
    lines += ["## What town.png holds: left, top, width and height in it, where the top left goes, and the",
              "## least and the most of y + x / 2 and of y - x / 2 that it fills. All in units."]
    for name, of in towns.items():
        lines += [f"const TOWN_{name}: Dictionary[String, Array] = {{"] + [f'\t"{key}": {value},' for key, value in of.items()] + ["}"]
    return "\n".join(lines) + "\n"


def write_people(slots, sets):
    lines = ["class_name ArtPeople", "extends RefCounted", "## Made by tools/art/paint.py: don't change it here.", "",
             "## What the pixels of people.png mean. Red is slot * STEP + how light it is, from 0 to TONES - 1.",
             f"const STEP := {visitors.STEP_BITS}", f"const TONES := {visitors.TONES}",
             "## The first are named for what PersonLook gives a colour. The others are the same for everyone.",
             "const SLOTS: Array[String] = [" + ", ".join(f'"{code}"' for code in slots.slots) + "]",
             "## By body/side/pose/arm or head/side, in pixels: left, top, width and height in people.png, where the top",
             "## left goes from the feet or from the middle of the head, and for a body where its head and its hand are."]
    for name, of in sets.items():
        lines += [f"const {name}: Dictionary[String, Array] = {{"] + [f'\t"{key}": {value},' for key, value in of.items()] + ["}"]
    return "\n".join(lines) + "\n"


def save(pixels, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(pixels).save(path, optimize=True)
    settings = path.with_name(path.name + ".import")
    if not settings.exists():
        # As an Image, which the game can look at without asking the graphics card for it
        # back. Godot fills in the rest the first time.
        settings.write_text('[remap]\n\nimporter="image"\n')


def main():
    options = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    options.add_argument("--check", action="store_true")
    options.add_argument("--faces", type=pathlib.Path)
    options.add_argument("--sheet", type=pathlib.Path)
    options = options.parse_args()
    pictures, faces, places, people, towns, slots = {}, {}, {}, {}, {}, visitors.Slots()
    for scale, folder, name in ((FULL, "", "FULL"), (SMALL, "small/", "SMALL")):
        made, places[name], vents, people[name], towns[name] = paint_all(scale, slots)
        for key, (picture, facing) in made.items():
            pictures[f"{folder}{key}.png"], faces[f"{folder}{key}.png"] = picture, facing
    code = {PLACES: write_places(places, vents, towns), PEOPLE: write_people(slots, people)}
    if options.faces:
        for name, pixels in faces.items():
            (options.faces / name).parent.mkdir(parents=True, exist_ok=True)
            Image.fromarray(pixels).save(options.faces / name)
    if options.sheet:
        _sheet(pictures).save(options.sheet)
    there = {str(f.relative_to(ART)) for f in ART.rglob("*.png")}
    if options.check:
        old = [name for name, pixels in pictures.items() if name not in there
               or not np.array_equal(np.asarray(Image.open(ART / name)), pixels)]
        old += sorted(there - set(pictures)) + [file.name for file, text in code.items() if not file.exists() or file.read_text() != text]
        sys.exit("not what the tool makes: " + ", ".join(old) if old else None)
    for name in there - set(pictures):
        (ART / name).unlink()
        (ART / (name + ".import")).unlink(missing_ok=True)
    for name, pixels in pictures.items():
        save(pixels, ART / name)
    for file, text in code.items():
        file.write_text(text)
    print(f"{len(pictures)} pictures in {ART}")


def _sheet(pictures):
    """Everything that stands, full size above half size, at 4x and 8x."""
    rows = []
    for small in (False, True):
        row = [Image.fromarray(a) for name, a in pictures.items() if name.startswith("small/") == small and not any(flat in name for flat in ("ground", "path", "people", "town"))]
        rows.append([a.resize((a.width * (8 if small else 4), a.height * (8 if small else 4)), Image.NEAREST) for a in row])
    sheet = Image.new("RGB", (max(sum(a.width + 10 for a in r) for r in rows), sum(max(a.height for a in r) + 10 for r in rows)), (90, 75, 85))
    y = 0
    for row in rows:
        x = 0
        for a in row:
            sheet.paste(a, (x, y), a)
            x += a.width + 10
        y += max(a.height for a in row) + 10
    return sheet


if __name__ == "__main__":
    main()
