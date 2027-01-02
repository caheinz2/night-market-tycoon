"""The ground of the trial, as one picture. The game's own is in tools/art/ground.py."""
import shared
import numpy as np
from painter import Paint, dice, noise

DIRT, PATH, STREET, KERB, GRASS, GRAVEL, YARD = range(7)


def kinds(x, y):
    """The kind of ground in a cell."""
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
