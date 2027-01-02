"""What stands between the homes, and the station. Fronts are at the largest y, as everywhere."""
import numpy as np
from homes import (BACK, DIM, FRONT, LEFT, RIGHT, TIMBER, boards, body, gable_end, gable_roof, hang, lattice,
                   panel, paper, pot, rod, roofing, shutters, sill)
from painter import TOWARD, Paint, dice, noise, turn

IRON, CONCRETE = "4a4a56", "84808a"


def foliage(m, at, radii, code, seed=0, leaf=2.2, flowers=None):
    """A clump of leaves: lighter and darker tufts, and a ragged edge. `flowers` are heads among them."""
    ramp, size = m.ramp(code, 0.8), leaf if m.fine else leaf * 1.4
    bloom = m.ramp(flowers, 0.8) if flowers else ramp
    def look(q, n, o):
        seen = o @ m.p.base.T  # As on screen, so that tufts look the same from every side.
        a, b = (seen[:, 0] - seen[:, 1]) / size, (seen[:, 2] - (seen[:, 0] + seen[:, 1]) / 2) / size * 1.3
        a = a + (noise(a, b, seed + 3) - 0.5) * 1.6
        row = np.floor(b + noise(a * 0.8, b, seed + 4) * 1.5)
        tuft = dice(np.floor(a + 0.5 * np.mod(row, 2)), row, seed=seed)
        value = (tuft - 0.5) * 2.6 + (noise(a / 3, b / 3, seed + 1) - 0.5) * 2.0 - 0.5
        rim = n @ (m.p.base.T @ TOWARD) / np.sqrt(3)
        open_ = (tuft > 0.72) & (rim > 0.35)
        return Paint(np.where(open_ & (flowers is not None), bloom, ramp), value, keep=rim > 0.06 + 0.46 * dice(np.floor(a * 1.3), np.floor(b * 1.3), seed=seed + 2))
    m.p.ball(at, radii, look)


# Plants

def tree(m):
    """A persimmon tree."""
    wood = m.plain("5d4a3f", 0.1)
    m.p.cone((16, 16, 0), (16.5, 15, 24), 2.2, 1.5, wood)
    m.p.cone((16.5, 15, 20), (9, 18, 34), 1.2, 0.8, wood)
    m.p.cone((16.5, 15, 20), (23, 13, 36), 1.2, 0.8, wood)
    for i, (x, y, z, r) in enumerate(((16, 15, 42, 11), (8, 18, 37, 8.5), (24, 13, 38, 9), (18, 23, 36, 8), (15, 9, 47, 8), (20, 17, 52, 7))):
        foliage(m, (x, y, z), (r, r, r * 0.82), "45653c" if i % 2 else "507343", i)


def big_tree(m):
    """An old zelkova, 2x2 cells, that was there before the houses."""
    wood = m.plain("5a4a44", 0.1)
    m.p.cone((32, 32, 0), (32, 32, 34), 4.6, 3.0, wood)
    for x, y, z in ((16, 30, 62), (46, 24, 64), (34, 48, 60), (30, 16, 66)):
        m.p.cone((32, 32, 30), (x, y, z), 2.4, 1.0, wood)
    spots = ((32, 32, 88, 18), (16, 32, 68, 15), (47, 25, 72, 16), (34, 49, 66, 15), (29, 14, 72, 15), (46, 42, 60, 12), (20, 46, 60, 12), (40, 34, 99, 11), (22, 24, 84, 13))
    for i, (x, y, z, r) in enumerate(spots):
        foliage(m, (x, y, z), (r, r, r * 0.74), ["3f5f3a", "4a6b3f", "3b5638"][i % 3], i, 2.6)


def pine(m):
    """A garden pine, clipped into clouds."""
    wood = m.plain("5b4538", 0.2)
    points = ((16, 16, 0), (18.5, 15, 13), (14, 17, 26), (17, 15.5, 38), (16, 16, 46))
    for a, b, r in zip(points, points[1:], (2.0, 1.7, 1.3, 1.0)):
        m.p.cone(a, b, r, r * 0.8, wood)
    for i, (x, y, z, r) in enumerate(((25, 14, 21, 7), (7, 18, 28, 7.5), (19, 24, 33, 6.5), (23, 10, 39, 6.5), (11, 15, 43, 6), (17, 16, 50, 6.5))):
        m.p.cone((16, 16, z - 3), (x, y, z - 1), 0.8, 0.6, wood)
        foliage(m, (x, y, z), (r, r, r * 0.45), "38604a" if i % 2 else "416b50", i, 1.7)


def bush(m):
    """Hydrangeas."""
    for i, (x, y, r) in enumerate(((11, 14, 7.5), (21, 12, 8), (17, 21, 7.5))):
        foliage(m, (x, y, r * 0.75), (r, r, r * 0.9), "466b40", i, 2.4, ["6f78b8", "8a6aa8", "7d8cc0"][i])


def reeds(m):
    """Tall grass where nobody weeds, in tussocks."""
    rng = np.random.default_rng(4)
    for x, y, high in ((10, 12, 9), (20, 10, 7), (15, 20, 10), (24, 20, 7), (8, 22, 6)):
        foliage(m, (x, y, 1.5), (4, 4, 3), "5d7343", int(x), 1.8)
        for _ in range(11 if m.fine else 5):
            a, out = rng.uniform(0, 6.28), rng.uniform(1, 5)
            m.p.cone((x + np.cos(a) * 1.5, y + np.sin(a) * 1.5, 0), (x + np.cos(a) * out, y + np.sin(a) * out, high * rng.uniform(0.7, 1.2)),
                     0.6 if m.fine else 0.9, 0.3, m.plain(["7f8f58", "6a8050", "8f9160"][rng.integers(3)], rng.uniform(0, 1.2)))


def beds(m):
    """Two rows of leeks and greens. Cells of it run on into each other."""
    for i, y in enumerate((8, 24)):
        m.p.box((0, y - 5, 0), (32, 10, 2), m.plaster("5d4a3e"))
        step = 4 if m.fine else 6.4
        for j, x in enumerate(np.arange(step / 2, 32, step)):
            if i == 0:
                for lean in (-1.6, 0, 1.6) if m.fine else (0,):
                    m.p.cone((x, y, 2), (x + lean, y + lean * 0.4, 11), 0.6 if m.fine else 1.2, 0.3 if m.fine else 0.8, m.plain("688a58", [0.3, -0.4, 0.8][j % 3]))
            else:
                m.p.ball((x, y, 3), (1.9, 2.6, 2.0) if m.fine else (2.8, 3.2, 2.4), m.plain("6c8d4e", [0.0, 0.7, -0.5][j % 3]))


# Around the gardens. Each is one cell long and stands along the cell's front.

def hedge(m):
    def look(q, n, o):
        size = 2.0 if m.fine else 3.0
        a, b = (q[:, 0] - q[:, 1]) / size, (q[:, 2] - (q[:, 0] + q[:, 1]) / 2) / size
        tuft = dice(np.floor(a + 0.5 * np.mod(np.floor(b), 2)), np.floor(b), seed=3)
        keep = (q[:, 2] < 12.5 + 3 * noise(q[:, 0] / 4, q[:, 1] / 4, 5, 8))
        return Paint(m.ramp("43623a"), (tuft - 0.5) * 2.2 - 0.3, keep=keep)
    m.p.box((0, 23.5, 0), (32, 7, 12), look)
    for i, x in enumerate((4, 12, 20, 28)):
        foliage(m, (x, 27, 11.5), (5, 4, 3.5), "486a3d", i, 1.8)


def board_fence(m):
    """Boards gone grey, under a narrow cap."""
    m.p.box((0, 27.5, 1), (32, 1.2, 18), boards(m, "665148", 2, 4.0, 0.0, nails=m.fine))
    for z in (4, 14):
        m.p.box((0, 26.4, z), (32, 1.2, 1.6), m.plain(TIMBER, 0.3))
    m.p.box((0, 26.6, 19), (32, 3, 1.2), m.plain("6d5a50", 0.5))
    for x in (0, 15):
        m.p.box((x, 26, 0), (2, 2, 20), m.plain(TIMBER, 0.5))


def laundry(m):
    """2x1 cells: a pole between two posts, with the washing nobody took in yet."""
    for x in (5, 58):
        m.p.box((x, 15, 0), (1.6, 1.6, 30), m.plain(TIMBER, 0.6))
        m.p.box((x - 0.4, 12.5, 27), (2.4, 6.6, 1.4), m.plain(TIMBER, 0.8))
    rod(m, (1, 15.5, 29), (63, 15.5, 29), 0.6 if m.fine else 0.8, "a89562", 0.3)
    hang(m, (8, 15.5, 28.6), ("yukata", "shirt", "red", "trousers", "towel"))


def pots(m):
    """Morning glories and other plants in pots, on a plank."""
    m.p.box((3, 7, 0), (26, 7, 3), boards(m, "75604e", 0, 3.5))
    with m.p.within():
        m.p.begin((0, 0, 3))
        for i, x in enumerate((7, 16, 25)):
            pot(m, x, 10.5, 1.05, flowers=["6a6fd0", None, "b0588e"][i], seed=i + 20)
    for i, (x, y) in enumerate(((9, 20), (18, 21), (25, 19))):
        pot(m, x, y, 0.95, "6b8a4a" if i == 1 else "4f7746", seed=i + 30)


def pump(m):
    """A hand pump over a stone trough, with a bucket."""
    m.p.box((8, 8, 0), (17, 15, 5), m.plaster(CONCRETE))
    m.p.box((10, 11.5, 4.6), (13, 10, 0.8), m.plain("3f4a66", 0.4))
    m.p.cone((16, 9.5, 4), (16, 9.5, 19), 1.8, 1.8, m.plain("45605a", 0.3))
    m.p.cone((16, 9.5, 15), (16, 16, 13.5), 0.9, 0.9, m.plain("45605a", 0.5))
    rod(m, (16, 9.5, 20), (24, 8, 16), 0.7, IRON, 0.8)
    _bucket(m, 26, 20)


def _bucket(m, x, y):
    m.p.cone((x, y, 0), (x, y, 6), 2.8, 3.4, m.wood("8f7150", 2, 2.0) if m.fine else m.plain("8f7150"))
    m.p.cone((x, y, 5.7), (x, y, 6.1), 2.7, 2.7, m.plain("3f4a66", 0.3))
    if m.fine:
        m.p.cone((x, y, 2), (x, y, 2.9), 3.15, 3.3, m.plain(IRON, 0.5))


# Along the lanes

def pole(m):
    """A wooden one, for wires that run along x."""
    _pole(m)


def lamp_pole(m):
    """The same with a street lamp on it, which hangs over its front."""
    _pole(m)
    rod(m, (16, 16, 64), (16, 27, 67), 0.6 if m.fine else 0.8, IRON, 0.5)
    m.p.ball((16, 27, 61.6), (2.2, 2.2, 2.4), m.plain("f4cf86", 0.5, glow=True))
    m.p.cone((16, 27, 64.6), (16, 27, 67.2), 3.6, 1.2, m.plain("5c7a72", 0.2))


def _pole(m):
    wood = m.ramp("5f4f48")
    grain = lambda q, n, o: Paint(wood, (noise((n[:, 0] - n[:, 1]) * 4, q[:, 2] / 14, 3) - 0.5) * 2.2)
    m.p.cone((16, 16, 0), (16, 16, 104), 1.9, 1.4, grain)
    m.p.cone((16, 16, 0), (16, 16, 9), 2.2, 2.1, m.plain("37303a", 0.5))
    for z, half in ((97, 9), (89, 7)):
        m.p.box((15.2, 16 - half, z), (1.6, half * 2, 1.8), m.plain("5f4f48", 0.5))
        for y in (16 - half + 1.2, 16 + half - 1.2):
            m.p.cone((16, y, z + 1.8), (16, y, z + 4.2), 0.8, 0.6, m.plain("c4c4cc", 0.2))
    if m.fine:  # To climb it.
        for i in range(6):
            y = 2.6 if i % 2 else -2.6
            rod(m, (16, 16, 26 + i * 9), (16, 16 + y, 26 + i * 9), 0.35, IRON, 0.5)


def bicycle(m):
    """A heavy one with a carrier, leaning on its stand, along x."""
    black, thick = "3b3a48", 0.55 if m.fine else 0.9
    for at in (8, 23):
        m.p.cone((at, 15.7, 5.2), (at, 16.3, 5.2), 5.2, 5.2, lambda q, n, o, at=at: _wheel(m, q, at))
    for a, b in (((8, 16, 5.2), (11.5, 16, 12)), ((11.5, 16, 12), (20.5, 16, 11.5)), ((11, 16, 11), (14.5, 16, 5)), ((14.5, 16, 5), (20.5, 16, 11.5)),
                 ((23, 16, 5.2), (20.3, 16, 14.5)), ((8, 16, 5.2), (14.5, 16, 5))):
        rod(m, a, b, thick, black, 0.7)
    m.p.box((9.6, 14.8, 12.6), (4, 2.4, 1.5), m.plain("5a3c30", 0.3))
    rod(m, (19.6, 12.8, 15.2), (19.6, 19.2, 15.2), thick, "9a9aa8", 0.5)
    m.p.box((3.5, 14.4, 11), (6, 3.2, 0.9), m.plain(black, 0.9))
    m.p.ball((22.2, 16, 12.4), 1.1, m.plain("9a9aa8", 0.8))


def _wheel(m, q, at):
    a, b = q[:, 0] - at, q[:, 2] - 5.2
    away = np.hypot(a, b)
    spoke = np.mod(np.arctan2(b, a) / np.pi * 5, 1) < 0.16
    return Paint(m.ramp("50505e"), np.where(away > 4.2, -0.3, 1.0), keep=(away > (4.1 if m.fine else 3.7)) | (away < 0.9) | (spoke & m.fine))


def bucket(m):
    """A bucket, and a tub with a washboard in it."""
    _bucket(m, 9, 19)
    m.p.cone((20, 14, 0), (20, 14, 5), 5.6, 6.4, m.wood("8a6e50", 2, 2.4) if m.fine else m.plain("8a6e50"))
    m.p.cone((20, 14, 4.7), (20, 14, 5.1), 5.6, 5.6, m.plain("3f4a66", 0.2))
    m.p.box((17, 10, 3), (6, 1, 10), m.wood("a5835c", 2 if not m.fine else 0, 1.6), tilt=turn(18, 0))


def dustbin(m):
    """A box of tarred boards with a sloping lid, as stood in front of every few houses."""
    m.p.box((7, 11, 0), (18, 11, 11), boards(m, "514038", 0, 3.6))
    m.p.box((6, 10, 11.4), (20, 13, 1.3), m.plain("6a5548", 0.3), tilt=turn(-10, 0))
    for x in (7, 23.4):
        m.p.box((x, 21.6, 0), (1.6, 1, 11), m.plain(TIMBER, 0.4))


def pipes(m):
    """2x2 cells. Concrete pipes left on an empty plot, which children play in."""
    for y, z in ((16, 9), (35.5, 9), (25.7, 26)):
        m.p.cone((5, y, z), (59, y, z), 9.5, 9.5, _concrete(m, y))
        for x in (4.8, 59.1):
            m.p.cone((x, y, z), (x + 0.2, y, z), 7.4, 7.4, m.plain("262130", 0.0))
    for x in (12, 48):
        for y in (4.5, 46):
            m.p.box((x, y, 0), (4, 2.5, 3), m.plain(TIMBER, 0.5))


def _concrete(m, seed):
    def look(q, n, o):
        stain = noise(q[:, 0] / 6, n[:, 1] * 3, int(seed))
        return Paint(m.ramp("716d74"), (stain - 0.5) * 1.5 - 1.3 * (np.mod(q[:, 0] - 5, 27) < m.px))
    return look


def crates(m):
    """Empty boxes and a barrel."""
    for i, (x, y, z) in enumerate(((4, 5, 0), (4, 5, 8), (17, 4, 0))):
        m.p.box((x, y, z), (12, 11, 7.6), boards(m, ["8b6e4c", "7d6248", "94754f"][i], 0, 2.5, seed=i, nails=m.fine))
    m.p.cone((22, 22, 0), (22, 22, 6), 4.6, 5.4, m.plain("75583f", 0.0))
    m.p.cone((22, 22, 6), (22, 22, 12), 5.4, 4.6, m.plain("75583f", 0.3))
    m.p.cone((22, 22, 5), (22, 22, 7), 5.6, 5.6, m.plain(IRON, 0.5))


# The railway

def station(m):
    """7x2 cells. Small and wooden, with a porch over its wide door, lit ticket windows and a clock."""
    p, slate = m.p, "525a68"
    p.box((4, 6, 0), (216, 50, 3), m.plaster(CONCRETE))
    body(m, (6, 8, 3), (212, 44, 33), "77583f", "c6b997", 17, (36, 66, 80, 142, 156, 186), (28,))
    for x, look in ((12, "paper"), (40, "paper"), (160, "lattice"), (190, "shut")):
        made = {"paper": paper(m, 22, 14, 3, 4), "lattice": lattice(m, 22, 14, 3, 0.0), "shut": shutters(m, 22, 3, 4)}[look]
        panel(m, FRONT, 52, x, 10, 22, 14, made)
        sill(m, FRONT, 52, x, 10, 22)
    panel(m, FRONT, 52, 84, 3, 56, 23, _hall(m, 56, 23))
    for side, wall in ((RIGHT, 218), (LEFT, 6)):
        panel(m, side, wall, 20, 11, 18, 13, paper(m, 18, 13, 3, 4, light=DIM))
    for x in (20, 60, 120, 170):
        panel(m, BACK, 8, x, 9, 24, 15, paper(m, 24, 15, 3, 4, light=DIM))
    for x in (42, 182):  # Benches for those who wait.
        p.box((x - 10, 54, 7), (24, 5, 1.2), boards(m, "8a6a4a", 0, 2.5))
        for a in (x - 8, x + 11):
            p.box((a, 54.6, 0), (1.4, 4, 7), m.plain(TIMBER, 0.4))
    gable_roof(m, (-2, -1, 36), (228, 62, 24), slate, "tile", boards(m, "6a5140", 1, 3.4), seed=21)
    _porch(m, slate)


def _hall(m, wide, tall):
    """The open door of a lit hall, with a ticket barrier inside."""
    lit, frame, dark = m.ramp("f2bf68", 1.0, True), m.ramp(TIMBER), m.ramp("8a5a34", 1.0, True)
    def look(a, z):
        post = (a < 1.4) | (a > wide - 1.4) | (np.abs(a - wide * 0.27) < 0.8) | (np.abs(a - wide * 0.73) < 0.8) | (z > tall - 1.4)
        above = (z > tall - 6.5) & ((np.mod(a, 4.6 if m.fine else 7) < (0.6 if m.fine else 1.0)) | (z < tall - 5.9 + 0.4 * (not m.fine)))
        solid = post | above
        rail = (z < 9) & ((np.abs(z - 8) < 0.7) | (np.mod(a, 7) < 1.3)) & (np.abs(a - wide / 2) > 4)
        value = 1.0 - np.hypot((a - wide / 2) / wide * 1.6, (z - tall * 0.7) / tall) * 2.6
        return Paint(np.where(solid, frame, np.where(rail, dark, lit)), np.where(solid, 0.4, np.where(rail, -0.6, value)), glow=~solid)
    return look


def _porch(m, slate):
    """A gable of its own that faces the front, with a clock in it."""
    p = m.p
    for x in (82, 139):
        p.box((x, 65, 0), (3, 3, 28), m.plain(TIMBER, 0.5))
        p.box((x - 1, 64, 0), (5, 5, 2.6), m.plaster(CONCRETE))
    p.box((80, 52, 27.5), (64, 17, 2.5), m.plain(TIMBER, 0.5))
    with p.within():  # Turned, as its ridge runs toward the front.
        p.begin((76, 24), yaw=90, pivot=(0, 0))
        wall = m.plaster("b9ab8a", 30)
        # Its own x points to the front now, and its y to the left.
        p.prism((0, -72, 29), (46, 72, 22), roofing(m, slate, "tile", gable_end(m, wall, -36, 36, 29, 22), 23))
        p.box((0, -38, 50), (47, 4, 2.6), m.plain(slate, 0.8))
        p.box((45, -39.5, 48.5), (2.4, 7, 6.5), m.plain(slate, 0.8))
        p.cone((45.9, -36, 39), (46.9, -36, 39), 5.2, 5.2, _clock(m))
    p.ball((112, 67, 22.4), (2.1, 2.1, 2.3), m.plain("f6d48c", 0.7, glow=True))
    p.cone((112, 67, 25.6), (112, 67, 28), 3.6, 1.0, m.plain("5c7a72", 0.3))


def _clock(m):
    face, rim, hand = m.ramp("efe0b4", 0.8, True), m.ramp("4a4048"), m.ramp("2c2630")
    def look(q, n, o):
        a, b = -(q[:, 1] + 36), q[:, 2] - 39
        away = np.hypot(a, b)
        hands = ((np.abs(a) < 0.5) & (b > -0.5) & (b < 3.6)) | ((np.abs(b) < 0.5) & (a > -0.5) & (a < 2.6)) if m.fine else ((np.abs(a) < 0.55) & (b > -0.5) & (b < 3.4))
        edge = away > 4.2
        return Paint(np.where(edge, rim, np.where(hands, hand, face)), np.where(edge, 0.2, 0.2), glow=~edge & ~hands)
    return look


def _platform(m):
    p = m.p
    def top(q, n, o):
        slab = np.minimum(np.mod(q[:, 0], 32), np.mod(q[:, 1], 14)) < m.px
        line = np.abs(q[:, 1] - 4.5) < 0.8  # The edge people stay behind, on the side of the rails.
        value = np.where(n[:, 2] > 0.5, np.where(slab, -1.4, (dice(np.floor(q[:, 0] / 32), np.floor(q[:, 1] / 14), seed=2) - 0.5) * 0.8), -0.3 - 1.0 * (np.mod(q[:, 2], 5) < m.px))
        return Paint(np.where(line & (n[:, 2] > 0.5), m.ramp("a9a5a0"), m.ramp(CONCRETE)), value)
    p.box((0, 0, 0), (64, 28, 10), top)
    p.box((0, -0.8, 9), (64, 1.2, 1.4), m.plain("99959c", 0.5))


def platform(m):
    """2x1 cells, open to the sky, with a low fence along the back."""
    _platform(m)
    for x in (3, 19, 35, 51):
        m.p.box((x, 25.4, 10), (1.6, 1.6, 11), m.plain("6a5548", 0.4))
    for z in (13, 18.5):
        m.p.box((0, 25.7, z), (64, 1, 1.6), m.plain("7a6454", 0.3))


def platform_roof(m):
    """The same under a tin roof on wooden posts, with a lamp and a bench."""
    _platform(m)
    p = m.p
    for x in (15, 47):
        p.box((x, 14, 10), (2.4, 2.4, 33), m.plain(TIMBER, 0.6))
        p.box((x + 0.4, 3, 39.5), (1.6, 24, 1.6), m.plain(TIMBER, 0.6))
        for y in (7, 23):
            rod(m, (x + 1.2, 15, 31), (x + 1.2, y, 40), 0.7, TIMBER, 0.6)
    p.box((22, 17, 15), (20, 5, 1.2), m.plain("8a6a4a", 0.3))
    for x in (23, 39.5):
        p.box((x, 17.5, 10), (1.4, 4, 5), m.plain(TIMBER, 0.3))
    p.ball((32, 15.2, 26.5), 2.2, m.plain("f4cf86", 0.5, glow=True))
    p.cone((32, 15.2, 29), (32, 15.2, 31.6), 3.4, 1.0, m.plain("5c7a72", 0.2))
    rod(m, (32, 15.2, 31), (32, 15.2, 42), 0.4, IRON, 0.3)
    p.prism((0, -2, 41), (64, 32, 8), roofing(m, "5c6a70", "tin", m.plain(TIMBER, 0.3), 31))
    p.box((0, 12.8, 48), (64, 2.6, 1.4), m.plain("5c6a70", 0.7))


def railing(m):
    """Old sleepers and wire along the tracks, one cell long."""
    for x in (4, 20):
        m.p.box((x, 26, 0), (3, 2.4, 15), m.wood("57463e", 2, 9) if m.fine else m.plain("57463e"))
    for z in (6, 11.5):
        rod(m, (0, 27.2, z), (32, 27.2, z), 0.35 if m.fine else 0.5, "77727f", 0.2)
