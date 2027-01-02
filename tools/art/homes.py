"""The homes around the lot, with their fronts at the largest y. They are seen from all four sides.

They are meant to stay behind the market: weathered wood, dull roofs, and dimmer windows than any
lantern. The game can also show each with its windows dark, so a home needs no second model for that.
In the half-size set tiles, bars and boards are wider, as narrow ones turn into a flicker of stripes.
"""
import numpy as np
from painter import Paint, dice, noise, turn

TIMBER, STONE, PLASTER = "4f382d", "88838e", "c4b593"
LIT, DIM = "eeb45e", "b8763a"
FRONT, RIGHT, BACK, LEFT = range(4)


def rod(m, a, b, r, code, tone=0.0):
    m.p.cone(a, b, r, r, m.plain(code, tone))


def boards(m, code, long=0, width=2.6, tone=0.0, **more):
    return m.wood(code, long, width if m.fine else max(4.0, width * 2), tone, **more)


# Roofs

def roofing(m, code, kind="tile", gable=None, seed=0):
    """For slopes that fall any way: tiles in rows, or sheets of tin with rust at their joints."""
    ramp, rust, px = m.ramp(code), m.ramp("7a4a38", 0.8), m.px
    wide, tall = (4.0, 2.7) if m.fine else (5.0, 4.0)
    def look(p, n, q):
        ends = np.abs(n[:, 0]) > np.abs(n[:, 1])
        across = np.where(ends, p[:, 1], p[:, 0])
        down = -p[:, 2]
        bump = np.zeros_like(n)
        ramps = np.full(len(p), ramp)
        if kind == "tile":
            column, row = np.floor(across / wide), np.floor(down / tall)
            u, v = across / wide - column, (down / tall - row) * tall
            roll = u < 0.38
            lean = np.where(roll, (u / 0.38 - 0.5) * 1.9, (0.69 - u) * 1.1) * (1.0 if m.fine else 0.6)
            value = (dice(column, row, seed=seed) - 0.5) * 1.1 + np.where(roll, 0.5, -0.3)
            value = value + (noise(across / 13, down / 8, seed) - 0.5) * 1.2
            value = np.where(v < px, value - (1.9 if m.fine else 1.3), np.where(v > tall - px, value + 0.9, value))
        else:
            rib = 3.0 if m.fine else 6.0
            sheet, lap = np.floor(across / 18), np.floor((down + 100) / 9.5)
            u, v = np.mod(across, rib), np.mod(down + 100, 9.5)
            lean = np.sin(u / rib * 2 * np.pi) * (0.55 if m.fine else 0.4)
            value = (dice(sheet, lap, seed=seed) - 0.5) * 1.5 - 1.4 * (v < px) + (noise(across / 7, down / 4, seed) - 0.5)
            stain = noise(across / 5, down / 9, seed + 1) + 0.25 * (v < 3) + 0.2 * (dice(sheet, lap, seed=seed + 2) > 0.8)
            ramps = np.where(stain > 0.86, rust, ramps)
        bump[:, 0], bump[:, 1] = np.where(ends, 0, lean), np.where(ends, lean, 0)
        paint = Paint(ramps, value, bump)
        flat = n[:, 2] < 0.1
        if gable is not None and flat.any():
            side = gable(p, n, q)
            paint.ramp = np.where(flat, side.ramp, paint.ramp)
            paint.tone = np.where(flat, side.tone, paint.tone)
            paint.bump = bump * ~flat[:, None]
        return paint
    return look


def gable_end(m, wall, middle, half, eaves, rise):
    """The triangle under a roof with its ridge along x: its wall, with a board along both slopes."""
    edge = m.ramp(TIMBER)
    def look(q, n, o):
        paint = wall(q, n, o)
        under = rise * (1 - np.abs(q[:, 1] - middle) / half) - (q[:, 2] - eaves)
        board = under < 3.6
        paint.ramp = np.where(board, edge, paint.ramp)
        paint.tone = np.where(board, 0.4 - 1.8 * (under > 3.6 - m.px), paint.tone)
        return paint
    return look


def gable_roof(m, low, size, code, kind, wall, seed=0, ridge=True):
    """`low` and `size` include the eaves. The ridge runs along x."""
    (x, y, z), (w, d, h) = low, size
    end = gable_end(m, wall, y + d / 2, d / 2, z, h)
    m.p.prism(low, size, roofing(m, code, kind, end, seed))
    for side in (y - 0.3, y + d - 0.7):  # A board under the eaves.
        m.p.box((x, side, z - 1.4), (w, 1, 1.5), m.plain(TIMBER, 0.2))
    if kind == "tile":
        if m.fine:
            for a in np.arange(x + 1.5, x + w - 1, 4):  # Round ends along the eaves.
                for b in (y + d - 0.4, y - 0.8):
                    m.p.cone((a, b, z + 0.5), (a, b + 1.4, z + 0.5), 1.1, 1.1, m.plain(code, 1.2))
        _ridge(m, (x - 0.5, y + d / 2, z + h), w + 1, code)
    elif ridge:
        m.p.box((x - 0.5, y + d / 2 - 2, z + h - 1.3), (w + 1, 4, 1.8), m.plain(code, 0.7))


def _ridge(m, at, long, code):
    """Layers of flat tiles, a round one on top and a larger one at each end. `at` is its middle line."""
    x, y, z = at
    for i in range(3 if m.fine else 2):
        m.p.box((x, y - 2.6 + 0.4 * i, z - 1.8 + i * 1.4), (long, 5.2 - 0.8 * i, 1.4), m.plain(code, [0.1, 0.5, 0.2][i]))
    rod(m, (x, y, z + 2.2), (x + long, y, z + 2.2), 1.3, code, 0.9)
    for a in (x - 1, x + long - 1.4):
        m.p.box((a, y - 3.2, z - 3), (2.4, 6.4, 7.4), m.plain(code, 0.7))


def hip_roof(m, low, size, inset, code, kind="tile", seed=0):
    """Falls to all four sides. The ridge starts `inset` from either end."""
    (x, y, z), (w, d, h) = low, size
    cuts = []
    for axis, half, run in ((0, w / 2, inset), (1, d / 2, d / 2)):
        for side in (1, -1):
            n = np.zeros(3)
            n[axis], n[2] = side * h, run
            n /= np.hypot(h, run)
            cuts.append((n, n[axis] * side * half - n[2] * h / 2))
    m.p.box(low, size, roofing(m, code, kind, m.plain(TIMBER, 0.2), seed), cuts=cuts)
    _ridge(m, (x + inset - 1, y + d / 2, z + h), w - 2 * inset + 2, code)
    for a, b in ((x, y), (x + w, y), (x, y + d), (x + w, y + d)):  # Along the edges where slopes meet.
        top = (x + inset if a == x else x + w - inset, y + d / 2, z + h)
        m.p.cone((a, b, z + 0.8), top, 1.3, 1.5, m.plain(code, 0.9))


def lean_to(m, side, wall, along, wide, deep, high, drop, code, kind="tin", seed=0):
    """A roof that leans on a wall and falls away from it. `wall` is where the wall is, `along` where it begins."""
    axis, out = _axis(side), 1 if side in (FRONT, RIGHT) else -1
    long, angle = np.hypot(deep, drop), np.degrees(np.arctan2(drop, deep))
    low, size = np.zeros(3), np.zeros(3)
    low[axis], size[axis] = along, wide
    low[1 - axis], size[1 - axis] = wall + out * deep / 2 - long / 2, long
    low[2], size[2] = high - drop / 2 - 0.8, 1.6
    tilt = turn(-angle * out, 0) if axis == 0 else turn(angle * out, 1)
    ramp, px = m.ramp(code), m.px
    rows, every = (2.9, 4.0) if m.fine else (4.5, 5.0)
    def look(q, n, o):
        a, down = q[:, axis], o[:, 1 - axis] * out + long
        u = np.mod(a, every) / every
        bump = np.zeros_like(n)
        if kind == "tile":
            bump[:, axis] = np.where(u < 0.38, (u / 0.38 - 0.5) * 1.9, (0.69 - u) * 1.1) * (1.0 if m.fine else 0.6)
            v = np.mod(down, rows)
            value = np.where(u < 0.38, 0.5, -0.3) + dice(np.floor(a / every), np.floor(down / rows), seed=seed) - 0.5
            value = np.where(v < px, value - 1.6, value)
        else:
            bump[:, axis] = np.sin(u * 2 * np.pi) * 0.5
            value = (dice(np.floor(a / 16), seed=seed) - 0.5) * 1.4
        return Paint(ramp, value, bump)
    m.p.box(low, size, look, tilt=tilt)


# What is on the walls

def _axis(side):
    return 0 if side in (FRONT, BACK) else 1


def panel(m, side, wall, along, low, wide, tall, look, thick=0.9):
    """A flat thing on the outside of a wall. `look` gets places counted from its lower left, as
    (a, z) with a along the wall."""
    axis, start = _axis(side), wall if side in (FRONT, RIGHT) else wall - thick
    at, size = np.zeros(3), np.zeros(3)
    at[axis], at[1 - axis], at[2] = along, start, low
    size[axis], size[1 - axis], size[2] = wide, thick, tall
    m.p.box(at, size, lambda q, n, o: look(q[:, axis] - along, q[:, 2] - low))


def paper(m, wide, tall, doors, rows=4, foot=0.0, light=LIT, someone=None):
    """Paper doors or windows: a grid of thin wood with light behind it. `someone` sits inside, at (a, z)."""
    lit, frame, board = m.ramp(light, 1.0, True), m.ramp("4a3026"), m.ramp("7d5f45")
    thick, thin, columns = (0.95, 0.5, 3) if m.fine else (1.0, 1.0, 2)
    rows = rows if m.fine else max(1, rows // 2)
    def look(a, z):
        door = wide / doors
        u, high = np.mod(a, door), tall - foot
        edge = (u < thick) | (u > door - thick / 2) | (z > tall - 1.1) | (z < 1.0)
        bars = (np.mod(u - thick, (door - thick * 1.5) / columns) < thin) | (np.mod(z - foot, high / rows) < thin)
        below = z < foot
        value = 0.9 - np.hypot((a - wide * 0.45) / wide, (z - tall * 0.62) / tall) * 3.2 + (noise(a / 3, z / 3, 8) - 0.5) * 0.7
        if someone:
            x, h = someone
            body = (np.hypot(a - x, (z - h - 3.6) * 0.95) < 1.9) | (np.hypot((a - x) / 3.3, (z - h + 2.5) / 4.4) < 1)
            value = np.where(body, value - 2.2, value)
        glows = ~edge & ~bars & ~below
        return Paint(np.where(glows, lit, np.where(below & ~edge, board, frame)), np.where(glows, value, np.where(edge, 0.0, 0.7)), glow=glows)
    return look


def lattice(m, wide, tall, leaves=2, foot=5.0, light=DIM):
    """Sliding doors or windows of narrow upright bars, with a dim light behind them."""
    lit, frame, board = m.ramp(light, 1.0, True), m.ramp("4f3428"), m.ramp("73543c")
    every = 1.5 if m.fine else 3.0
    def look(a, z):
        u = np.mod(a, wide / leaves)
        edge = (u < 0.9) | (u > wide / leaves - 0.9) | (z > tall - 1.2) | (z < 0.9) | (np.abs(z - foot - 0.4) < 0.6) | ((np.abs(z - tall * 0.68) < 0.45) & m.fine)
        below = z < foot
        bar = np.mod(u - 0.9, every) < every * 0.5
        glows = ~edge & ~below & ~bar
        return Paint(np.where(glows, lit, np.where(below & ~edge, board, frame)), np.where(glows, 0.9 - np.abs(z / tall - 0.6) * 2.4, 0.3), glow=glows)
    return look


def shutters(m, wide, leaves, seed=0):
    """Rain shutters, closed for the night: plain boards."""
    wood, gap = m.ramp("675042"), m.ramp(TIMBER)
    every = 2.2 if m.fine else 4.0
    def look(a, z):
        u = np.mod(a, wide / leaves)
        line = np.mod(z, every) < m.px
        leaf = (dice(np.floor(a / wide * leaves), seed=seed) - 0.5) * 1.2
        return Paint(np.where(u < 0.8, gap, wood), np.where(u < 0.8, -1.5, leaf - 1.0 * line + (noise(a / 6, z / 1.2, seed) - 0.5)))
    return look


def sill(m, side, wall, along, low, wide, rail=0.0):
    """A ledge under a window, with a rail of thin bars."""
    axis, out = _axis(side), 1 if side in (FRONT, RIGHT) else -1
    def box(a, b, z, size):
        at, full = np.zeros(3), np.zeros(3)
        at[axis], at[1 - axis], at[2] = a, wall + (b if out > 0 else -b - size[1]), z
        full[axis], full[1 - axis], full[2] = size
        m.p.box(at, full, m.plain(TIMBER, 0.5))
    box(along - 1, 0.5, low - 1.2, (wide + 2, 2.6, 1.2))
    if rail:
        box(along - 1, 2.2, low + rail, (wide + 2, 0.9, 0.9))
        for a in np.arange(along - 1, along + wide + 1, 2.5 if m.fine else 5.0):
            box(a, 2.3, low, (0.7 if m.fine else 1.0, 0.7, rail))


def body(m, low, size, wood, plaster, split, posts=(), side_posts=(), up=False):
    """Walls: boards up to height `split`, plaster above, and the timbers between them."""
    (x, y, z), (w, d, h) = low, size
    p, post = m.p, m.plain(TIMBER, 0.3)
    if split > 0:
        p.box(low, (w, d, split), boards(m, wood, 2 if up else 0, 4.4 if up else 2.6, 0.1))
    if split < h:
        p.box((x, y, z + split), (w, d, h - split), m.plaster(plaster, z + split))
        for at, size in (((x - 0.5, y - 0.5, z + split - 0.7), (w + 1, d + 1, 1.4)),):
            p.box(at, size, post)
    for a in (x - 0.4, *posts, x + w - 1.6):
        for b in (y - 0.5, y + d - 0.5):
            p.box((a, b, z), (2, 1, h), post)
    for b in (y - 0.4, *side_posts, y + d - 1.6):
        for a in (x - 0.5, x + w - 0.5):
            p.box((a, b, z), (1, 2, h), post)


def _footing(m, x, y, w, d):
    m.p.box((x - 1, y - 1, 0), (w + 2, d + 2, 2), m.plaster(STONE))


def _aerial(m, at, foot):
    """For the television, held up by wires. `foot` is the height of the roof below it."""
    x, y, z = at
    metal, thick = "d2d0dc", 0.5 if m.fine else 0.6  # Pale: it is what tells these years from the thirties.
    rod(m, (x, y, foot), (x, y, z + 3), thick, metal, 0.3)
    rod(m, (x - 8, y, z), (x + 9, y, z), thick, metal, 0.5)
    arms = ((-7.5, 5.5), (-4, 5), (0, 4.5), (4, 4), (8, 3.6)) if m.fine else ((-7, 5.5), (0, 4.5), (8, 3.6))
    for a, r in arms:
        rod(m, (x + a, y - r, z), (x + a, y + r, z), thick * 0.9, metal, 0.4)


def _porch_lamp(m, x, y, z):
    m.p.ball((x, y, z), (1.5, 1.5, 1.7), m.plain("f6d48c", 0.6, glow=True))
    m.p.cone((x, y, z + 1.4), (x, y, z + 2.8), 2.4, 0.8, m.plain("54505c", 0.5))


def pot(m, x, y, size=1.0, leaves="56813f", flowers=None, seed=0):
    """A plant in a clay pot."""
    p, rng = m.p, np.random.default_rng(seed)
    p.cone((x, y, 0), (x, y, 3.4 * size), 1.7 * size, 2.2 * size, m.plain("96543c", 0.1))
    count, r = (11, 1.1) if m.fine else (4, 1.9)
    for _ in range(count):
        a, z = rng.uniform(0, 6.28), rng.uniform(4.2, 9) * size
        p.ball((x + np.cos(a) * 1.5 * size, y + np.sin(a) * 1.5 * size, z), r * size, m.plain(leaves, rng.uniform(-0.8, 0.7)))
    for _ in range(4 if flowers and m.fine else 2 if flowers else 0):
        a, z = rng.uniform(-0.6, 2.2), rng.uniform(6, 9.5) * size
        p.ball((x + np.cos(a) * 2.2 * size, y + np.sin(a) * 2.2 * size, z), 0.9 if m.fine else 1.2, m.plain(flowers, 0.7))


def _stovepipe(m, x, y, low, high):
    rod(m, (x, y, low), (x, y, high), 1.1, "5a5660", 0.3)
    m.p.cone((x, y, high), (x, y, high + 2), 2.2, 0.6, m.plain("5a5660", 0.7))


# The homes

def old(m):
    """3x2 cells. The trial's house: tiles, a veranda with paper doors, a porch and an aerial."""
    p, slate = m.p, "4f5973"
    _footing(m, 6, 8, 84, 47)
    body(m, (6, 8, 2), (84, 47, 36), "6b4d39", PLASTER, 18, (31, 46, 52, 73), (20, 38))
    panel(m, RIGHT, 90, 23, 8.5, 14, 10.5, paper(m, 14, 10.5, 2, 3))
    sill(m, RIGHT, 90, 23, 8.5, 14, 3.5)
    panel(m, FRONT, 55, 9, 3.6, 35, 16, paper(m, 35, 16, 4, 4, foot=3.2, someone=(23, 6.5)))
    p.box((8, 55, 2.6), (38, 7.5, 1.5), boards(m, "8b6848", 0, 1.9, 0.2, worn=0.5))
    for x in (9, 26, 43):
        p.box((x, 60.3, 0), (1.6, 1.6, 2.6), m.plain(TIMBER))
    p.box((20, 63, 0), (13, 4.5, 1.8), m.plaster(STONE))
    panel(m, FRONT, 55, 55, 1, 16, 19, lattice(m, 16, 19))
    p.box((53.5, 56, 0), (19, 6, 1), m.plaster(STONE))
    _porch_lamp(m, 76, 56.5, 16)
    lean_to(m, FRONT, 54, 50, 27, 10.5, 27.5, 5, slate, "tile")
    for x in (51, 74.5):
        p.box((x, 62.5, 1), (1.3, 1.3, 21), m.plain(TIMBER, 0.4))
    for i, x in enumerate((80, 85.5, 91)):
        pot(m, x, 60 - i * 0.6, 1.1, flowers=["6a6fd0", "b0588e", "8fa4dc"][i], seed=i)
    # Behind: shutters, and the bath with its own chimney under a tin roof.
    panel(m, BACK, 8, 12, 4, 30, 15, shutters(m, 30, 4))
    panel(m, LEFT, 6, 22, 10, 12, 9, lattice(m, 12, 9, 2, 0.0))
    p.box((56, 1, 0), (22, 8, 18), boards(m, "5f4a3d", 2, 4))
    panel(m, BACK, 1, 62, 9, 9, 5, paper(m, 9, 5, 1, 2, light=DIM))
    lean_to(m, BACK, 9, 54, 26, 9.5, 24, 4.5, "6a5a58")
    _stovepipe(m, 80, 5, 0, 30)
    gable_roof(m, (-1, -1, 37), (98, 66, 23), slate, "tile", m.plaster("b3a482", 36))
    _aerial(m, (22, 32, 82), 62)


def tall(m):
    """3x2 cells, two floors with tiled roofs. Laundry hangs to dry upstairs."""
    p, slate = m.p, "52545f"
    _footing(m, 7, 8, 82, 48)
    body(m, (7, 8, 2), (82, 48, 24), "5d4638", PLASTER, 24, (30, 58), (30,), up=True)
    panel(m, FRONT, 56, 12, 6, 17, 13, paper(m, 17, 13, 2, 4, foot=2.5))
    panel(m, FRONT, 56, 36, 1, 17, 18, lattice(m, 17, 18))
    _porch_lamp(m, 56, 57.5, 16)
    p.box((34, 57, 0), (21, 5, 1.2), m.plaster(STONE))
    panel(m, FRONT, 56, 63, 8, 21, 10, lattice(m, 21, 10, 3, 0.0))
    panel(m, RIGHT, 89, 14, 7, 12, 11, shutters(m, 12, 2, 3))
    panel(m, RIGHT, 89, 38, 8, 12, 10, paper(m, 12, 10, 2, 3, light=DIM))
    panel(m, BACK, 8, 14, 7, 18, 11, lattice(m, 18, 11, 2, 0.0))
    panel(m, BACK, 8, 60, 1, 12, 18, shutters(m, 12, 1, 5))
    panel(m, LEFT, 7, 30, 7, 14, 11, paper(m, 14, 11, 2, 3, light=DIM))
    # The lower roof goes all the way round, and the upper floor stands back from it.
    hip_roof(m, (0, 0, 25), (96, 64, 24), 32, slate, seed=3)
    body(m, (15, 14, 26), (66, 36, 27), "5d4638", PLASTER, 15, (47,), (), up=True)
    panel(m, FRONT, 50, 20, 38, 24, 11.5, paper(m, 24, 11.5, 3, 3, light=DIM))
    sill(m, FRONT, 50, 20, 38, 24, 4)
    panel(m, FRONT, 50, 52, 38, 24, 11.5, shutters(m, 24, 3, 2))
    panel(m, RIGHT, 81, 24, 38, 16, 11, paper(m, 16, 11, 2, 3))
    sill(m, RIGHT, 81, 24, 38, 16, 4)
    panel(m, LEFT, 15, 24, 38, 16, 11, shutters(m, 16, 2, 8))
    panel(m, BACK, 14, 22, 39, 18, 10, paper(m, 18, 10, 2, 3, light=DIM))
    panel(m, BACK, 14, 54, 39, 14, 10, lattice(m, 14, 10, 2, 0.0))
    gable_roof(m, (9, 7, 53), (78, 50, 18), slate, "tile", m.plaster("a89a7c", 53), seed=4)
    _aerial(m, (70, 32, 90), 73)


def tin(m):
    """2x2 cells. A small house of upright boards under rusty tin."""
    p, roof = m.p, "5f6b68"
    _footing(m, 7, 9, 50, 45)
    body(m, (7, 9, 2), (50, 45, 25), "66503f", PLASTER, 25, (), (30,), up=True)
    panel(m, FRONT, 54, 11, 1, 14, 19, lattice(m, 14, 19))
    p.box((10, 55, 0), (16, 5, 1), m.plaster(STONE))
    panel(m, FRONT, 54, 33, 8, 18, 11, paper(m, 18, 11, 2, 3))
    sill(m, FRONT, 54, 33, 8, 18, 4)
    lean_to(m, FRONT, 53, 8, 20, 9, 25, 3.5, "73645c", seed=2)
    panel(m, RIGHT, 57, 18, 9, 14, 10, shutters(m, 14, 2, 1))
    panel(m, LEFT, 7, 34, 9, 12, 10, paper(m, 12, 10, 2, 3, light=DIM))
    panel(m, BACK, 9, 12, 1, 11, 18, shutters(m, 11, 1, 4))
    panel(m, BACK, 9, 34, 10, 14, 8, paper(m, 14, 8, 2, 2, light=DIM))
    gable_roof(m, (1, 2, 27), (62, 59, 16), roof, "tin", boards(m, "5d4a3c", 2, 3.6), seed=5)
    _stovepipe(m, 46, 16, 30, 47)
    # Firewood along the side, cut and stacked.
    for i in range(6 if m.fine else 3):
        for j in range(3 if m.fine else 2):
            r = 1.5 if m.fine else 2.6
            y, z = 36 + i * r * 2 + (j % 2) * r, r + j * r * 1.8
            p.cone((57.5, y, z), (63, y, z), r, r, m.plain("7d6048", [0.2, -0.6, 0.7][(i + j) % 3]))


def row(m):
    """4x2 cells. Three families under one long roof, each with a door and a barred window."""
    p, slate = m.p, "5a5660"
    _footing(m, 5, 10, 118, 42)
    body(m, (5, 10, 2), (118, 42, 29), "5a463a", "b3a586", 21, (43, 82), (30,))
    for i, x in enumerate((7, 46, 85)):
        panel(m, FRONT, 52, x + 3, 1, 13, 19, lattice(m, 13, 19, 2, light=DIM if i != 1 else LIT))
        p.box((x + 2, 53, 0), (15, 4.5, 1), m.plaster(STONE))
        panel(m, FRONT, 52, x + 19, 9, 15, 10, paper(m, 15, 10, 2, 3) if i == 0 else lattice(m, 15, 10, 1, 0.0) if i == 1 else shutters(m, 15, 2, i))
        sill(m, FRONT, 52, x + 19, 9, 15, 4)
        panel(m, BACK, 10, x + 4, 9, 12, 9, shutters(m, 12, 2, i + 5) if i == 1 else paper(m, 12, 9, 2, 3, light=DIM))
        panel(m, BACK, 10, x + 22, 1, 10, 18, shutters(m, 10, 1, i + 9))
    lean_to(m, FRONT, 51, 4, 120, 9, 27, 3.5, "62605f", seed=7)
    panel(m, RIGHT, 123, 22, 10, 14, 9, paper(m, 14, 9, 2, 3, light=DIM))
    panel(m, LEFT, 5, 22, 10, 14, 9, shutters(m, 14, 2, 12))
    gable_roof(m, (-1, 3, 31), (130, 56, 18), slate, "tile", boards(m, "5a463a", 1, 3.4), seed=8)
    # Each puts out what it has: a tub, pots, a broom.
    p.cone((66, 58, 0), (66, 58, 6), 4.4, 5.0, m.wood("8a6a48", 2, 2.5))
    p.cone((66, 58, 5.6), (66, 58, 6.1), 4.0, 4.0, m.plain("35303c", 0.3))
    for i, x in enumerate((28, 33.5, 39)):
        pot(m, x, 57.5, 0.95, flowers=[None, "b0588e", None][i], seed=i + 5)
    for i, x in enumerate((106, 112)):
        pot(m, x, 57.5, 1.0, "6b8a4a", seed=i + 9)
    rod(m, (102, 54, 0), (101, 52.8, 17), 0.4 if m.fine else 0.6, "9a8258", 0.4)
    _aerial(m, (34, 31, 67), 50)
    _aerial(m, (104, 31, 64), 50)


def hip(m):
    """3x2 cells. A better house, with a roof that falls to all sides and glass doors on two."""
    p, slate = m.p, "565c55"
    _footing(m, 8, 9, 80, 46)
    body(m, (8, 9, 2), (80, 46, 31), "624a3a", "c9bc9e", 9, (36, 64), (24, 40))
    panel(m, FRONT, 55, 38.5, 3.6, 25, 18, paper(m, 25, 18, 3, 4, foot=4.0, light=DIM))
    panel(m, FRONT, 55, 66.5, 3.6, 20, 18, paper(m, 20, 18, 2, 4, foot=4.0))
    p.box((36, 55, 2.6), (54, 6.5, 1.5), boards(m, "8b6848", 0, 1.9, 0.2, worn=0.5))
    p.box((88, 20, 2.6), (6, 41.5, 1.5), boards(m, "8b6848", 1, 1.9, 0.2, worn=0.5))
    for x, y in ((38, 59.5), (62, 59.5), (91.5, 59), (91.5, 40), (91.5, 22)):
        p.box((x, y, 0), (1.6, 1.6, 2.6), m.plain(TIMBER))
    panel(m, RIGHT, 88, 26, 3.6, 13, 18, paper(m, 13, 18, 2, 4, foot=4.0))
    panel(m, RIGHT, 88, 42, 3.6, 12, 18, shutters(m, 12, 2, 6))
    panel(m, FRONT, 55, 14, 1, 16, 20, lattice(m, 16, 20))
    p.box((12, 56, 0), (20, 6, 1.2), m.plaster(STONE))
    _porch_lamp(m, 33, 56.5, 17)
    panel(m, BACK, 9, 16, 11, 20, 10, lattice(m, 20, 10, 2, 0.0))
    panel(m, BACK, 9, 58, 10, 16, 11, paper(m, 16, 11, 2, 3, light=DIM))
    panel(m, LEFT, 8, 26, 11, 13, 10, shutters(m, 13, 2, 9))
    hip_roof(m, (-1, 0, 33), (98, 64, 23), 30, slate, seed=11)
    _aerial(m, (58, 32, 76), 56)


def narrow(m):
    """2x2 cells, two floors. Shutters below, and a balcony upstairs for the laundry."""
    p, roof = m.p, "6d5a54"
    _footing(m, 8, 10, 46, 42)
    body(m, (8, 10, 2), (46, 42, 49), "6e5a48", PLASTER, 49, (), (30,))
    p.box((7.4, 9.4, 24), (47.2, 43.2, 1.6), m.plain(TIMBER, 0.4))
    panel(m, FRONT, 52, 11, 1, 15, 19, lattice(m, 15, 19, light=LIT))
    p.box((10, 53, 0), (17, 5, 1), m.plaster(STONE))
    panel(m, FRONT, 52, 32, 5, 19, 14, shutters(m, 19, 3, 2))
    lean_to(m, FRONT, 51, 6, 50, 9, 27.5, 3.5, "77675c", seed=12)
    panel(m, FRONT, 52, 12, 31, 17, 13, paper(m, 17, 13, 2, 4))
    panel(m, FRONT, 52, 33, 31, 17, 13, shutters(m, 17, 2, 7))
    sill(m, FRONT, 52, 12, 31, 17, 4)
    panel(m, RIGHT, 54, 16, 32, 11, 10, paper(m, 11, 10, 2, 3, light=DIM))
    panel(m, RIGHT, 54, 34, 8, 12, 10, lattice(m, 12, 10, 2, 0.0))
    panel(m, LEFT, 8, 18, 8, 12, 10, shutters(m, 12, 2, 3))
    panel(m, LEFT, 8, 32, 32, 13, 10, paper(m, 13, 10, 2, 3))
    panel(m, BACK, 10, 14, 1, 10, 18, shutters(m, 10, 1, 1))
    panel(m, BACK, 10, 32, 8, 14, 9, paper(m, 14, 9, 2, 3, light=DIM))
    panel(m, BACK, 10, 15, 29, 15, 15, lattice(m, 15, 15, 2, 2.0))
    # The balcony for drying, on posts behind the house.
    for x in (12, 50):
        p.box((x, 2, 0), (1.6, 1.6, 36), m.plain(TIMBER, 0.4))
    p.box((11, 1.5, 26), (42, 8.5, 1.6), boards(m, "7d6048", 0, 2.4))
    p.box((11, 1.5, 34), (42, 1.2, 1.2), m.plain(TIMBER, 0.6))
    for x in np.arange(14, 50, 4 if m.fine else 7):
        p.box((x, 1.7, 27), (0.8, 0.8, 7), m.plain(TIMBER, 0.5))
    rod(m, (10, 4.5, 43), (54, 4.5, 43), 0.5, "a89562", 0.3)
    hang(m, (14, 4.5, 43), ("shirt", "towel", "sheet"))
    for x in (12, 50):
        p.box((x, 4, 28), (1.2, 1.2, 15.5), m.plain(TIMBER, 0.4))
    gable_roof(m, (2, 4, 51), (58, 54, 15), roof, "tin", boards(m, "6e5a48", 0, 2.6), seed=13)
    _aerial(m, (20, 31, 84), 65)


def hang(m, at, what):
    """Washing on a pole along x, from `at` on."""
    x, y, z = at
    for i, kind in enumerate(what):
        wide, long, code = {"shirt": (9, 9, "b9bac0"), "towel": (5, 8, "7f95a8"), "sheet": (12, 11, "b3aea6"),
                            "trousers": (6, 12, "50586c"), "yukata": (11, 13, "5e6f92"), "red": (6, 7, "9a5650")}[kind]
        def cut(q, x=x, wide=wide, long=long, kind=kind):
            a, down = q[:, 0] - x, z - q[:, 2]
            if kind in ("shirt", "yukata"):  # Sleeves along the pole.
                return (down < (4 if kind == "shirt" else 6)) | ((a > wide * 0.22) & (a < wide * 0.78))
            if kind == "trousers":
                return (down < 4) | (np.abs(a - wide / 2) > 0.5)
            return down < long - 0.5 + 0.4 * np.sin(a)
        m.p.box((x, y - 0.35, z - long), (wide, 0.7, long), m.cloth([code], 64, folds=0.2, every=5, seed=i, keep=cut))
        x += wide + 1.5
