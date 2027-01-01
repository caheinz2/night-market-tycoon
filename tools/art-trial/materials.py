"""What things are made of: wood, cloth, tiles, earth. Lines are one pixel at any scale, so a
bigger picture gets finer lines and more of them instead of the same ones enlarged."""
import pathlib
import re
import numpy as np
from painter import Paint, dice, noise

SIGNS = pathlib.Path(__file__).parents[2] / "game/scripts/view/sign_art.gd"


class Materials:
    def __init__(self, painter):
        self.p, self.px, self.ramp, self.fine = painter, painter.px, painter.ramps, painter.s > 1

    def plain(self, code, tone=0.0, glow=False, contrast=1.0):
        ramp = self.ramp(code, contrast, glow)
        return lambda p, n, q: Paint(ramp, tone, glow=glow)

    def wood(self, code, long=0, width=6.0, tone=0.0, worn=0.0, seed=0, nails=False):
        """Boards that run along axis `long`. `worn` lightens the edges hands and feet touch."""
        ramp, px = self.ramp(code), self.px
        def look(p, n, q):
            k = np.argmax(np.abs(n), axis=1)
            across_axis = np.where(k == (long + 1) % 3, (long + 2) % 3, (long + 1) % 3)
            a = p[:, long]
            b = np.take_along_axis(p, across_axis[:, None], 1)[:, 0]
            board = np.floor(b / width + 1e-6)
            inside = b - board * width
            value = tone + (dice(board, k, seed=seed) - 0.5) * 1.3
            shift = dice(board, seed=seed + 5) * 90
            grain = noise(a / 5.0 + shift, b / (1.6 * px) + shift, seed)
            value = value + np.where(grain > 0.68, -0.9, np.where(grain < 0.24, 0.6, 0.0))
            if self.fine:  # Knots, with the grain flowing round them.
                knot_at = (dice(board, np.floor((a + shift) / 17), seed=seed + 9) * 11 + 3)
                away = np.hypot((np.mod(a + shift, 17) - knot_at) / 1.7, inside - width * 0.5)
                value = np.where(away < 0.55, value - 1.8, np.where((away < 1.1) & (width > 2.5), value + 0.5, value))
            value = np.where(inside < px, -2.2, np.where(inside < 2 * px, value + 0.7, value))
            if nails:
                close = np.abs(np.mod(a - 2.0, 24.0) - 1.0) < px * 0.6
                value = np.where(close & (np.abs(inside - width / 2) < px * 0.6), -2.5, value)
            if worn:
                value = value + worn * (noise(a / 7.0, b / 3.0, seed + 3) > 0.55)
            return Paint(ramp, np.where(k == long, value * 0.3 - 0.4, value))
        return look

    def cloth(self, codes, width=8.0, axis=0, folds=0.35, every=8.0, seed=0, lettering=None, keep=None, ink="fff3d6"):
        """Stripes across `axis`, gathered in folds. `lettering` is where there is ink."""
        ramps = np.array([self.ramp(c) for c in codes])
        ink_ramp, px = self.ramp(ink), self.px
        def look(p, n, q):
            a = p[:, axis]
            ramp = ramps[np.mod(np.floor(a / width).astype(int), len(ramps))]
            wave = np.sin(a / every * 2 * np.pi + noise(p[:, 2] / 9, a / 20, seed) * 1.5)
            bump = np.zeros_like(n)
            bump[:, axis] = wave * folds
            value = wave * folds * 1.6 + (noise(a / 2.2, (p[:, 1] + p[:, 2]) / 7, seed) - 0.5) * 0.9
            value = np.where((np.mod(a, width) < px) & (len(ramps) > 1), value - 0.9, value)
            if self.fine:  # The weave, where the cloth catches the light.
                value = value + 0.35 * ((np.floor(a / px) + np.floor((p[:, 1] + p[:, 2]) / px)) % 2) * (wave > 0.2)
            if lettering is not None:
                inked = lettering(p) & (np.abs(n[:, 1]) > 0.5)
                ramp, value = np.where(inked, ink_ramp, ramp), np.where(inked, value * 0.4 + 0.9, value)
            return Paint(ramp, value, bump, keep=None if keep is None else keep(p))
        return look

    def tiles(self, code, wide=4.0, tall=3.4, gable=None, seed=0):
        """Rows of round roof tiles down a slope, each throwing a shadow on the next."""
        ramp, px = self.ramp(code), self.px
        def look(p, n, q):
            on_slope = (np.abs(n[:, 0]) < 0.5) & (n[:, 2] > 0.1)
            column, row = np.floor(p[:, 0] / wide), np.floor(p[:, 2] / tall)
            u, v = p[:, 0] / wide - column, p[:, 2] / tall - row
            roll = u < 0.38  # A narrow round tile over the joint of two hollow ones.
            bump = np.zeros_like(n)
            bump[:, 0] = np.where(roll, (u / 0.38 - 0.5) * 1.9, (0.69 - u) * 1.1)
            value = (dice(column, row, seed=seed) - 0.5) * 1.1 + np.where(roll, 0.5, -0.3)
            value = value + (noise(p[:, 0] / 13, p[:, 2] / 8, seed) - 0.5) * 1.2
            value = np.where(v * tall < px * 1.05, value + 1.2, value)
            value = np.where(v * tall > tall - px * 1.05, value - 1.9, value)
            paint = Paint(ramp, value, bump)
            if gable is not None:
                side = gable(p, n, q)
                paint.ramp = np.where(on_slope, ramp, side.ramp)
                paint.tone = np.where(on_slope, value, side.tone)
                paint.bump = bump * on_slope[:, None]
            return paint
        return look

    def plaster(self, code, foot=0.0, seed=0):
        ramp, px = self.ramp(code), self.px
        def look(p, n, q):
            a = p[:, 0] + p[:, 1]
            stain = noise(a / 3.0, p[:, 2] / 14.0, seed)
            value = (noise(a / 9, p[:, 2] / 6, seed + 1) - 0.5) * 0.9 - 0.8 * (stain > 0.72)
            value = value - np.clip(1 - (p[:, 2] - foot) / 4, 0, 1) * 1.2 * (stain > 0.35)
            return Paint(ramp, value + (dice(np.floor(a / px), np.floor(p[:, 2] / px), seed=seed) > 0.95) * 0.7)
        return look

    def paper(self, code, rib, height, middle, every=2.6, lines=True):
        """Lit from inside: bright in the middle, darker at the edges, with bamboo ribs."""
        ramp, px = self.ramp(code, 1.0, True), self.px
        toward = np.array([1, 1, 0.55]) / np.linalg.norm([1, 1, 0.55])
        def look(p, n, q):
            facing = n @ toward
            z = p[:, 2] - middle
            value = facing * 4.2 - 1.9 - np.abs(z + height * 0.15) / height * 1.5
            ring = np.mod(z + 50 * every, every)
            if lines:
                value = np.where(ring < px, value - 1.25, np.where(ring < 2 * px, value + 0.3, value))
                if self.fine:
                    seam = np.abs(np.mod(np.arctan2(n[:, 1], n[:, 0]) / np.pi * 4, 1.0)) < 0.05
                    value = np.where(seam, value - 0.5, value)
            return Paint(ramp, value, glow=True)
        return look

    def coals(self):
        hot, ash, px = self.ramp("ff8a2a", 1.0, True), self.ramp("4a3a40"), self.px
        def look(p, n, q):
            lump = noise(p[:, 0] / 1.3, p[:, 1] / 1.3, 4)
            return Paint(np.where(lump > 0.42, hot, ash), (lump - 0.55) * 9, glow=lump > 0.42)
        return look

    def lettering(self, text, left, top, large=True, gap=2):
        """True where there is ink, for a text whose top left is at (x, z), on a side that faces y.
        The characters are the game's own. Twice as large, their steps are rounded off."""
        letters = self._characters()
        tall = max(len(letters[c]) for c in text)
        columns = []
        for i, c in enumerate(text):
            rows = letters[c]
            above = (tall - len(rows)) // 2
            grid = np.zeros((tall, len(rows[0]) + (gap if i else 0)), bool)
            grid[above:above + len(rows), gap if i else 0:] = [[x == "#" for x in row] for row in rows]
            columns.append(grid)
        grid = np.concatenate(columns, axis=1)
        width = grid.shape[1]
        if self.fine:
            grid = self._rounded(grid)
        s = self.p.s
        def inked(p):
            column = np.floor((p[:, 0] - left + width / 2) * s).astype(int)
            row = np.floor((top - p[:, 2]) * s).astype(int)
            inside = (column >= 0) & (column < grid.shape[1]) & (row >= 0) & (row < grid.shape[0])
            return inside & grid[np.clip(row, 0, grid.shape[0] - 1), np.clip(column, 0, grid.shape[1] - 1)]
        return inked

    @staticmethod
    def _rounded(grid):
        """Twice the size by the rule known as EPX, which keeps edges sharp but rounds steps."""
        g = np.pad(grid, 1)
        up, down, left, right = g[:-2, 1:-1], g[2:, 1:-1], g[1:-1, :-2], g[1:-1, 2:]
        out = np.repeat(np.repeat(grid, 2, 0), 2, 1)
        for y, x, a, b, c, d in ((0, 0, left, up, down, right), (0, 1, up, right, left, down),
                                 (1, 0, down, left, right, up), (1, 1, right, down, up, left)):
            out[y::2, x::2] = np.where((a == b) & (a != c) & (b != d), a, grid)
        return out

    @staticmethod
    def _characters():
        source = SIGNS.read_text().split("const LARGE")[1].split("const SMALL")[0]
        return {m[1]: re.findall(r'"([.#]+)"', m[2]) for m in re.finditer(r'"([^".#]+)": \[(.*?)\]', source, re.S)}


DIRT, PATH, STREET, KERB, GRASS, GRAVEL, YARD = range(7)


def kinds(x, y):
    """The kind of ground in a cell, as `kind_at` in today.gd."""
    out = np.full(x.shape, YARD)
    out[(y == -1) | (y == 12) | (x == 12)] = GRASS
    out[(y == 13) | ((x == 13) & (y <= 12))] = STREET
    out[x < 0] = GRAVEL
    out[(x <= -2) & (x >= -4)] = STREET
    out[(x == -1) | (x == -5)] = KERB
    inside = (x >= 0) & (x < 12) & (y >= 0) & (y < 12)
    out[inside] = DIRT
    out[inside & ((y == 5) | (y == 6))] = PATH
    return out


def ground(m):
    """Every kind of ground, blending where earth meets grass and stone."""
    px, ramp = m.px, m.ramp
    def look(p, n, q):
        x, y = p[:, 0], p[:, 1]
        # Edges of what isn't laid by hand wander a little.
        wander = (noise(x / 7, y / 7, 31) - 0.5) * 9 + (noise(x / 2.5, y / 2.5, 32) - 0.5) * 3
        kind = kinds(np.floor(x / 32).astype(int), np.floor(y / 32).astype(int))
        loose = kinds(np.floor((x + wander) / 32).astype(int), np.floor((y + wander) / 32).astype(int))
        soft = np.isin(kind, [DIRT, GRASS, YARD, GRAVEL]) & np.isin(loose, [DIRT, GRASS, YARD])
        kind = np.where(soft, loose, kind)
        out_ramp, tone, bump = np.zeros(len(x), int), np.zeros(len(x)), np.zeros_like(n)
        column, row = np.floor((x - y) / px / 2), np.floor((x + y) / 2 / px)  # Specks two pixels wide lie flat.
        speck = dice(column, row, seed=1)
        patches = noise(x / 38, y / 38, 2) * 0.6 + noise(x / 13, y / 13, 3) * 0.4
        small = noise(x / 4.2, y / 4.2, 4)

        def stones(every, chance, biggest, seed, chosen, code):
            """Pebbles, lit from one side and with a shadow on the other."""
            i, j = np.floor(x / every), np.floor(y / every)
            r = (0.35 + 0.65 * dice(i, j, seed=seed + 2)) * biggest
            dx = x - (i + 0.5 + (dice(i, j, seed=seed) - 0.5) * 0.4) * every
            dy = y - (j + 0.5 + (dice(i, j, seed=seed + 1) - 0.5) * 0.4) * every
            # In drifts, as rain and feet leave them, and not evenly.
            drift = np.clip(noise(i * every / 30, j * every / 30, seed + 5) * 3 - 1.35, 0, 1)
            there = chosen & (dice(i, j, seed=seed + 3) < chance * 1.5 * drift)
            on = there & (np.hypot(dx, dy) < r)
            shade = there & ~on & (np.hypot(dx + 0.8 * px + 0.3, dy + 0.8 * px + 0.3) < r + 0.3)
            out_ramp[on] = ramp(code)
            tone[on] = ((-dx - dy) / r * -0.9 + (dice(i, j, seed=seed + 4) - 0.5) * 1.4)[on]
            bump[on] = np.stack([dx / r, dy / r, 0 * dx], axis=1)[on] * 0.8
            tone[shade] -= 0.8

        here = (kind == DIRT) | (kind == YARD)
        # One colour of earth, a little drier here and there, with the change scattered over some way.
        dry = patches + (speck - 0.5) * 0.5 > 0.66
        out_ramp[here] = np.where(kind == YARD, np.where(dry, ramp("716b58"), ramp("69644f")), np.where(dry, ramp("946f52"), ramp("89654a")))[here]
        # Swept and trodden: soft rises and hollows, and a few specks.
        soft_tone = (small - 0.5) * 0.9 + (patches - 0.5) * 1.0 + (speck - 0.5) * 0.9
        tone[here] = (soft_tone - 0.9 * (speck < 0.03) + 0.5 * (speck > 0.975))[here]
        lane = here & (np.abs(y - 192) < 50 + 14 * (noise(x / 20, y / 20, 9) - 0.5))
        tone[lane] += 0.35
        stones(5.0, 0.10, 1.1, 40, here, "9b8d80")
        if m.fine:
            stones(3.1, 0.07, 0.6, 50, here, "a89a86")
            twig = here & (dice(np.floor(x / 11), np.floor(y / 11), seed=61) < 0.02) & (np.abs(np.mod(x, 11) - 5 - 0.5 * (np.mod(y, 11) - 5)) < 0.35) & (np.abs(np.mod(y, 11) - 5) < 2)
            tone[twig] = -1.9

        here = kind == PATH
        # Cut stones in six rows, each row with lengths of its own.
        tall = 64 / 6
        r = np.floor((y - 160) / tall)
        slid = x + dice(r, seed=70) * 20
        i = np.floor(slid / 19)
        joint = lambda k: (k + 0.34 * (dice(k, r, seed=71) - 0.5)) * 19
        after = slid >= joint(i + 1)
        before = slid < joint(i)
        i = i + after - before
        from_left, to_right = slid - joint(i), joint(i + 1) - slid
        from_back, to_front = y - 160 - r * tall, (r + 1) * tall - (y - 160)
        nearest = np.minimum(np.minimum(from_left, to_right), np.minimum(from_back, to_front))
        # Corners are broken off by wear.
        corner = np.minimum(from_left, to_right) + np.minimum(from_back, to_front) < 1.0 + 1.6 * dice(i, r, seed=72)
        gap = (nearest < 0.55) | corner
        face = (dice(i, r, seed=73) - 0.5) * 1.7 + (noise(x / 5, y / 5, 74) - 0.5) * 1.1
        pits = dice(column, row, seed=75)
        face = face - 0.9 * (pits < 0.05) + 0.6 * (pits > 0.955)
        rim = (nearest < 0.55 + px) & ~gap
        face = np.where(rim, face + np.where((to_front == nearest) | (to_right == nearest), 1.1, -0.7), face)
        if m.fine:  # A crack through some, and a chisel's marks.
            crack = np.abs(from_left - 9 - (noise(y / 2.0, i * 9.1, 76) - 0.5) * 6) < 0.3
            face = np.where(crack & (dice(i, r, seed=77) < 0.22), -2.0, face)
            marks = (np.mod(from_left + from_back * 0.5, 2.6) < 0.4) & (noise(x / 4, y / 4, 78) > 0.66)
            face = np.where(marks, face - 0.55, face)
        tints = np.array([ramp("b3a795"), ramp("a9a19a"), ramp("b9a88c")])
        mossy = noise(x / 9, y / 9, 79) > 0.60
        out_ramp[here] = np.where(gap, np.where(mossy, ramp("66734a"), ramp("6a5a50")), tints[(dice(i, r, seed=80) * 3).astype(int)])[here]
        tone[here] = np.where(gap, np.where(mossy, (speck - 0.5) * 1.6, -1.5), face)[here]
        for axis, a, b in ((0, from_left, to_right), (1, from_back, to_front)):
            bump[here, axis] = (((b < 1.1) * 0.5 - (a < 1.1) * 0.5) * ~gap)[here]

        here = (kind == STREET) | (kind == GRAVEL)
        tar = ramp("56535f")
        out_ramp[here] = np.where(kind == STREET, tar, ramp("716b6c"))[here]
        tone[here] = ((patches - 0.5) * 1.5 + (small - 0.5) * 0.7 + (speck - 0.5) * 0.9 - 0.6 * (speck < 0.06) + 0.6 * (speck > 0.95))[here]
        # Wheels have polished two strips, and a joint runs where the road was laid in two halves.
        across = np.mod(x + 128, 32 * 3)
        worn = (kind == STREET) & (x < 0) & (np.abs(np.abs(across - 48) - 20) < 6 + 3 * noise(y / 20, x / 9, 81))
        tone[worn] += 0.5
        joint_line = (kind == STREET) & (x < 0) & (np.abs(across - 48 + (noise(y / 9, x * 0, 82) - 0.5) * 1.2) < 0.45)
        tone[joint_line] = -1.6
        stones(4.0, 0.22, 1.2, 90, kind == GRAVEL, "8d8684")

        here = kind == KERB
        out_ramp[here] = ramp("8f8a8e")
        slab_x, slab_y = np.mod(x, 16), np.mod(y + 8 * (np.floor(x / 16) % 2), 16)
        slab = (dice(np.floor(x / 16), np.floor((y + 8 * (np.floor(x / 16) % 2)) / 16), seed=84) - 0.5) * 1.2
        slab = slab + (noise(x / 5, y / 5, 85) - 0.5) * 0.9 - 0.7 * (speck < 0.05) + 0.5 * (speck > 0.96)
        slab = np.where((slab_x < 0.6) | (slab_y < 0.6), -1.9, np.where((slab_x > 16 - px) | (slab_y > 16 - px), slab + 0.9, slab))
        slab = np.where(np.mod(x, 32) > 29, slab + 0.9, slab)
        tone[here] = slab[here]

        here = kind == GRASS
        clump = noise(x / 6, y / 6, 86)
        blade = dice(np.floor((x - y) / px), np.floor((x + y) / 2 / px / 2), seed=87)
        out_ramp[here] = np.where(clump > 0.5, ramp("58753f"), ramp("4a6a44"))[here]
        tone[here] = ((clump - 0.5) * 1.1 + np.where(blade > 0.80, 0.7, np.where(blade < 0.15, -0.7, 0)))[here]
        return Paint(out_ramp, tone, bump)
    return look


def tufts(m, count, seed):
    """Grass that stands up, along fences, lanes and walls. Call before any thing is begun."""
    rng = np.random.default_rng(seed)
    fine = [["..a...b..", "a..a.b..b", ".a.ab.b..", ".aaabb.b.", "..aabbb..", "...abb..."],
            ["....a....", ".a..a..b.", "..a.ab.b.", "..aabbb..", "...abb..."], ["a..b.", ".a.b.", ".abb.", "..b.."]]
    small = [["a.a.b", ".aab.", "..b.."], ["..a..", "a.ab.", ".ab.."], ["a.b", ".b."]]
    greens = [("5d7d42", "486a3c"), ("7a8a4c", "5b7340")]
    made = 0
    while made < count:
        x, y = rng.uniform(-60, 620, 2)
        cell = (np.array([x]) // 32).astype(int), (np.array([y]) // 32).astype(int)
        kind = kinds(*cell)[0]
        edge = min(abs(x), abs(y), abs(x - 384), abs(y - 384), abs(y - 159), abs(y - 225))
        likely = {GRASS: 1.0, YARD: 0.08, DIRT: 0.9 if edge < 7 else 0.02}.get(kind, 0)
        if rng.random() > likely:
            continue
        a, b = greens[rng.integers(2)]
        shapes = fine if m.fine else small
        m.p.dot([x, y, 0], shapes[rng.integers(len(shapes))], {"a": (m.ramp(a), 0.9), "b": (m.ramp(b), -0.5)})
        made += 1
