"""Paints single things as the game would use them, to measure what they cost there.

python3 sprites.py <folder>

Each is saved with its colours before any evening light, and with the way each pixel faces.
"""
import sys
import numpy as np
from PIL import Image
import corner
import looks
from materials import Materials
from painter import Painter, FIXED
from people import person


def paint(name, folder, scale, size, left_top, add):
    p = Painter(size[0] * scale, size[1] * scale, scale, left_top)
    add(Materials(p))
    drawn = p.tone < FIXED / 2
    tone = np.where(drawn, p.tone - FIXED, p.tone - looks.creases(p) * 2.4)
    color = looks.indexed(p, tone) * np.where(p.glow[..., None], 1, looks.DUSK)
    there = p.depth > -1e8
    alpha = np.where(there, np.where(p.glow, 254, 255), 0)
    pixels = np.dstack([np.clip(color * 255, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(pixels).save(f"{folder}/{name}-{scale}.png")
    way = np.dstack([(p.normal + 1) * 127.5, np.where(there, 255, 0)]).astype(np.uint8)
    Image.fromarray(way).save(f"{folder}/{name}-{scale}-faces.png")


def main():
    folder = sys.argv[1]
    for scale in (1, 2):
        paint("yakitori", folder, scale, (112, 128), (-44, -76), lambda m: corner.yakitori(m, (0, 0)))
        paint("ramen", folder, scale, (112, 144), (-44, -92), lambda m: corner.ramen(m, (0, 0)))
        paint("lantern", folder, scale, (40, 88), (-20, -56), lambda m: corner.lantern(m, (0, 0)))
        for i, cloth in enumerate(("e6dcc8", "35559c", "5d7280", "e889a0")):
            paint(f"person{i}", folder, scale, (24, 40), (-12, -34),
                  lambda m: person(m, (0, 0), (1, 0), "yukata", cloth, pattern=("flowers", "b83a5a"), style="bun", look=30))


if __name__ == "__main__":
    main()
