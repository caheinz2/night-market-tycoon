"""Turns what the painter knows about each pixel into a picture."""
import numpy as np
from PIL import Image
from painter import TONES, FIXED, noise

# As in EveningLight and SolidModel in the game.
LAMP = np.array([2.0, 1.5, 0.82])
DUSK = np.array([0.74, 0.70, 0.92])
SPILL, DETAIL = 3, 4
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32.0


def lot_light(path, x, y):
    """How much of the sky's light gives way to lamplight, from the picture the game made."""
    light = np.asarray(Image.open(path).convert("L"), float) / 255.0
    u = (x / 32.0 + SPILL) * DETAIL - 0.5
    v = (y / 32.0 + SPILL) * DETAIL - 0.5
    u, v = np.clip(u, 0, light.shape[1] - 1.001), np.clip(v, 0, light.shape[0] - 1.001)
    i, j = u.astype(int), v.astype(int)
    a, b = u - i, v - j
    return (light[j, i] * (1 - a) + light[j, i + 1] * a) * (1 - b) + (light[j + 1, i] * (1 - a) + light[j + 1, i + 1] * a) * b


def shifted(a, dy, dx):
    """The same picture moved, so that [r, c] holds what was at [r + dy, c + dx]."""
    return np.roll(a, (-dy, -dx), (0, 1))


ACROSS, UP, TOWARD = (np.array(a) / np.linalg.norm(a) for a in ((1, -1, 0), (-1, -1, 2), (1, 1, 1)))


def sides(normal, there):
    """Which way each pixel faces, as the game's EveningLight reads it: to the right on screen as red
    and up as green, with -1 to 1 as 0 to 255. How far to the viewer follows from those."""
    way = np.stack([normal @ ACROSS, normal @ UP], axis=-1)
    way /= np.maximum(1, np.linalg.norm(way, axis=-1, keepdims=True))
    way = np.where(there[..., None], way * 127.5 + 128, 0).astype(np.uint8)
    return np.dstack([way, np.zeros(there.shape, np.uint8)])


def creases(p):
    """Where things are closed in by others, and darker for it: 0 open, 1 deep in a corner."""
    at = p.positions()
    total = np.zeros(p.depth.shape)
    rings = [(1.5, 6), (3.5, 8), (7.0, 10)]
    for reach, count in rings:
        for k in range(count):
            a = 2 * np.pi * (k + 0.5 * (reach > 2)) / count
            dx, dy = int(round(np.cos(a) * reach * p.s)), int(round(np.sin(a) * reach * 0.75 * p.s))
            way = shifted(at, dy, dx) - at
            away = np.linalg.norm(way, axis=-1) + 1e-6
            rise = (way * p.normal).sum(-1) / away
            total += np.clip(rise - 0.12, 0, 1) * np.clip(1 - away / (reach * 3.0), 0, 1)
    return np.clip(total / sum(c for _, c in rings) * 3.4, 0, 1)


def edges(p):
    """Three masks: the rim of things against what is behind, lines between parts, and lit corners."""
    rim = np.zeros(p.depth.shape, bool)
    inner, corner = rim.copy(), rim.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        thing, part, depth, normal = (shifted(a, dy, dx) for a in (p.thing, p.part, p.depth, p.normal))
        nearer = p.depth - depth
        rim |= (thing != p.thing) & (nearer > 1.2) & (p.thing > 0)
        inner |= (thing == p.thing) & (part != p.part) & (nearer > 2.2)
        if (dy, dx) in ((1, 0), (0, 1), (0, -1)):
            turned = (normal * p.normal).sum(-1) < 0.55
            corner |= (thing == p.thing) & turned & (np.abs(nearer) < 2.5 / p.s + 0.6) & (p.normal[..., 2] > normal[..., 2] + 0.35)
    return rim, inner, corner


def indexed(p, tone):
    """Picks a step of each pixel's ramp."""
    return p.ramps.table()[p.ramp, _steps(tone)]


def _steps(tone):
    return np.clip(np.round(tone) + TONES // 2, 0, TONES - 1).astype(int)


def _tones(p):
    drawn = p.tone < FIXED / 2
    return drawn, np.where(drawn, p.tone - FIXED, p.tone)


def painted(p):
    """The colours of every pixel before any evening light, which the game adds."""
    return indexed(p, _painted_tone(p, [0.10, 0.50, 0.86]))


def steps(p):
    """The step of each pixel's ramp, for pictures that the game colours. Lit the same from
    both sides, as it also mirrors them."""
    return _steps(_painted_tone(p, [0.32, 0.32, 0.86]))


def _painted_tone(p, sun):
    drawn, tone = _tones(p)
    facing = (p.normal * sun).sum(-1)
    tone = tone + np.where(drawn | p.glow, 0, (facing - 0.5) * 3.2)
    dark = creases(p)
    rim, inner, corner = edges(p)
    tone = tone - np.where(p.glow | drawn, 0, dark * 2.6)
    tone = tone + np.where(corner & ~drawn & ~p.glow, 1.0, 0)
    tone = np.where(inner & ~drawn & ~p.glow, tone - 1.3, tone)
    # Coloured outlines: the thing's own darkest shades, lighter where light falls.
    tone = np.where(rim & ~drawn, np.where(p.glow, tone - 1.0, np.minimum(tone - 1.6, -1.6 + (p.normal[..., 2] > 0.6) * 0.8)), tone)
    return tone


def game_light(p, sky, light_path):
    """Version 1 and 2 of the trial: painted light, then the game's own evening light over the whole thing."""
    color = painted(p)
    at = p.positions()
    flat = p.thing == 0
    light = lot_light(light_path, np.where(flat, at[..., 0], p.foot[..., 0] + (at[..., 0] - at[..., 1] - p.foot[..., 0] + p.foot[..., 1]) / 2),
                      np.where(flat, at[..., 1], p.foot[..., 1] - (at[..., 0] - at[..., 1] - p.foot[..., 0] + p.foot[..., 1]) / 2))
    lit = color * DUSK * (sky + (LAMP - sky) * light[..., None])
    return np.where(p.glow[..., None], color, lit)


def lamp_light(p, sky, light_path, lamps, pools=1.5):
    """Version 3: every lamp lights the sides that face it, things throw shadows.
    `pools` is the number of that name in EveningLight: lower lets lamplight reach further."""
    drawn, tone = _tones(p)
    dark = creases(p)
    rim, inner, corner = edges(p)
    at = p.positions()
    up = p.normal[..., 2]
    above = tone + np.where(drawn | p.glow, 0, (p.normal @ np.array([-0.25, 0.25, 0.8]) - 0.42) * 2.4)
    above = above - np.where(p.glow | drawn, 0, dark * 2.2) + np.where(corner & ~drawn & ~p.glow, 0.8, 0)
    above = np.where(inner & ~drawn & ~p.glow, above - 1.2, above)
    above = np.where(rim & ~drawn & ~p.glow, above - 1.5, above)
    color = indexed(p, above)
    amount = lot_light(light_path, at[..., 0], at[..., 1])
    amount = amount ** (pools / 1.5)  # The picture of the light was made with 1.5.
    # Starts from the game's light, which open ground keeps but for shadows. What is turned to a lamp gets more of it,
    # what is turned away or in a shadow less.
    here, flat = np.zeros(p.depth.shape), np.full(p.depth.shape, 1e-6)
    for x, y, z, reach, strength in lamps:
        way = np.array([x, y, z]) - at
        away = np.linalg.norm(way, axis=-1) + 1e-6
        fade = strength * np.clip(1.05 - np.hypot(way[..., 0], way[..., 1]) / reach, 0, 1) ** 2
        from_ground = z / np.sqrt(way[..., 0] ** 2 + way[..., 1] ** 2 + z * z)
        faces = np.where(drawn, 0.8, np.clip((way * p.normal).sum(-1) / away, 0, 1))
        here += fade * (0.25 * from_ground + 0.75 * faces) * _open(p, at, np.array([x, y, z]), reach)
        flat += fade * from_ground
    light = amount * np.clip(here / flat, 0, 1.9)
    light = np.clip(light, 0, 1) * (1 - dark * 0.35)
    light = np.round(light * 11 + (_dither(p) - 0.5) * 0.35) / 11
    lit = color * DUSK * (sky + (LAMP * 1.05 - sky) * light[..., None])
    lit = lit / np.maximum(1, lit.max(-1, keepdims=True) ** 0.9)  # Too bright turns pale, not lemon yellow.
    return np.where(p.glow[..., None], color, lit)


def _dither(p):
    rows, columns = np.indices(p.depth.shape)
    return BAYER[rows % 4, columns % 4]


def _open(p, at, lamp, reach):
    """1 where a lamp can be seen, 0 behind what stands in its way."""
    seen = np.ones(p.depth.shape)
    for thing, x, y, radius, low, high in p.blockers:
        c = np.array([x, y])
        if np.hypot(*(c - lamp[:2])) > reach or np.hypot(*(c - lamp[:2])) < radius + 1:
            continue
        way = lamp[:2] - at[..., :2]
        square = (way ** 2).sum(-1) + 1e-6
        u = np.clip(((c - at[..., :2]) * way).sum(-1) / square, 0, 1)
        miss = np.hypot(at[..., 0] + way[..., 0] * u - x, at[..., 1] + way[..., 1] * u - y)
        height = at[..., 2] + (lamp[2] - at[..., 2]) * u
        behind = (miss < radius) & (u > 0.02) & (u < 0.98) & (height > low - 1) & (height < high) & (p.thing != thing)
        seen = np.where(behind, 0.12, seen)
    return seen


def to_palette(image, count):
    """Picks `count` colours that suit the whole scene, then uses nothing else."""
    # Lightness, and how red and how blue: a wrong hue shows as a stain, so those count for more.
    mix = np.array([[0.30, 0.59, 0.11], [1.05, -0.885, -0.165], [-0.45, -0.885, 1.335]])
    flat = np.clip(image, 0, 1).reshape(-1, 3) ** 0.8 @ mix.T
    bins, often = np.unique(np.floor(flat * 48).astype(int), axis=0, return_counts=True)
    bins, often = bins / 48.0 + 0.5 / 48, often ** 0.4  # Large areas count for more, but not for all.
    rng = np.random.default_rng(1)
    chosen = [bins[0]]
    nearest = np.full(len(bins), 1e9)
    for _ in range(count - 1):  # Start far apart, so that rare colours get a place too.
        nearest = np.minimum(nearest, ((bins - chosen[-1]) ** 2).sum(1))
        chosen.append(bins[nearest.argmax()])
    chosen = np.array(chosen)
    for _ in range(12):
        owner = ((bins[:, None] - chosen[None]) ** 2).sum(-1).argmin(1)
        for k in range(count):
            if (owner == k).any():
                chosen[k] = np.average(bins[owner == k], axis=0, weights=often[owner == k])
    out = np.empty_like(flat)
    for i in range(0, len(flat), 40000):
        part = flat[i:i + 40000]
        out[i:i + 40000] = chosen[((part[:, None] - chosen[None]) ** 2).sum(-1).argmin(1)]
    return (np.clip(out @ np.linalg.inv(mix).T, 0, 1) ** (1 / 0.8)).reshape(image.shape)


def air(image, p, at, reach, color, strength, bands=0):
    """Light in the air around a lamp, added as the game does it."""
    sx, sy = at[0] - at[1], (at[0] + at[1]) / 2 - at[2]
    away = np.hypot(p.sx - sx, p.sy - sy) / reach
    glow = strength * np.maximum(0, 1 - away) ** 2
    if bands:
        glow = np.floor(glow * bands + _dither(p)) / bands
    return image + glow[..., None] * np.array(color)


def smoke(image, p, at, color, seed, strength=0.55):
    """A few puffs that rise and thin out, in whole steps."""
    rng = np.random.default_rng(seed)
    sx, sy = at[0] - at[1], (at[0] + at[1]) / 2 - at[2]
    for i in range(9):
        part = (i + 0.3) / 9
        x = sx + np.sin(i * 1.3 + seed) * 5 * part + part * 7
        y = sy - part * 42
        r = 2.0 + part * 5.0 + rng.uniform(-0.5, 0.5)
        snap = lambda a: np.floor(a * p.s) / p.s
        away = np.hypot(p.sx - snap(x), (p.sy - snap(y)) * 1.15) / (r * (0.8 + 0.4 * noise(p.sx / 3, p.sy / 3 + i * 7, seed + i)))
        solid = strength * (1 - part) * np.where(away < 0.62, 1.0, np.where(away < 1, 0.55, 0))
        image = image * (1 - solid[..., None]) + np.array(color) * solid[..., None]
    return image


def save(image, path, enlarge=1):
    pixels = (np.clip(image, 0, 1) * 255 + 0.5).astype(np.uint8)
    picture = Image.fromarray(pixels)
    if enlarge > 1:
        picture = picture.resize((picture.width * enlarge, picture.height * enlarge), Image.NEAREST)
    picture.save(path, optimize=True)
