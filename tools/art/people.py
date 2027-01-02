"""People as small figures, so they can face any way and their clothes fall the same from all sides."""
import numpy as np
from painter import FIXED, Paint, dice, noise, turn

SKIN = "eebd92"


def yaw_to(way):
    return np.degrees(np.arctan2(-way[0], way[1]))


def person(m, at, way, wear, top, bottom="4a5578", hair="2c2430", style="short", hat=None, sash="c8402f",
           pattern=None, child=False, pose="stand", holds=None, skin=SKIN, height=0.0, band=None, apron=None, look=0.0):
    """`way` is where they face in cells, `height` how high they stand or sit.
    `look` turns the head, in degrees."""
    p, ramp, px, fine = m.p, m.ramp, m.px, m.fine
    k = 0.74 if child else 1.0
    p.begin((at[0], at[1], height), yaw_to(way))
    if pose != "sit":
        p.blocks(0, 0, 3.6 * k, 0, 29 * k)
    hip, waist, chest, neck = 11.5 * k, 14.0 * k, 18.0 * k, 20.3 * k
    step = {"stand": 0.0, "left": 1.0, "right": -1.0, "sit": 0.0}[pose]
    flesh = m.plain(skin)
    cloth = _cloth(m, top, pattern)
    trousers = _cloth(m, bottom, None)
    sole = m.plain("4a362c" if wear != "yukata" else "9a6b42")

    # Legs
    w = 1.45 if child else 1.75
    if wear == "yukata":
        if pose == "sit":
            p.limb([(0, 0.5, 2.5), (0, 6.0, 2.2)], [3.4, 3.0], cloth)
            p.cone((0, 7.0, -7.0), (0, 6.6, 2.5), 2.9, 3.0, cloth, squash=0.75)
            feet = [(-1.5, 7.6, -8.6), (1.5, 7.6, -8.6)]
        else:
            p.cone((0, 0, 2.2 * k), (0, 0, waist), 3.5 * k, 3.15 * k, cloth, squash=0.86)
            feet = [(-1.5 * k, 1.0 + step * 2.2, 0.8), (1.5 * k, 1.0 - step * 2.2, 0.8)]
        for x, y, z in feet:
            p.ball((x, y, z + 0.5), (1.1, 1.9, 1.0), flesh)
            p.box((x - 1.1, y - 2.0, z - 0.8), (2.2, 4.2, 0.8), sole)
    else:
        bare = wear == "skirt" or (child and wear == "shirt")
        for side in (-1, 1):
            x = side * 1.75 * k
            if pose == "sit":
                knee, foot = (x, 6.2, 1.8), (x, 6.8, -7.6)
                p.limb([(x, 0, 1.8), knee], [w + 0.4, w + 0.1], trousers)
                p.cone(foot, knee, w * 0.8, w, flesh if bare else trousers)
            else:
                swing = side * step
                knee = (x, swing * 1.6 + 0.5 * abs(step), 6.0 * k)
                foot = (x, swing * 3.4 - (0.6 if swing < 0 else 0), 1.2 + (0.9 if swing < 0 else 0))
                p.limb([(x, 0, hip), knee], [w + 0.35, w], trousers if not (wear == "skirt") else flesh)
                p.limb([knee, foot], [w * (0.8 if bare else 1.0), w * (0.62 if bare else 0.9)], flesh if bare else trousers)
                if bare:
                    p.cone((foot[0], foot[1], foot[2]), (foot[0], foot[1], foot[2] + 1.8), 1.25, 1.2, m.plain("f4efe2"))
            p.ball((foot[0], foot[1] + 0.9, foot[2] - 0.2), (1.35, 2.3, 1.2), sole)
        if wear == "skirt":
            pleats = _pleats(m, bottom)
            if pose == "sit":
                p.limb([(0, 0, 2.2), (0, 5.8, 2.0)], [3.6, 3.5], pleats)
            else:
                p.cone((0, 0, 6.6), (0, 0, 14.2), 5.0, 2.7, pleats)
    if pose == "sit":
        shift = 2.2 - hip
        hip, waist, chest, neck = hip + shift, waist + shift, chest + shift, neck + shift

    # Body
    p.cone((0, 0, hip - 0.5), (0, 0, chest), 2.95 * k, 3.35 * k, cloth, squash=0.84)
    p.ball((0, 0, chest), (3.9 * k, 2.9 * k, 2.5 * k), cloth)
    p.cone((0, 0.2, chest + 1), (0, 0.4, neck + 1.6), 1.45 * k, 1.35 * k, flesh)
    cream = ramp("f4ecd6")
    front = 3.1 * k
    if wear == "yukata":
        p.cone((0, 0, waist - 1.5 * k), (0, 0, waist + 1.9 * k), 3.55 * k, 3.6 * k, m.plain(sash, 0.3), squash=0.9)
        if hair_is_up(style):  # A bow at the back.
            for side in (-1, 1):
                p.ball((side * 1.9 * k, -3.6 * k, waist + 0.7), (2.1 * k, 1.2, 1.7 * k), m.plain(sash, 0.5), tilt=turn(side * 20, 1))
            p.ball((0, -4.1 * k, waist + 0.6), (0.9, 1.0, 1.0), m.plain(sash, -0.8))
        else:
            p.box((-1.6, -4.0 * k, waist - 1.2), (3.2, 1.2, 2.6), m.plain(sash, 0.5))
        _line(m, [(-1.6 * k, front * 0.75, neck - 0.6), (0.5, front, waist + 2.2 * k)], cream, 0.4, 2)
        _line(m, [(1.6 * k, front * 0.75, neck - 0.6), (-0.3, front, chest - 0.8)], cream, 0.0, 2)
    elif wear == "suit":
        shirt = ramp("f6f1e6")
        for z in np.arange(chest - 1.6, neck, px * 0.8):
            half = (z - chest + 1.6) * 0.42
            for x in np.arange(-half, half + 0.01, px * 0.7):
                _spot(m, (x, front + 0.1 if z < chest + 0.5 else front * 0.8, z), shirt, 0.3)
        _line(m, [(0, front + 0.1, neck - 0.9), (0, front + 0.1, chest - 1.4)], ramp(sash), -0.4, 2)
    elif wear == "shirt" and apron is None:
        _line(m, [(0, front, neck - 1.2), (0, front, hip + 0.5)], ramp(top), -1.3, 1)
        for side in (-1, 1):
            _line(m, [(0.1 * side, front, neck - 1.3), (side * 1.7 * k, front * 0.7, neck - 0.5)], ramp(top), 1.6, 1)
        p.cone((0, 0, hip - 0.3), (0, 0, hip + 0.7), 3.05 * k, 3.05 * k, m.plain("3a2c2a"), squash=0.86)
    elif wear == "skirt":
        p.cone((0, 0, waist - 0.5), (0, 0, waist + 0.6), 2.95, 2.95, m.plain(sash), squash=0.86)
        for side in (-1, 1):
            _line(m, [(0, front, neck - 1.6), (side * 1.9, front * 0.7, neck - 0.4)], cream, 0.6, 2)
    if apron:
        half = lambda q, n, o: Paint(ramp(apron), (np.mod(q[:, 0], 2.4) < px) * -0.9 + 0.3, keep=q[:, 1] > 0.6)
        p.cone((0, 0, 4), (0, 0, chest - 0.5), 3.7, 3.55, half, squash=0.9)

    # Arms
    shoulder = chest + 0.4 * k
    lifted = {None: 0, "case": 0}.get(holds, 1)
    for side in (-1, 1):
        x = side * 4.0 * k
        if lifted and side == 1 or pose == "sit" or apron:
            elbow, hand = (x * 1.12, 1.0, shoulder - 4.3 * k), (x * 0.72, 4.3 * k, shoulder - 3.2 * k)
        else:
            sway = -side * step * 2.0
            elbow, hand = (x * 1.14, sway * 0.5, shoulder - 4.2 * k), (x * 1.06, 0.9 + sway, shoulder - 8.0 * k)
        long = wear in ("suit", "yukata")
        r = 1.35 * k
        p.limb([(x * 0.93, 0, shoulder), elbow], [r + 0.25, r], cloth)
        p.limb([elbow, hand], [r * (1.0 if long else 0.78), r * (0.9 if long else 0.7)], cloth if wear == "suit" else flesh)
        if wear == "yukata":  # Sleeves hang open below the arm.
            a, b = np.array(elbow), np.array(hand)
            c = a * 0.55 + b * 0.45
            p.ball((c[0], c[1], c[2] - 1.3 * k), (1.35 * k, 2.5 * k, 3.1 * k), cloth)
        p.ball(hand, 1.15 * k, flesh)
        if side == 1 and holds:
            _held(m, holds, hand, k)
    p.parts += 1

    # Head
    _head(m, (0, 0.5, neck + 4.3 * (0.94 if child else 1.0)), 0.94 if child else 1.0, hair, style, hat, skin, band, look)


def hair_is_up(style):
    return style in ("bun", "bob", "tails")


def _head(m, c, k, hair, style, hat, skin, band, look):
    p, ramp, fine = m.p, m.ramp, m.fine
    c = np.array(c)
    t = turn(look)
    spot = lambda x, y, z: c + t @ np.array([x, y, z]) * k
    r = np.array([3.55, 3.55, 4.25]) * k
    def face(q, n, o):
        blush = (np.hypot(np.abs(o[:, 0] / k) - 2.35, o[:, 2] / k + 1.3) < 0.95) & (o[:, 1] > 0)
        # Drawn flat, with one shade at the side and under the chin: a face this small can't take more.
        shade = (n[:, 2] < -0.62) | (n[:, 0] > 0.86) | (n[:, 0] < -0.9)
        return Paint(np.where(blush, ramp("ee9f80"), ramp(skin)), FIXED + np.where(shade, -0.8, 0.8))
    p.ball(c, r, face, tilt=t)
    for side in (-1, 1):
        p.ball(spot(side * 3.5, -0.2, -0.3), (0.7, 0.9, 1.1), m.plain(skin, -0.3))
    dark = ramp(hair)
    def strands(keep):
        def look_at(q, n, o):
            a = np.arctan2(o[:, 1], o[:, 0])
            lock = noise(a * 5, o[:, 2] / 5, 7)
            shine = np.abs(n[:, 2] - 0.72 + 0.10 * (lock - 0.5)) < (0.09 if fine else 0.13)
            value = np.where(lock > 0.62, -0.7, 0.0) + np.where(shine & (lock > 0.3), 1.7, 0) + 0.2
            return Paint(dark, value, keep=keep(o / k))
        return look_at
    fringe = lambda o: np.sin(o[:, 0] * 3.1) * 0.35
    low = {"short": -1.6, "crop": -0.9, "bob": -4.3, "bun": -1.8, "tails": -2.0}[style]
    line = {"short": 2.3, "crop": 2.8, "bob": 2.0, "bun": 2.5, "tails": 2.0}[style]
    def covers(o):
        opened = (o[:, 1] > (1.0 if style == "bob" else 0.1)) & (o[:, 2] < line + fringe(o)) & ((style != "bob") | (np.abs(o[:, 0]) < 2.75))
        return ~opened & (o[:, 2] > low - 0.3 * o[:, 1])
    swell = {"crop": 1.05, "bob": 1.17}.get(style, 1.12)
    p.ball(c + np.array([0, -0.15, 0.15]) * k, r * np.array([swell, swell, 1.09]), strands(covers), tilt=t)
    everywhere = lambda o: np.ones(len(o), bool)
    if style == "bun":
        p.ball(spot(0, -1.9, 4.6), np.array([2.3, 2.2, 1.9]) * k, strands(everywhere))
        p.ball(spot(1.5, -0.6, 4.3), 0.75, m.plain("e0503c", 1.0))
        if fine:
            p.cone(spot(-3.2, -1.2, 5.4), spot(2.8, -2.4, 4.4), 0.3, 0.3, m.plain("d9a63f", 0.8))
    if style == "tails":
        for side in (-1, 1):
            p.ball(spot(side * 3.9, -1.2, -1.4), np.array([1.3, 1.4, 2.5]) * k, strands(everywhere))
            p.ball(spot(side * 3.8, -1.0, 0.9), 0.85, m.plain("e0503c", 0.8))
    if hat:
        straw = hat == "d8c08a"
        weave = (lambda q, n, o: Paint(ramp(hat), 0.4 - 1.0 * (np.mod(np.hypot(o[:, 0], o[:, 1]), 4 * m.px) < m.px))) if straw and fine else m.plain(hat, 0.3)
        p.cone(spot(0, 0.2, 1.9), spot(0, 0.2, 2.6), 5.3 * k, 5.1 * k, weave)
        p.cone(spot(0, 0, 2.5), spot(0, 0, 3.7), 3.75 * k, 3.7 * k, m.plain("3b2f3a"))
        p.cone(spot(0, 0, 3.7), spot(0, 0, 5.6), 3.7 * k, 3.1 * k, m.plain(hat, 0.3))
        p.ball(spot(0, 0, 5.5), np.array([3.1, 3.1, 0.9]) * k, m.plain(hat, 0.5))
        p.ball(spot(0, 0.2, 6.4), np.array([1.1, 2.4, 0.5]) * k, m.plain(hat, -1.0))
    if band == "towel":
        twist = lambda q, n, o: Paint(ramp("f6f0e2"), np.where(np.sin(np.arctan2(o[:, 1], o[:, 0]) * 9 + o[:, 2] * 2) > 0.3, 0.7, -0.9))
        p.cone(spot(0, 0, 0.9), spot(0, 0, 2.6), 4.12, 3.75, twist)
        p.ball(spot(1.2, 4.0, 2.0), 0.95, m.plain("f6f0e2", 0.6))
    if band == "scarf":  # Over the hair, tied in the neck.
        def wrapped(q, n, o):
            a, z = o[:, 0] / k, o[:, 2] / k
            keep = ((o[:, 1] < 0.4 * k) & (z > -2.2 - 0.5 * np.abs(a) / 3)) | (z > 2.5 - 0.06 * a * a)
            return Paint(ramp("8db4e2"), np.where(noise(a / 1.6, z / 2.5, 5) > 0.62, -0.6, 0.5), keep=keep)
        p.ball(c + np.array([0, -0.2, 0.3]) * k, r * np.array([1.24, 1.22, 1.15]), wrapped, tilt=t)
        for side in (-1, 1):
            p.ball(spot(side * 1.1, -4.6, -2.6), np.array([1.3, 0.8, 0.9]) * k, m.plain("8db4e2", 0.4))
    if band == "cap":
        p.cone(spot(0, 0, 1.6), spot(0, 0, 4.6), 4.1, 4.2, m.plain("f4f0e8", 0.1))
        p.ball(spot(0, 0, 4.6), (4.2, 4.2, 1.2), m.plain("f4f0e8", 0.5))
    p.parts += 1
    white, black = (ramp("fbf6ee"), 1.5), (ramp("2a1a22"), -1.0)
    brow, mouth = (ramp(hair), 0.3), (ramp("a8443c"), 0.0)
    for side in (-1, 1):
        if fine:
            p.dot(spot(side * 1.62, 3.0, -0.55), ["wk", "kk", "kk"], {"k": black, "w": white}, slack=1.5)
            p.dot(spot(side * 1.75, 2.9, 1.1), ["bbb"], {"b": brow}, slack=1.2)
        else:
            p.dot(spot(side * 1.5, 3.1, -0.35), ["k", "k"], {"k": black}, slack=1.6)
    if fine:
        p.dot(spot(0, 3.6, -1.35), ["n"], {"n": (ramp(skin), -0.9)}, slack=1.5)
        p.dot(spot(0, 3.2, -2.5), ["mmm"], {"m": mouth}, slack=1.5)
    else:
        p.dot(spot(0, 3.2, -2.3), ["m"], {"m": (ramp("b05a4c"), -0.3)}, slack=1.6)


def _spot(m, at, ramp, tone):
    m.p.dot(at, ["x"], {"x": (ramp, tone)}, slack=1.4)


def _line(m, points, ramp, tone, width):
    a, b = np.array(points[0]), np.array(points[1])
    count = max(2, int(np.linalg.norm(b - a) * m.p.s * 1.6))
    for i in range(count + 1):
        row = "x" * (width if m.fine else 1)
        m.p.dot(a + (b - a) * i / count, [row], {"x": (ramp, tone)}, slack=1.4)


def _held(m, what, hand, k):
    p, (x, y, z) = m.p, hand
    if what == "case":
        p.box((x - 0.9, y - 3.6, z - 6.2), (1.8, 7.2, 5.0), m.wood("7a4a2c", 1, 9, 0.2))
        p.box((x - 0.4, y - 1, z - 1.2), (0.8, 2.0, 0.9), m.plain("3a2620"))
    elif what == "skewer":
        p.cone((x, y, z - 1.5), (x - 1.2, y + 1.2, z + 7), 0.3, 0.3, m.plain("ecd29a", 0.8))
        for i, code in enumerate(("9a5226", "9a5226", "8fa850", "9a5226")):
            t = (i + 1.2) / 5
            p.ball((x - 1.2 * t, y + 1.2 * t, z - 1.5 + 8.5 * t), (1.15, 1.15, 0.9), m.plain(code, 0.4))
    elif what == "fan":  # An uchiwa, the flat round kind.
        p.cone((x, y, z - 1), (x - 0.5, y + 0.6, z + 3), 0.35, 0.35, m.plain("d9b56c", 0.5))
        def painted(q, n, o):
            a, b = o[:, 0], o[:, 2]
            sun = np.hypot(a + 0.4, b - 0.5) < 1.5
            rib = m.fine & (np.abs(np.mod(np.arctan2(a, b + 4.2) * 9, 1) - 0.5) < 0.09)
            return Paint(np.where(sun, m.ramp("d8452f"), m.ramp("f6efd9")), 0.5 - 0.8 * rib)
        p.ball((x - 0.7, y + 0.9, z + 5.2), (3.1, 0.5, 2.9), painted)
    elif what == "bowl":
        p.cone((x - 2.4, y + 0.4, z - 0.2), (x - 2.4, y + 0.4, z + 2.0), 1.3, 2.6, m.plain("f4efe6", 0.3))
        p.cone((x - 2.4, y + 0.4, z + 2.0), (x - 2.4, y + 0.4, z + 2.2), 2.2, 2.2, m.plain("e3b65a", 0.5))
        p.cone((x - 1.6, y, z + 2), (x - 0.2, y - 1, z + 5), 0.28, 0.28, m.plain("b0463a", 0.8))
    elif what == "fish":  # A goldfish in a bag of water, hanging from its string.
        p.cone((x, y, z - 2.6), (x, y, z), 0.25, 0.25, m.plain("d8452f", 0.6))
        water = m.ramp("a9dcec")
        def bag(q, n, o):
            fish = np.hypot((o[:, 0] - o[:, 1]) / 2.0, (o[:, 2] + 0.5) / 0.8) < 0.75
            return Paint(np.where(fish, m.ramp("ff6a2a"), water), 0.5 + 1.3 * (n[:, 2] > 0.75) - 0.8 * (n[:, 2] < -0.3))
        p.ball((x, y, z - 4.8), (1.9, 1.9, 2.4), bag)


def _cloth(m, code, pattern):
    """`pattern` is (kind, colour)."""
    ramp, px = m.ramp(code), m.px
    other = m.ramp(pattern[1]) if pattern else 0
    def look(q, n, o):
        a = np.arctan2(q[:, 1], q[:, 0]) * 3.4
        z = q[:, 2]
        fold = noise(a / 1.7, z / 7 + q[:, 0] * 0.1, 3)
        value = np.where(fold > 0.66, 0.7, np.where(fold < 0.34, -0.8, 0.0))
        if not pattern:
            return Paint(ramp, value)
        if pattern[0] == "stripes":
            on = np.mod(a, 1.9) < (0.7 if m.fine else 0.95)
        elif pattern[0] == "flowers":
            i, j = np.floor(a / 3.2), np.floor(z / 3.2)
            u = a - (i + 0.3 + 0.4 * dice(i, j, seed=1)) * 3.2
            v = z - (j + 0.3 + 0.4 * dice(i, j, seed=2)) * 3.2
            away = np.hypot(u, v)
            petals = 1.05 + 0.3 * np.cos(np.arctan2(v, u) * 5) if m.fine else 0.85
            on = (away < petals) & ~((away < 0.35) & m.fine)
        else:  # dots
            i, j = np.floor(a / 2.1), np.floor(z / 2.1)
            on = np.hypot(np.mod(a + (j % 2) * 1.05, 2.1) - 1.05, np.mod(z, 2.1) - 1.05) < 0.62
        return Paint(np.where(on, other, ramp), value)
    return look


def _pleats(m, code):
    ramp = m.ramp(code)
    def look(q, n, o):
        a = np.arctan2(q[:, 1], q[:, 0]) * 14 / np.pi
        u = np.mod(a, 2.0) / 2
        return Paint(ramp, np.where(u < 0.3, -1.2, np.where(u > 0.75, 0.8, 0.1)))
    return look
