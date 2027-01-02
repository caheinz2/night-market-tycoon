"""Draws the trial's pictures.

python3 draw.py <folder with light.png from today.gd> <folder for the pictures> [version]... [WIDTHxHEIGHT]

1 is 64x32 tiles, 2 is 128x64, 3 is 128x64 lit by its lamps in a small palette, and 3b is 3
with lamplight that reaches further, and 3c is 3b with any colour it likes. "half" after a number draws it with half as many pixels
to a tile, for small windows and for zooming out. An art pixel covers 2x2 window pixels in
version 1, except in a window of 1280x720, and one window pixel in the others.
"""
import re
import sys
import time
import numpy as np
import corner
import looks
from painter import Painter

SKY = np.array([0.577778, 0.553333, 0.786667])  # 19:40, as today.gd prints it.
LOOK_AT = (96.0, 84.0 + 16.0)  # As in today.gd, from the corner of the lot instead of its first cell's middle.


COLORS = 256  # In version 3: as many as the sprite games of the nineties had.


def draw(version, light_path, size, pixel):
    scale = 1 if version == "1" or version.endswith("half") else 2
    lamplit = version[0] == "3"
    w, h = size[0] // pixel, size[1] // pixel
    p = Painter(w, h, scale, (LOOK_AT[0] - w / 2 / scale, LOOK_AT[1] - h / 2 / scale))
    corner.build(p)
    if lamplit:
        image = looks.lamp_light(p, SKY, light_path, corner.LAMPS, 0.9 if version[1:2] in ("b", "c") else 1.5)
    else:
        image = looks.game_light(p, SKY, light_path)
    bands = 14 if lamplit else 0
    image = looks.air(image, p, corner.LAMPS[0][:3], 30, (1.0, 0.66, 0.28), 0.38, bands)
    for lamp in corner.LAMPS[1:]:
        image = looks.air(image, p, lamp[:3], 17, (1.0, 0.72, 0.36), 0.26, bands)
    image = looks.smoke(image, p, (2 * 32 + 12, 3 * 32 + 1, 66), (0.62, 0.58, 0.66), 2, 0.4)
    image = looks.smoke(image, p, (7 * 32 + 51, 3 * 32 + 5, 84), (0.74, 0.74, 0.84), 5)
    return looks.to_palette(image, COLORS) if lamplit and version[1:2] != "c" else image


def main():
    source, out = sys.argv[1:3]
    rest = sys.argv[3:]
    sizes = [a for a in rest if re.fullmatch(r"\d+x\d+", a)]
    size = tuple(int(n) for n in sizes[0].split("x")) if sizes else (1920, 1080)
    versions = [a for a in rest if a not in sizes] or ["1", "2", "3", "3b", "3c"]
    for version in versions:
        started = time.time()
        pixel = 2 if version == "1" and size[0] > 1280 else 1
        image = draw(version, source + "/light.png", size, pixel)
        name = "%s/%s%s.png" % (out, version, "-" + sizes[0] if sizes else "")
        looks.save(image, name, pixel)
        print(name, "%.0f s" % (time.time() - started))


if __name__ == "__main__":
    main()
