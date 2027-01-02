"""People as small figures, so they can face any way and their clothes fall the same from all sides."""
import numpy as np
from painter import FIXED, Paint, dice, noise, turn

SKIN = "eebd92"


def yaw_to(way):
    return np.degrees(np.arctan2(-way[0], way[1]))


def person(m, at, way, wear, top, bottom="4a5578", hair="2c2430", style="short", hat=None, band=None, look=0.0,
           skin=SKIN, height=0.0, child=False, pose="stand", **clothes):
    """`way` is where they face in cells, `height` how high they stand or sit.
    `look` turns the head, in degrees. The rest is for `body`."""
    m.p.begin((at[0], at[1], height), yaw_to(way))
    joints = body(m, wear, top, bottom, skin=skin, child=child, pose=pose, bow=hair_is_up(style), **clothes)
    size = 0.94 if child else 1.0
    head(m, joints["head"], size, hair, style, hat, skin, band, look)


def body(m, wear, top, bottom="4a5578", sash="c8402f", pattern=None, child=False, pose="stand", holds=None, skin=SKIN,
         apron=None, bow=False, carries=None, arm="down", mirror=False, tall=1.0, wide=1.0, lean=0.0, shoe=None, geta=False):
    """Everything below the head, at the middle of the current thing and facing its y.
    `holds` is what their right hand holds up, and `carries` what is always in the left one. `arm` is
    "down", "hold" or "bite". `mirror` swaps the hands. `lean` is how far the neck is ahead of the hips.
    Gives where the head and the right hand are."""
    p, ramp, px, fine = m.p, m.ramp, m.px, m.fine
    k = (0.74 if child else 1.0) * tall
    b = k * wide
    if pose != "sit":
        p.blocks(0, 0, 3.6 * k, 0, 29 * k)
    hip, waist, chest, neck = 11.5 * k, 14.0 * k, 18.0 * k, 20.3 * k
    step = {"stand": 0.0, "left": 1.0, "right": -1.0, "sit": 0.0}[pose]
    flesh = m.plain(skin)
    cloth = _cloth(m, top, pattern if wear != "pinafore" else None)
    robe = wear in ("yukata", "jinbei")
    trousers = _cloth(m, bottom, pattern if wear == "jinbei" else None)
    sole = m.plain(shoe or ("4a362c" if not robe else "9a6b42"))
    skirted = wear in ("skirt", "dress", "sailor", "pinafore")

    # Legs
    w = 1.45 if child else 1.75 * (0.5 + wide / 2)
    if wear == "yukata":
        if pose == "sit":
            p.limb([(0, 0.5, 2.5), (0, 6.0, 2.2)], [3.4 * b / k, 3.0], cloth)
            p.cone((0, 7.0, -7.0), (0, 6.6, 2.5), 2.9, 3.0, cloth, squash=0.75)
            feet = [(-1.5, 7.6, -7.6 if geta else -8.6), (1.5, 7.6, -7.6 if geta else -8.6)]
        else:
            p.cone((0, 0, 2.2 * k), (0, 0, waist), 3.5 * b, 3.15 * b, cloth, squash=0.86)
            rise = 2.0 if geta else 0.8
            feet = [(-1.5 * k, 1.0 + step * 2.2, rise), (1.5 * k, 1.0 - step * 2.2, rise)]
        for x, y, z in feet:
            p.ball((x, y, z + 0.5), (1.1, 1.9, 1.0), flesh)
            p.box((x - 1.1, y - 2.0, z - 0.8), (2.2, 4.2, 0.8), sole)
            if geta:  # Boards on two teeth, with a strap.
                for tooth in (-1.2, 1.0):
                    p.box((x - 1.1, y + tooth, z - 2.0), (2.2, 0.9, 1.3), sole)
                p.ball((x, y + 0.7, z + 1.3), (1.0, 0.5, 0.4), m.plain(sash, 0.4))
    else:
        bare = skirted or wear in ("shorts", "jinbei") or (child and wear == "shirt")
        for side in (-1, 1):
            x = side * 1.75 * b
            if pose == "sit":
                knee, foot = (x, 6.2, 1.8), (x, 6.8, -7.6)
                p.limb([(x, 0, 1.8), knee], [w + 0.4, w + 0.1], trousers)
                p.cone(foot, knee, w * 0.8, w, flesh if bare else trousers)
            else:
                swing = side * step
                knee = (x, swing * 1.6 + 0.5 * abs(step), 6.0 * k)
                foot = (x, swing * 3.4 - (0.6 if swing < 0 else 0), 1.2 + (0.9 if swing < 0 else 0))
                p.limb([(x, 0, hip), knee], [w + 0.35, w], trousers if not skirted else flesh)
                p.limb([knee, foot], [w * (0.8 if bare else 1.05), w * (0.62 if bare else 1.05)], flesh if bare else trousers)
                if bare and not robe:
                    p.cone((foot[0], foot[1], foot[2]), (foot[0], foot[1], foot[2] + 1.8), 1.25, 1.2, m.plain("f4efe2"))
            p.ball((foot[0], foot[1] + 0.9, foot[2] - 0.2), (1.35, 2.3, 1.2), sole)
        if skirted:
            flared = cloth if wear == "dress" else _pleats(m, bottom)
            if pose == "sit":
                p.limb([(0, 0, 2.2), (0, 5.8, 2.0)], [3.6, 3.5], flared)
            else:
                p.cone((0, 0, 6.6 * k), (0, 0, 14.2 * k), 5.0 * b, 2.7 * b, flared)
    if pose == "sit":
        shift = 2.2 - hip
        hip, waist, chest, neck = hip + shift, waist + shift, chest + shift, neck + shift
    ahead = lambda z: lean * np.clip((z - hip) / (neck - hip), 0, 1.3)
    on = lambda x, y, z: (x, y + ahead(z), z)

    # Body
    p.cone((0, 0, hip - 0.5), on(0, 0, chest), 2.95 * b, 3.35 * b, cloth, squash=0.84)
    p.ball(on(0, 0, chest), (3.9 * b, 2.9 * b, 2.5 * k), cloth)
    p.cone(on(0, 0.2, chest + 1), on(0, 0.4, neck + 1.6), 1.45 * k, 1.35 * k, flesh)
    cream = ramp("f4ecd6")
    front = 3.1 * b
    if robe:
        if wear == "yukata":
            p.cone(on(0, 0, waist - 1.5 * k), on(0, 0, waist + 1.9 * k), 3.55 * b, 3.6 * b, m.plain(sash, 0.3), squash=0.9)
        if wear == "yukata" and bow:  # A bow at the back.
            for side in (-1, 1):
                p.ball(on(side * 1.9 * k, -3.6 * b, waist + 0.7), (2.1 * k, 1.2, 1.7 * k), m.plain(sash, 0.5), tilt=turn(side * 20, 1))
            p.ball(on(0, -4.1 * b, waist + 0.6), (0.9, 1.0, 1.0), m.plain(sash, -0.8))
        elif wear == "yukata":
            p.box(on(-1.6, -4.0 * b, waist - 1.2), (3.2, 1.2, 2.6), m.plain(sash, 0.5))
        _line(m, [on(-1.6 * k, front * 0.75, neck - 0.6), on(0.5, front, waist + 2.2 * k)], cream, 0.4, 2)
        _line(m, [on(1.6 * k, front * 0.75, neck - 0.6), on(-0.3, front, chest - 0.8)], cream, 0.0, 2)
    elif wear == "suit":
        shirt = ramp("f6f1e6")
        for z in np.arange(chest - 1.6, neck, px * 0.8):
            half = (z - chest + 1.6) * 0.42
            for x in np.arange(-half, half + 0.01, px * 0.7):
                _spot(m, on(x, front + 0.1 if z < chest + 0.5 else front * 0.8, z), shirt, 0.3)
        _line(m, [on(0, front + 0.1, neck - 0.9), on(0, front + 0.1, chest - 1.4)], ramp(sash), -0.4, 2)
    elif wear in ("shirt", "shorts") and apron is None:
        _line(m, [on(0, front, neck - 1.2), on(0, front, hip + 0.5)], ramp(top), -1.3, 1)
        for side in (-1, 1):
            _line(m, [on(0.1 * side, front, neck - 1.3), on(side * 1.7 * k, front * 0.7, neck - 0.5)], ramp(top), 1.6, 1)
        p.cone((0, 0, hip - 0.3), on(0, 0, hip + 0.7), 3.05 * b, 3.05 * b, m.plain("3a2c2a"), squash=0.86)
    elif wear == "sailor":  # A square collar over the shoulders, and a scarf.
        collar = m.plain(bottom, 0.6)
        flap = lambda q, n, o: Paint(ramp(bottom), np.where((np.abs(o[:, 2] + 1.6) < px * 0.6) & fine, 3.0, 0.6), keep=(o[:, 1] < 0) | (o[:, 2] > 1.0 * k))
        p.ball(on(0, -0.1, chest + 0.1), (4.15 * b, 3.3 * b, 2.75 * k), flap)
        for side in (-1, 1):
            _line(m, [on(side * 1.9 * k, front * 0.8, neck - 0.5), on(0, front + 0.3, chest - 1.2)], ramp(bottom), 0.6, 2)
        p.ball(on(0, front + 0.3, chest - 1.8), (1.0, 0.7, 1.0), m.plain(sash, 0.6))
        _line(m, [on(0, front + 0.4, chest - 2), on(0, front + 0.2, waist)], ramp(sash), 0.3, 2)
    elif skirted:
        p.cone((0, 0, waist - 0.5), on(0, 0, waist + 0.6), 2.95 * b, 2.95 * b, m.plain(sash), squash=0.86)
        for side in (-1, 1):
            _line(m, [on(0, front, neck - 1.6), on(side * 1.9 * k, front * 0.7, neck - 0.4)], cream, 0.6, 2)
            if wear == "pinafore":
                for y in (front, -front):
                    _line(m, [on(side * 1.5 * k, y, waist), on(side * 1.7 * k, y * 0.85, chest + 1.0)], ramp(bottom), 0.3, 2)
    if apron:
        half = lambda q, n, o: Paint(ramp(apron), (np.mod(q[:, 0], 2.4) < px) * -0.9 + 0.3, keep=q[:, 1] > 0.6)
        p.cone((0, 0, 4), on(0, 0, chest - 0.5), 3.7 * b, 3.55 * b, half, squash=0.9)

    # Arms
    shoulder = chest + 0.4 * k
    right = -1 if mirror else 1
    if holds and arm == "down":
        arm = "hold" if holds != "case" else "down"
    hands = {}
    for side in (-1, 1):
        x = side * 4.0 * b
        raised = arm if side == right else {"fan": "hold", "stick": "lean"}.get(carries, "down")
        if raised == "down" and (pose == "sit" or apron):
            raised = "hold"
        if raised == "hold":
            elbow, hand = (x * 1.12, 1.0, shoulder - 4.3 * k), (x * 0.72, 4.3 * k, shoulder - 3.2 * k)
        elif raised == "bite":
            elbow, hand = (x * 1.2, 2.2, shoulder - 3.0 * k), (x * -0.2, 4.9 * k, shoulder + 0.9 * k)
        elif raised == "lean":
            elbow, hand = (x * 1.12, 1.4, shoulder - 4.0 * k), (x * 1.05, 4.6 * k, shoulder - 5.6 * k)
        else:
            sway = -side * step * (2.0 if carries in (None, "satchel") else 0.8)
            elbow, hand = (x * 1.14, sway * 0.5, shoulder - 4.2 * k), (x * 1.06, 0.9 + sway, shoulder - 8.0 * k)
        elbow, hand = on(*elbow), on(*hand)
        long = wear in ("suit", "yukata")
        r = 1.35 * k
        p.limb([on(x * 0.93, 0, shoulder), elbow], [r + 0.25, r], cloth)
        p.limb([elbow, hand], [r * (1.0 if long else 0.78), r * (0.9 if long else 0.7)], cloth if wear == "suit" else flesh)
        if wear == "yukata":  # Sleeves hang open below the arm.
            a, c = np.array(elbow), np.array(hand)
            c = a * 0.55 + c * 0.45
            p.ball((c[0], c[1], c[2] - 1.3 * k), (1.35 * k, 2.5 * k, 3.1 * k), cloth)
        p.ball(hand, 1.15 * k, flesh)
        if side == right and holds:
            _held(m, holds, hand, k)
        if side != right and carries:
            _carried(m, carries, hand, k, side, shoulder, hip, b, on)
        hands[side] = hand
    p.parts += 1
    return {"head": on(0, 0.5, neck + 4.3 * (0.94 if child else 1.0)), "hand": hands[right]}


def hair_is_up(style):
    return style in ("bun", "bob", "tails")


def head(m, c, k, hair, style="short", hat=None, skin=SKIN, band=None, look=0.0, glasses=False, hat_band="3b2f3a", tint="8db4e2"):
    """`c` is its middle, and `tint` the colour of what is tied around it."""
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
    def strands(keep, curls=False):
        def look_at(q, n, o):
            a = np.arctan2(o[:, 1], o[:, 0])
            lock = noise(a * (3.2 if curls else 5), o[:, 2] / (1.3 if curls else 5), 7)
            shine = np.abs(n[:, 2] - 0.72 + 0.10 * (lock - 0.5)) < (0.09 if fine else 0.13)
            value = np.where(lock > 0.62, -0.7, 0.0) + np.where(shine & (lock > 0.3), 1.7, 0) + 0.2
            if curls:
                value = np.where(lock > 0.55, 1.1, np.where(lock < 0.38, -0.9, 0.0))
            return Paint(dark, value, keep=keep(o / k))
        return look_at
    fringe = lambda o: np.sin(o[:, 0] * 3.1) * 0.35
    low = {"short": -1.6, "crop": -0.9, "bob": -4.3, "bun": -1.8, "tails": -2.0, "perm": -3.0, "low": -3.0, "braids": -2.2,
           "pony": -1.8, "bald": -1.9, "part": -1.5}[style]
    line = {"short": 2.3, "crop": 2.8, "bob": 2.0, "bun": 2.5, "tails": 2.0, "perm": 2.4, "low": 2.3, "braids": 2.2,
            "pony": 2.2, "bald": 9.0, "part": 2.9}[style]
    def covers(o):
        wide = style in ("bob", "perm")
        edge = line + (fringe(o) if style not in ("part", "low") else 0.35 * (o[:, 0] - 1.0) * (style == "part"))
        opened = (o[:, 1] > (1.0 if wide else 0.1)) & (o[:, 2] < edge) & (~np.array(wide) | (np.abs(o[:, 0]) < 2.75))
        if style == "bald":
            opened = opened | (o[:, 2] > 1.6)
        return ~opened & (o[:, 2] > low - 0.3 * o[:, 1])
    swell = {"crop": 1.05, "bob": 1.17, "perm": 1.25, "bald": 1.06, "low": 1.08, "part": 1.1}.get(style, 1.12)
    p.ball(c + np.array([0, -0.15, 0.15]) * k, r * np.array([swell, swell, 1.14 if style == "perm" else 1.09]), strands(covers, style == "perm"), tilt=t)
    everywhere = lambda o: np.ones(len(o), bool)
    if style == "bun":
        p.ball(spot(0, -1.9, 4.6), np.array([2.3, 2.2, 1.9]) * k, strands(everywhere))
        p.ball(spot(1.5, -0.6, 4.3), 0.75, m.plain("e0503c", 1.0))
        if fine:
            p.cone(spot(-3.2, -1.2, 5.4), spot(2.8, -2.4, 4.4), 0.3, 0.3, m.plain("d9a63f", 0.8))
    if style == "low":
        p.ball(spot(-0.3, -3.6, 3.3), np.array([2.3, 2.1, 2.0]) * k, strands(everywhere))
    if style == "perm":  # Short waves that stand out at the sides.
        for side in (-1, 1):
            for y, z in ((0.6, -2.7), (-1.6, -3.2), (-0.2, -0.4), (-3.2, -3.0)):
                p.ball(spot(side * (3.9 if y > -3 else 1.6), y, z), np.array([1.35, 1.5, 1.35]) * k, strands(everywhere, True))
    if style == "tails":
        for side in (-1, 1):
            p.ball(spot(side * 3.9, -1.2, -1.4), np.array([1.3, 1.4, 2.5]) * k, strands(everywhere))
            p.ball(spot(side * 3.8, -1.0, 0.9), 0.85, m.plain("e0503c", 0.8))
    if style == "braids":
        for side in (-1, 1):
            for i in range(4):
                p.ball(spot(side * (3.7 + 0.1 * i), -0.6 + 0.3 * i, -2.4 - 1.5 * i), np.array([1.05, 1.05, 1.0]) * k, strands(everywhere))
            p.ball(spot(side * 4.0, 0.5, -8.0), 0.7, m.plain("3b2f3a", 0.8))
    if style == "pony":
        p.ball(spot(0, -4.0, 1.9), 0.95, m.plain("e0503c", 0.8))
        p.limb([spot(0, -4.9, 1.6), spot(0, -5.8, -1.6)], [1.5 * k, 0.9 * k], strands(everywhere))
    if hat in ("school", "ball", "flat"):
        brow_up = 0.9 if hat == "flat" else 0.0  # It is wide, and would hide the eyes.
        code = {"school": "2e2c38", "ball": tint, "flat": tint}[hat]
        deep = {"school": 4.1, "ball": 3.9, "flat": 4.5}[hat]
        p.cone(spot(0, 0, 1.7 + brow_up), spot(0, 0, 3.3 + brow_up), 4.05 * k, 4.1 * k, m.plain(code, -0.6))
        p.ball(spot(0, 0.1 if hat != "flat" else -0.3, 3.3 + brow_up), np.array([deep, deep + 0.2, {"school": 1.9, "ball": 2.5, "flat": 1.6}[hat]]) * k, m.plain(code, 0.5))
        p.ball(spot(0, 3.9 - brow_up, 1.9 + brow_up), np.array([2.9, 2.2 - brow_up, 0.55]) * k, m.plain("231f2a" if hat == "school" else code, 0.3 if hat == "school" else -0.5))
        if hat == "school":
            p.ball(spot(0, 4.1, 3.0), 0.75, m.plain("e6b84a", 1.5))
    elif hat:
        straw = hat == "d8c08a" or hat == "sun"
        code = "d8c08a" if hat == "sun" else hat
        brim = 6.3 if hat == "sun" else 5.3
        weave = (lambda q, n, o: Paint(ramp(code), 0.4 - 1.0 * (np.mod(np.hypot(o[:, 0], o[:, 1]), 4 * m.px) < m.px))) if straw and fine else m.plain(code, 0.3)
        p.cone(spot(0, 0.2, 1.9), spot(0, 0.2, 2.6), brim * k, (brim - 0.2) * k, weave)
        p.cone(spot(0, 0, 2.5), spot(0, 0, 3.7), 3.75 * k, 3.7 * k, m.plain(hat_band))
        p.cone(spot(0, 0, 3.7), spot(0, 0, 5.6), 3.7 * k, 3.1 * k, m.plain(code, 0.3))
        p.ball(spot(0, 0, 5.5), np.array([3.1, 3.1, 0.9]) * k, m.plain(code, 0.5))
        if not straw or hat == "d8c08a":
            p.ball(spot(0, 0.2, 6.4), np.array([1.1, 2.4, 0.5]) * k, m.plain(code, -1.0))
    if band == "towel":
        twist = lambda q, n, o: Paint(ramp("f6f0e2"), np.where(np.sin(np.arctan2(o[:, 1], o[:, 0]) * 9 + o[:, 2] * 2) > 0.3, 0.7, -0.9))
        p.cone(spot(0, 0, 0.9), spot(0, 0, 2.6), 4.12, 3.75, twist)
        p.ball(spot(1.2, 4.0, 2.0), 0.95, m.plain("f6f0e2", 0.6))
    if band == "hair":  # A wide hair band, from ear to ear.
        p.ball(c + np.array([0, -0.15, 0.15]) * k, r * np.array([1.24, 1.24, 1.17]),
               lambda q, n, o: Paint(ramp(tint), 0.6, keep=(np.abs(o[:, 1] / k + 0.2) < 0.75) & (o[:, 2] > -0.5)), tilt=t)
    if band == "scarf":  # Over the hair, tied in the neck.
        def wrapped(q, n, o):
            a, z = o[:, 0] / k, o[:, 2] / k
            keep = ((o[:, 1] < 0.4 * k) & (z > -2.2 - 0.5 * np.abs(a) / 3)) | (z > 2.5 - 0.06 * a * a)
            return Paint(ramp(tint), np.where(noise(a / 1.6, z / 2.5, 5) > 0.62, -0.6, 0.5), keep=keep)
        p.ball(c + np.array([0, -0.2, 0.3]) * k, r * np.array([1.24, 1.22, 1.15]), wrapped, tilt=t)
        for side in (-1, 1):
            p.ball(spot(side * 1.1, -4.6, -2.6), np.array([1.3, 0.8, 0.9]) * k, m.plain(tint, 0.4))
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
            if glasses:
                p.dot(spot(side * 1.62, 3.0, -0.55), ["ggggg", "gwkwg", "gwkwg", ".ggg."], {"g": (ramp("4a362c"), 0.9), "w": white, "k": black}, slack=1.8)
        else:
            p.dot(spot(side * 1.5, 3.1, -0.35), ["k", "k"], {"k": black}, slack=1.6)
    if fine:
        p.dot(spot(0, 3.6, -1.35), ["n"], {"n": (ramp(skin), -0.9)}, slack=1.5)
        p.dot(spot(0, 3.2, -2.5), ["mmm"], {"m": mouth}, slack=1.5)
    else:
        p.dot(spot(0, 3.2, -2.3), ["m"], {"m": (ramp("b05a4c"), -0.3)}, slack=1.6)


def _carried(m, what, hand, k, side, shoulder, hip, b, on):
    """What goes out with someone, as opposed to what they buy."""
    p, (x, y, z) = m.p, hand
    if what in ("case", "fan"):
        _held(m, what, hand, k)
    elif what == "basket":  # Woven, for the shopping.
        weave = lambda q, n, o: Paint(m.ramp("c79a58"), np.where((np.floor(q[:, 1] / 1.1) + np.floor(q[:, 2] / 1.1)) % 2 > 0, 0.7, -0.7))
        p.box((x - 1.4, y - 3.0, z - 6.6), (2.8, 6.0, 3.6), weave)
        for end in (-2.4, 2.4):
            p.cone((x, y + end, z - 3.2), (x, y, z), 0.35, 0.35, m.plain("8a5a34", 0.6))
        p.ball((x, y + 1.0, z - 2.8), (1.3, 1.6, 1.1), m.plain("8fa850", 0.4))
    elif what == "handbag":
        p.box((x - 0.9, y - 2.1, z - 4.8), (1.8, 4.2, 3.0), m.plain("7a3b36", 0.4))
        for end in (-1.4, 1.4):
            p.cone((x, y + end, z - 1.9), (x, y, z), 0.3, 0.3, m.plain("7a3b36", -0.4))
        p.ball((x, y, z - 1.9), 0.5, m.plain("e6b84a", 1.0))
    elif what == "pouch":  # A cloth bag closed with a string, for a yukata.
        p.cone((x, y, z - 1.6), (x, y, z), 0.3, 0.3, m.plain("f4ecd6", 0.4))
        p.ball((x, y, z - 3.2), (1.6, 1.6, 1.8), m.plain("sash", 0.3) if "sash" in getattr(m.ramp, "slots", ()) else m.plain("c8402f", 0.3))
    elif what == "stick":
        p.cone((x, y + 0.6, 0), (x, y + 0.2, z + 1.0), 0.42, 0.42, m.plain("8a5a34", 0.5))
        p.ball((x, y - 0.4, z + 1.2), (0.6, 1.4, 0.6), m.plain("8a5a34", 0.6))
    elif what == "satchel":  # White canvas, on a strap over the other shoulder.
        canvas = m.plain("e4dcc4", 0.2)
        p.box((side * 4.1 * b - 0.9, -2.4, hip - 3.6), (1.8, 4.8, 4.2), canvas)
        for y_at in (1, -1):
            _line(m, [on(-side * 2.6 * b, y_at * 2.0 * b, shoulder + 1.0), on(0, y_at * 3.2 * b, shoulder - 3.0), ], m.ramp("e4dcc4"), -0.2, 2)
            _line(m, [on(0, y_at * 3.2 * b, shoulder - 3.0), on(side * 3.2 * b, y_at * 1.8 * b, hip + 0.6)], m.ramp("e4dcc4"), -0.2, 2)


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
        elif pattern[0] == "hoops":
            on = np.mod(z, 2.6 if m.fine else 3.0) < (1.1 if m.fine else 1.5)
        elif pattern[0] == "check":
            on = (np.mod(a, 2.4) < 0.6) | (np.mod(z, 2.4) < 0.6) if m.fine else (np.mod(a, 3.0) < 1.0) | (np.mod(z, 3.0) < 1.0)
        elif pattern[0] == "waves":  # Rows of scales, as on many a yukata.
            j = np.floor(z / 2.0)
            u = np.mod(a + (j % 2) * 1.6, 3.2) - 1.6
            on = np.abs(np.hypot(u, np.mod(z, 2.0) * 1.1) - 1.5) < (0.36 if m.fine else 0.6)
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
