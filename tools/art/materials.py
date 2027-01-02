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

    def paper(self, code, rib, height, middle, every=2.6):
        """Lit from inside: bright in the middle, darker at the edges, with bamboo ribs."""
        ramp, px = self.ramp(code, 1.0, True), self.px
        toward = np.array([1, 1, 0.55]) / np.linalg.norm([1, 1, 0.55])
        def look(p, n, q):
            facing = n @ toward
            z = p[:, 2] - middle
            value = facing * 4.2 - 1.9 - np.abs(z + height * 0.15) / height * 1.5
            ring = np.mod(z + 50 * every, every)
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

    def lettering(self, text, left, top, gap=2):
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
