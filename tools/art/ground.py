"""The ground, as patches of 4x4 or 8x8 cells that run on into themselves, cut into tiles.

Everything here starts from the place within the patch, so a tile fits every neighbour of its
own kind. Noise has bumps whose size divides the patch, and starts over at its edge.
The colour named for a kind is the one it has in the game at early dusk: unlike with things,
nothing is added for the light falling on it.
"""
import numpy as np
from painter import Paint, dice, noise

CELL = 32
SOFT = 0.38  # Steps this small look calm over large areas.


class Spot:
    """Where some pixels are, and what every kind of ground needs to know about that."""

    def __init__(self, m, x, y, cells):
        self.m, self.long = m, cells * CELL
        self.x, self.y = np.mod(x, self.long), np.mod(y, self.long)
        px = m.px
        # Specks two pixels wide lie flat.
        self.column, self.row = np.floor((self.x - self.y) / px / 2), np.floor((self.x + self.y) / 2 / px)
        self.speck = dice(self.column, self.row, seed=1)

    def bumps(self, size, seed):
        return noise(self.x / size, self.y / size, seed, int(self.long / size)) - 0.5

    def stones(self, paint, every, chance, biggest, seed, codes):
        """Pebbles, lit from one side and with a shadow on the other."""
        m, count = self.m, int(self.long / every)
        i, j = np.floor(self.x / every), np.floor(self.y / every)
        r = (0.45 + 0.55 * dice(i, j, seed=seed + 2)) * biggest
        # Kept within its square, as the next one doesn't draw it.
        room = np.clip(0.5 - (r + 0.5) / every, 0, 0.5) * 2
        dx = self.x - (i + 0.5 + (dice(i, j, seed=seed) - 0.5) * room) * every
        dy = self.y - (j + 0.5 + (dice(i, j, seed=seed + 1) - 0.5) * room) * every
        drift = np.clip(noise(i * every / 32, j * every / 32, seed + 5, int(self.long / 32)) * 3 - 1.1, 0, 1)
        there = dice(i, j, seed=seed + 3) < chance * drift
        on = there & (np.hypot(dx, dy) < r)
        shade = there & ~on & (np.hypot(dx - 0.5 * m.px - 0.2, dy - 0.5 * m.px - 0.2) < r + 0.2)
        tints = np.array([m.ramp(c, 0.7) for c in codes])
        paint.ramp = np.where(on, tints[(dice(i, j, seed=seed + 6) * len(codes)).astype(int)], paint.ramp)
        paint.tone = np.where(on, (-dx - dy) / r * 0.9 + (dice(i, j, seed=seed + 4) - 0.5), np.where(shade, paint.tone - 1.6, paint.tone))
        paint.bump[on] = (np.stack([dx / r, dy / r, 0 * dx], axis=1) * 0.8)[on]


def _plain(at, code, tone, contrast=SOFT):
    return Paint(np.full(len(at.x), at.m.ramp(code, contrast)), tone, np.zeros((len(at.x), 3)))


def dirt(at):
    """Swept and trodden: soft rises and hollows, and a few pebbles."""
    tone = at.bumps(64, 2) * 1.1 + at.bumps(16, 3) * 1.1 + at.bumps(4, 4) * 0.9 + (at.speck - 0.5) * 1.5
    paint = _plain(at, "8b6a50", tone - 1.2 * (at.speck < 0.025))
    at.stones(paint, 8, 0.22, 1.1, 40, ["a08f80", "8f7f76"])
    if at.m.fine:
        at.stones(paint, 4, 0.10, 0.6, 50, ["a89a86"])
    return paint


def yard(at):
    """Bare earth between the houses, with moss in the hollows."""
    hollow = at.bumps(32, 12) + at.bumps(8, 13) * 0.5 + (at.speck - 0.5) * 0.35
    tone = at.bumps(16, 14) * 1.0 + at.bumps(4, 15) * 0.8 + (at.speck - 0.5) * 1.5
    paint = _plain(at, "6d6955", tone)
    paint.ramp = np.where(hollow > 0.2, at.m.ramp("646b4e", SOFT), paint.ramp)
    at.stones(paint, 8, 0.15, 0.9, 60, ["8a8474"])
    return paint


def grass(at):
    clump = at.bumps(8, 86) + at.bumps(32, 88) * 0.5
    px = at.m.px
    blade = dice(np.floor((at.x - at.y) / px), np.floor((at.x + at.y) / 2 / px / 2), seed=87)
    paint = _plain(at, "4d6b44", clump * 1.1 + np.where(blade > 0.78, 1.5, np.where(blade < 0.18, -1.3, 0)), 0.5)
    paint.ramp = np.where(clump + (at.speck - 0.5) * 0.25 > 0.08, at.m.ramp("53703f", 0.5), paint.ramp)
    return paint


def _tar(at, seed):
    tone = at.bumps(32, seed) * 0.9 + at.bumps(8, seed + 1) * 0.5 + (at.speck - 0.5) * 1.2
    tone = tone - 1.2 * (at.speck < 0.04) + 1.2 * (at.speck > 0.97)
    return _plain(at, "5a5763", tone)


def street(at):
    """Three cells wide, from the kerb at x = 0. Wheels have polished two strips, and a joint runs
    where the road was laid in two halves."""
    paint = _tar(at, 20)
    from_middle = at.x - 48
    worn = np.abs(np.abs(from_middle) - 20) < 6 + 4 * at.bumps(16, 22)
    paint.tone = paint.tone + worn * 0.8
    joint = np.abs(from_middle + at.bumps(16, 23) * 1.2) < 0.45
    paint.tone = np.where(joint, -2.6, paint.tone)
    return paint


def lane(at):
    """Trodden earth, the same whichever way it runs: paler where most people walk, with pebbles and
    the dark patches that the last rain left."""
    tone = at.bumps(32, 25) * 1.2 + at.bumps(8, 26) * 1.2 + (at.speck - 0.5) * 1.3
    paint = _plain(at, "857264", tone - 1.2 * (at.speck < 0.03))
    damp = at.bumps(32, 27) + at.bumps(8, 28) * 0.45
    paint.ramp = np.where(damp > 0.30, at.m.ramp("6c5d58", SOFT), paint.ramp)
    at.stones(paint, 8, 0.25, 1.0, 29, ["9a8f84", "8a8078"])
    return paint


def field(at):
    """Furrows along x, with a green crop on them that the night makes one of."""
    u = np.mod(at.y + at.bumps(16, 34) * 1.5, 16)
    plant = dice(np.floor(at.x / 4), np.floor(at.y / 16), seed=35)
    leaf = np.hypot(np.mod(at.x, 4) - 2, (u - 8) * 0.8) < 1.4 + 1.6 * plant
    tone = np.where(u < 4, -1.4, 0.3) + at.bumps(8, 36) + (at.speck - 0.5) * 1.5
    paint = _plain(at, "5f5046", tone)
    paint.ramp = np.where(leaf, at.m.ramp("56703f", 0.5), paint.ramp)
    paint.tone = np.where(leaf, (plant - 0.5) * 2 + np.where(u < 8, 0.8, -0.6) + (at.speck - 0.5), paint.tone)
    return paint


def kerb(at):
    """Slabs, with a kerbstone along both sides."""
    x, y, px = at.x, at.y, at.m.px
    column = np.floor(x / 16)
    shifted = np.mod(y + 8 * np.mod(column, 2), at.long)
    row = np.floor(shifted / 16)
    u, v = np.mod(x, 16), np.mod(shifted, 16)
    tone = (dice(column, row, seed=84) - 0.5) * 1.1 + at.bumps(8, 85) * 0.7 + (at.speck - 0.5) * 1.0
    tone = np.where((u < px) | (v < px), -2.6, np.where((u > 16 - px) | (v > 16 - px), tone + 0.9, tone))
    side = np.minimum(np.mod(x, CELL), CELL - np.mod(x, CELL))
    stone = side < 3
    joint = np.mod(y, 32) < px
    tone = np.where(stone, np.where(joint | (np.abs(side - 3 + px / 2) < px / 2), -2.2, 1.6 + (at.speck - 0.5)), tone)
    return _plain(at, "8c878d", tone)


def gravel(at):
    tone = at.bumps(32, 90) * 0.9 + (at.speck - 0.5) * 2.0
    paint = _plain(at, "736c6b", tone)
    at.stones(paint, 4, 0.5, 1.3, 91, ["8a8280", "7d7672", "938a82"])
    return paint


def rail(at):
    """Ballast, sleepers and two rails that run along y."""
    paint = gravel(at)
    u, v, px = np.mod(at.x, CELL), np.mod(at.y, 8), at.m.px
    sleeper = (u > 4) & (u < 28) & (v < 3.2)
    grain = (dice(np.floor(at.y / px), seed=95) - 0.5) * 1.6 + (at.speck - 0.5) * 0.8
    paint.ramp = np.where(sleeper, at.m.ramp("54423b", 0.6), paint.ramp)
    paint.tone = np.where(sleeper, np.where(v > 3.2 - px, -2.0, grain), paint.tone)
    for middle in (9, 23):
        away = u - middle
        on = np.abs(away) < 1.2
        paint.ramp = np.where(on, at.m.ramp("a5a1b0", 0.8), paint.ramp)
        paint.tone = np.where(on, np.where(away > 1.2 - px, -3, np.where(away < -1.2 + px, 2.2, 0.6)), paint.tone)
        paint.tone = np.where(~on & (away > 0) & (away < 2.2), paint.tone - 1.5, paint.tone)
        paint.bump[on | sleeper] = 0
    return paint


STONES_IN_ROW = 7  # In four cells, so that no stone is as long as another.


def path(at):
    """Cut stones in three rows to a cell. Rows end with the cell; stones run on into the next."""
    m, px, x, y = at.m, at.m.px, at.x, at.y
    tall, wide = CELL / 3, at.long / STONES_IN_ROW
    r = np.floor(y / tall)
    slid = x + dice(r, seed=70) * wide
    i = np.floor(slid / wide)
    joint = lambda k: (k + 0.34 * (dice(np.mod(k, STONES_IN_ROW), r, seed=71) - 0.5)) * wide
    i = i + (slid >= joint(i + 1)) - (slid < joint(i))
    from_left, to_right = slid - joint(i), joint(i + 1) - slid
    i = np.mod(i, STONES_IN_ROW)
    from_back, to_front = y - r * tall, (r + 1) * tall - y
    nearest = np.minimum(np.minimum(from_left, to_right), np.minimum(from_back, to_front))
    # Corners are broken off by wear.
    corner = np.minimum(from_left, to_right) + np.minimum(from_back, to_front) < 1.0 + 1.6 * dice(i, r, seed=72)
    gap = (nearest < (0.55 if m.fine else 0.5)) | corner
    tone = (dice(i, r, seed=73) - 0.5) * 1.8 + at.bumps(4, 74) * 1.2 + (at.speck - 0.5) * 0.9
    rim = (nearest < 0.55 + px) & ~gap
    tone = np.where(rim, tone + np.where((to_front == nearest) | (to_right == nearest), -1.6, 1.6), tone)
    if m.fine:  # A crack through some.
        crack = np.abs(from_left - 9 - at.bumps(2, 76) * 3) < 0.3
        tone = np.where(crack & (dice(i, r, seed=77) < 0.2) & ~gap, -2.6, tone)
    tints = np.array([m.ramp(c, 0.45) for c in ("b0a492", "a89f97", "b5a68d")])
    mossy = at.bumps(8, 79) > 0.08
    ramp = np.where(gap, np.where(mossy, m.ramp("66734a", 0.5), m.ramp("65564d", 0.5)), tints[(dice(i, r, seed=80) * 3).astype(int)])
    bump = np.zeros((len(x), 3))
    for axis, a, b in ((0, from_left, to_right), (1, from_back, to_front)):
        bump[:, axis] = ((b < 1.1) * 0.5 - (a < 1.1) * 0.5) * ~gap
    return Paint(ramp, np.where(gap, (at.speck - 0.5) * 2, tone), bump)


# In the order of their rows in the sheet, with the cells their patch is wide and deep.
KINDS = [("dirt", dirt, 8), ("yard", yard, 8), ("grass", grass, 8), ("street", street, 4),
         ("lane", lane, 4), ("kerb", kerb, 4), ("gravel", gravel, 4), ("rail", rail, 4), ("field", field, 4)]
COLUMNS = 16

TUFTS = [["..a...b..", "a..a.b..b", ".a.ab.b..", ".aaabb.b.", "..aabbb..", "...abb..."],
         ["....a....", ".a..a..b.", "..a.ab.b.", "..aabbb..", "...abb..."], ["a..b.", ".a.b.", ".abb.", "..b.."]]
SMALL_TUFTS = [["a.a.b", ".aab.", "..b.."], ["..a..", "a.ab.", ".ab.."], ["a.b", ".b."]]
GREENS = [("64834a", "465f3a"), ("7c8b4f", "56693e")]


class Tile:
    """What is known about the pixels of one tile, or of the rectangle around it: its corners hold
    what lies next to it, so that nothing shows through where two tiles meet."""

    def __init__(self, m, kind, cells, x, y):
        s = m.p.s
        self.m, self.w, self.h = m, 2 * CELL * s, CELL * s
        column, row = np.meshgrid(np.arange(self.w), np.arange(self.h))
        across, down = ((column + 0.5) / s - CELL).ravel(), ((row + 0.5) / s).ravel()
        self.inside_x, self.inside_y = down + across / 2, down - across / 2
        paint = kind(Spot(m, x * CELL + self.inside_x, y * CELL + self.inside_y, cells))
        self.ramp, self.tone, self.keep = paint.ramp, paint.tone, np.ones(len(across), bool)
        n = paint.bump + np.array([0, 0, 1.0])
        self.normal = n / np.linalg.norm(n, axis=1, keepdims=True)

    def color(self):
        return self.m.ramp.table()[self.ramp, np.clip(np.round(self.tone) + 3, 0, 6).astype(int)]

    def stamp(self, x, y, shape, inks):
        """Draws a tuft that stands at a place, from the tile's own corner."""
        s = self.m.p.s
        left = int(np.floor((x - y + CELL) * s)) - len(shape[0]) // 2
        top = int(np.floor((x + y) / 2 * s)) - len(shape) + 1
        for r, line in enumerate(shape):
            for c, letter in enumerate(line):
                if letter != "." and 0 <= top + r < self.h and 0 <= left + c < self.w:
                    k = (top + r) * self.w + left + c
                    self.ramp[k], self.tone[k], self.keep[k] = inks[letter][0], inks[letter][1], True


def _tuft(m, rng):
    shapes = TUFTS if m.fine else SMALL_TUFTS
    a, b = GREENS[rng.integers(2)]
    return shapes[rng.integers(3)], {"a": (m.ramp(a, 0.5), 1.0), "b": (m.ramp(b, 0.5), -0.5)}


def tiles(m):
    """Every tile of every kind, in the order of the sheet."""
    made = []
    for name, kind, cells in KINDS:
        rng = np.random.default_rng(5)
        count = {"grass": 5, "yard": 0.5}.get(name, 0) * cells * cells
        tufts = [(*rng.uniform(0, cells, 2), *_tuft(m, rng)) for _ in range(int(count))]
        tufts.sort(key=lambda t: t[0] + t[1])
        for y in range(cells):
            for x in range(cells):
                tile = Tile(m, kind, cells, x, y)
                # Those of the cells around it too, as their blades reach over.
                for a, b, shape, inks in tufts:
                    for dx in (-cells, 0, cells):
                        for dy in (-cells, 0, cells):
                            if -2 < a + dx - x < 3 and -2 < b + dy - y < 3:
                                tile.stamp((a + dx - x) * CELL, (b + dy - y) * CELL, shape, inks)
                made.append(tile)
    return made


def grass_edges(m):
    """Grass that grows over the side of the next cell. First that from the cell at smaller x, then
    at smaller y, larger x and larger y; four of each, which run on into each other."""
    made = []
    for side in range(4):
        rng = np.random.default_rng(20 + side)
        for i in range(4):
            x, y = (0, i) if side % 2 == 0 else (i, 0)
            tile = Tile(m, grass, 8, x, y)
            along = tile.inside_y if side % 2 == 0 else tile.inside_x
            into = tile.inside_x if side % 2 == 0 else tile.inside_y
            into = into if side < 2 else CELL - into
            reach = 0.5 + 5 * noise((along + i * CELL) / 8, 0 * along, 30 + side, 16) + 2.5 * dice(np.floor((along + i * CELL) / m.px / 2), seed=31 + side)
            tile.keep = (into >= 0) & (into < reach) & (along >= 0) & (along < CELL)
            for _ in range(5):
                a, b = rng.uniform(3, CELL - 3), rng.uniform(2, 7)
                b = b if side < 2 else CELL - b
                tile.stamp(*((b, a) if side % 2 == 0 else (a, b)), *_tuft(m, rng))
            made.append(tile)
    return made


def path_tiles(m):
    return [Tile(m, path, 4, x, y) for y in range(4) for x in range(4)]
