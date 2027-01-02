"""Paints small models made of simple solids, one ray to a pixel, seen the way the game sees them.

What comes out is not a picture yet but everything about each pixel: which ramp of
colours it takes, how light or dark it is within that, which way it faces and where
it is. looks.py turns that into a picture, in one of several ways.

Units are those of the game's view scripts (a cell is 32x32, z is up), at any scale:
`scale` is how many pixels one unit gets.
"""
from contextlib import contextmanager
import numpy as np

TONES = 7  # Steps in a ramp, from dark to light. The named colour is in the middle.
FIXED = -20.0  # Added to a tone that light from the side must leave alone.
TOWARD = np.array([1.0, 1.0, 1.0])  # From the scene to the viewer.


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


class Ramps:
    """Short rows of colours. Shadows lean to violet and lights to yellow, as painters do."""

    def __init__(self):
        self.colors, self.known = [], {}

    def __call__(self, code, contrast=1.0, glow=False):
        key = (code, contrast, glow)
        if key not in self.known:
            self.known[key] = len(self.colors)
            self.colors.append(self.mixed(rgb(code), contrast, glow))
        return self.known[key]

    @staticmethod
    def mixed(color, contrast=1.0, glow=False):
        row = []
        for i in range(TONES):
            step = (i - TONES // 2) / (TONES // 2) * contrast
            if glow:
                row.append(color * np.array([1, 1 + 0.42 * step, 1 + 0.55 * step]) * (1 + 0.16 * step) if step < 0
                           else color + (np.array([1.0, 0.94, 0.74]) - color) * step * 0.85)
            elif step < 0:
                dark = color * (1 + 0.68 * step)
                row.append(dark + (np.array([0.16, 0.10, 0.26]) - dark) * -step * 0.28)
            else:
                row.append(color + (np.array([1.0, 0.95, 0.80]) - color) * step * 0.52)
        return row

    def table(self):
        return np.clip(np.array(self.colors), 0, 1)


def dice(*numbers, seed=0):
    """An even random number from 0 to 1 for every group of whole numbers."""
    h = np.full(np.shape(numbers[0]), seed * 374761393 + 12345, dtype=np.int64)
    for i, n in enumerate(numbers):
        h = (h ^ (np.asarray(n).astype(np.int64) * (668265263 + i * 1274126177))) & 0xFFFFFFFF
        h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65536.0


def noise(x, y, seed=0, wrap=None):
    """Smooth, from 0 to 1, with bumps one unit wide. Starts over every `wrap` bumps."""
    i, j = np.floor(x), np.floor(y)
    u, v = x - i, y - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    i1, j1 = i + 1, j + 1
    if wrap:
        i, j, i1, j1 = (np.mod(k, wrap) for k in (i, j, i1, j1))
    a = dice(i, j, seed=seed) * (1 - u) + dice(i1, j, seed=seed) * u
    b = dice(i, j1, seed=seed) * (1 - u) + dice(i1, j1, seed=seed) * u
    return a * (1 - v) + b * v


def turn(degrees, axis=2):
    a = np.radians(degrees)
    c, s = np.cos(a), np.sin(a)
    i, j = [(1, 2), (2, 0), (0, 1)][axis]
    m = np.eye(3)
    m[i, i], m[i, j], m[j, i], m[j, j] = c, -s, s, c
    return m


def along(direction):
    """A turn that takes z to this direction."""
    z = np.asarray(direction, float)
    z = z / np.linalg.norm(z)
    x = np.cross([0, 1, 0] if abs(z[1]) < 0.9 else [1, 0, 0], z)
    x /= np.linalg.norm(x)
    return np.stack([x, np.cross(z, x), z], axis=1)


class Paint:
    """What a material says about some pixels. Anything left out keeps its default."""

    def __init__(self, ramp, tone=0.0, bump=None, glow=False, keep=None):
        self.ramp, self.tone, self.bump, self.glow, self.keep = ramp, tone, bump, glow, keep


class Painter:
    def __init__(self, width, height, scale, left_top):
        """`left_top` is the place on screen, in units, of the picture's corner."""
        self.w, self.h, self.s = width, height, scale
        self.px = 1.0 / scale
        self.ramps = Ramps()
        sx = left_top[0] + (np.arange(width) + 0.5) / scale
        sy = left_top[1] + (np.arange(height) + 0.5) / scale
        self.sx, self.sy = np.meshgrid(sx, sy)
        self.corner = left_top
        shape = (height, width)
        self.depth = np.full(shape, -1e9)
        self.ramp = np.zeros(shape, int)
        self.tone = np.zeros(shape)
        self.glow = np.zeros(shape, bool)
        self.normal = np.zeros(shape + (3,))
        self.thing = np.zeros(shape, int)  # 0 is the ground.
        self.part = np.zeros(shape, int)
        self.foot = np.zeros(shape + (2,))  # Where the thing stands, for the game's kind of light.
        self.blockers = []  # Round things that throw a shadow: thing, x, y, radius, bottom, top.
        self.things = self.parts = 0
        self.base, self.at = np.eye(3), np.zeros(3)
        self.frame = self.base, self.at  # What `begin` counts from.
        self.stands_at = None

    # Placing things

    def begin(self, at, yaw=0.0, pivot=(0, 0), stands_at=None):
        """A new thing. Solids that follow are in its own coordinates, turned around `pivot`."""
        self.things += 1
        base, pivot = turn(yaw), np.array([pivot[0], pivot[1], 0.0])
        corner = np.array([at[0], at[1], at[2] if len(at) > 2 else 0.0]) + pivot - base @ pivot
        self.base, self.at = self.frame[0] @ base, self.frame[0] @ corner + self.frame[1]
        self.stands_at = np.array(stands_at, float) if stands_at is not None else (self.frame[0] @ np.array([at[0], at[1], 0.0]) + self.frame[1])[:2]
        return self.things

    @contextmanager
    def within(self):
        """Things begun in here are placed in the coordinates of the current one, and turn with it."""
        before, self.frame = self.frame, (self.base, self.at)
        yield
        self.base, self.at = self.frame
        self.frame = before

    def world(self, p):
        return self.base @ np.asarray(p, float) + self.at

    def blocks(self, x, y, radius, bottom, top):
        p = self.world([x, y, 0])
        self.blockers.append((self.things, p[0], p[1], radius, bottom + self.at[2], top + self.at[2]))

    # Solids

    def box(self, low, size, look, tilt=None, cuts=()):
        """`tilt` turns it around its middle. `cuts` are (normal, distance) in its own
        coordinates, with the middle at 0."""
        half = np.asarray(size, float) / 2
        planes = [(s * e, half[i]) for i, e in enumerate(np.eye(3)) for s in (1, -1)]
        planes += [(np.asarray(n, float), d) for n, d in cuts]
        return self._convex(np.asarray(low, float) + half, half, planes, look, tilt)

    def prism(self, low, size, look, ridge=0.5):
        """A roof with its ridge along x, `ridge` of the way through the depth."""
        half = np.asarray(size, float) / 2
        top = (ridge * 2 - 1) * half[1]
        cuts = []
        for side in (1, -1):
            n = np.array([0, 2 * half[2], (half[1] - side * top)]) * np.array([0, side, 1])
            cuts.append((n / np.linalg.norm(n), np.dot(n, [0, top, half[2]]) / np.linalg.norm(n)))
        return self.box(low, size, look, cuts=cuts)

    def _convex(self, middle, half, planes, look, tilt):
        m = self.base @ (tilt if tilt is not None else np.eye(3))
        t0 = self.world(middle)
        corners = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * half
        area = self._area(corners @ m.T + t0)
        if area is None:
            return
        o, d = self._rays(area, m, t0)
        near, far = np.full(o.shape[:-1], 1e9), np.full(o.shape[:-1], -1e9)
        face = np.zeros(o.shape[:-1], int)
        for i, (n, away) in enumerate(planes):
            speed = float(np.dot(n, d))
            gap = away - o @ n
            if abs(speed) < 1e-9:
                near = np.where(gap < 0, -1e9, near)
            elif speed > 0:
                t = gap / speed
                face = np.where(t < near, i, face)
                near = np.minimum(near, t)
            else:
                far = np.maximum(far, gap / speed)
        normals = np.array([n for n, _ in planes])
        self._put(area, near, near > far, normals[face], o, d, m, t0, look, middle, tilt)

    def ball(self, middle, radii, look, tilt=None, cuts=()):
        """An ellipsoid. `cuts` only hide pixels: they leave it open."""
        r = np.asarray(radii, float) * np.ones(3)
        m = self.base @ (tilt if tilt is not None else np.eye(3))
        t0 = self.world(middle)
        reach = np.sqrt(((m * r) ** 2).sum(axis=1))
        area = self._area(np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * reach + t0)
        if area is None:
            return
        o, d = self._rays(area, m, t0)
        a = ((d / r) ** 2).sum()
        b = ((o / r) * (d / r)).sum(axis=-1)
        c = ((o / r) ** 2).sum(axis=-1) - 1
        under = b * b - a * c
        t = (-b + np.sqrt(np.maximum(under, 0))) / a
        q = o + t[..., None] * d
        hit = under > 0
        for n, away in cuts:
            hit &= q @ np.asarray(n, float) <= away
        normal = q / r ** 2
        normal /= np.linalg.norm(normal, axis=-1, keepdims=True) + 1e-9
        self._put(area, t, hit, normal, o, d, m, t0, look, middle, tilt)

    def cone(self, low, high, r0, r1, look, squash=1.0):
        """From one point to another, with a radius at each. `squash` flattens it in y."""
        low, high = np.asarray(low, float), np.asarray(high, float)
        if high[2] < low[2] and abs((high - low)[:2]).sum() <= 1e-6:
            low, high, r0, r1 = high, low, r1, r0
        length = np.linalg.norm(high - low)
        tilt = along(high - low) if abs((high - low)[:2]).sum() > 1e-6 else np.eye(3)
        m = self.base @ tilt
        t0 = self.world(low)
        big = max(r0, r1)
        ends = np.array([self.world(low), self.world(high)])
        area = self._area(np.array([e + np.array([x, y, z]) * big for e in ends for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]))
        if area is None:
            return
        o, d = self._rays(area, m, t0)
        o2, d2 = o * np.array([1, 1 / squash, 1]), d * np.array([1, 1 / squash, 1])
        slope = (r1 - r0) / length
        rim = r0 + slope * o2[..., 2]
        a = d2[0] ** 2 + d2[1] ** 2 - (slope * d2[2]) ** 2
        b = o2[..., 0] * d2[0] + o2[..., 1] * d2[1] - rim * slope * d2[2]
        c = o2[..., 0] ** 2 + o2[..., 1] ** 2 - rim ** 2
        under = b * b - a * c
        root = np.sqrt(np.maximum(under, 0))
        best = np.full(rim.shape, -1e9)
        normal = np.zeros(rim.shape + (3,))
        for t in ((-b + root) / (a + 1e-12), (-b - root) / (a + 1e-12)):
            q = o2 + t[..., None] * d2
            ok = (under > 0) & (q[..., 2] >= 0) & (q[..., 2] <= length) & (r0 + slope * q[..., 2] >= 0) & (t > best)
            n = np.stack([q[..., 0], q[..., 1] / squash, -slope * (r0 + slope * q[..., 2])], axis=-1)
            best = np.where(ok, t, best)
            normal = np.where(ok[..., None], n, normal)
        for z, r, up in ((0, r0, -1), (length, r1, 1)):
            if abs(d[2]) < 1e-9 or up * d[2] < 0:
                continue
            t = (z - o[..., 2]) / d[2]
            q = o2 + t[..., None] * d2
            ok = (q[..., 0] ** 2 + q[..., 1] ** 2 <= r * r) & (t > best)
            best = np.where(ok, t, best)
            normal = np.where(ok[..., None], np.array([0, 0, up]), normal)
        normal = normal / (np.linalg.norm(normal, axis=-1, keepdims=True) + 1e-9)
        self._put(area, best, best > -1e8, normal, o, d, m, t0, look, low, tilt)

    def limb(self, points, radii, look):
        """Cones with a ball at every joint."""
        for p, r in zip(points, radii):
            self.ball(p, r, look)
        for i in range(len(points) - 1):
            self.cone(points[i], points[i + 1], radii[i], radii[i + 1], look)

    def ground(self, look):
        """Everywhere at z = 0. The look gets places in units."""
        p = np.stack([self.sy + self.sx / 2, self.sy - self.sx / 2, np.zeros_like(self.sx)], axis=-1)
        n = np.zeros_like(p)
        n[..., 2] = 1
        paint = look(p.reshape(-1, 3), n.reshape(-1, 3), p.reshape(-1, 3))
        self.depth[:] = 0
        self.ramp[:] = np.broadcast_to(paint.ramp, self.w * self.h).reshape(self.h, self.w)
        self.tone[:] = np.broadcast_to(paint.tone, self.w * self.h).reshape(self.h, self.w)
        self.normal[:] = n if paint.bump is None else self._bumped(n.reshape(-1, 3), paint.bump).reshape(n.shape)
        self.foot[:] = p[..., :2]

    # Pixels

    def dot(self, at, rows, inks, slack=2.5, middle=None):
        """Draws letters by hand where a point of the current thing is, unless hidden.
        `inks` maps each letter to (ramp, tone), which light from the side doesn't change."""
        p = self.world(at)
        column = int(np.floor((p[0] - p[1] - self.corner[0]) * self.s)) - (len(rows[0]) // 2 if middle is None else middle)
        row = int(np.floor(((p[0] + p[1]) / 2 - p[2] - self.corner[1]) * self.s)) - len(rows) // 2
        for y, line in enumerate(rows):
            for x, letter in enumerate(line):
                r, c = row + y, column + x
                if letter == "." or not (0 <= r < self.h and 0 <= c < self.w):
                    continue
                if self.thing[r, c] == self.things and self.depth[r, c] - p[2] <= slack:
                    self.ramp[r, c], self.tone[r, c] = inks[letter][0], inks[letter][1] + FIXED

    def positions(self):
        t = self.depth
        return np.stack([self.sy + self.sx / 2 + t, self.sy - self.sx / 2 + t, t], axis=-1)

    def _area(self, corners):
        x = (corners[:, 0] - corners[:, 1] - self.corner[0]) * self.s
        y = ((corners[:, 0] + corners[:, 1]) / 2 - corners[:, 2] - self.corner[1]) * self.s
        x0, x1 = max(0, int(x.min()) - 1), min(self.w, int(x.max()) + 2)
        y0, y1 = max(0, int(y.min()) - 1), min(self.h, int(y.max()) + 2)
        return (slice(y0, y1), slice(x0, x1)) if x0 < x1 and y0 < y1 else None

    def _rays(self, area, m, t0):
        sx, sy = self.sx[area], self.sy[area]
        o = np.stack([sy + sx / 2 - t0[0], sy - sx / 2 - t0[1], np.zeros_like(sx) - t0[2]], axis=-1)
        return o @ m, TOWARD @ m

    def _bumped(self, n, bump):
        n = n + bump
        return n / (np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9)

    def _put(self, area, t, hit, normal, o, d, m, t0, look, middle, tilt):
        self.parts += 1
        seen = hit & (t > self.depth[area] + 1e-6)
        if not seen.any():
            return
        q = o[seen] + t[seen][:, None] * d
        n = normal[seen]
        own = (q @ tilt.T if tilt is not None else q) + np.asarray(middle, float)
        paint = look(own, n, q) if callable(look) else Paint(look)
        if paint.bump is not None:
            n = self._bumped(n, paint.bump)
        count = len(q)
        keep = np.ones(count, bool) if paint.keep is None else paint.keep
        spots = np.flatnonzero(seen.ravel())[keep]
        def put(target, value):
            view = target[area]
            flat = view.reshape(-1, *view.shape[2:]).copy()
            flat[spots] = value
            view[...] = flat.reshape(view.shape)
        put(self.depth, t[seen][keep])
        put(self.ramp, np.broadcast_to(paint.ramp, count)[keep])
        put(self.tone, np.broadcast_to(np.asarray(paint.tone, float), count)[keep])
        put(self.glow, np.broadcast_to(paint.glow, count)[keep])
        put(self.normal, (n @ m.T)[keep])
        put(self.thing, self.things)
        put(self.part, self.parts)
        put(self.foot, self.stands_at)
