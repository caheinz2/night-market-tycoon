"""The visitors, as bodies and heads that the game puts together and colours.

Their pictures hold no colours but, for each pixel, which cloth it is, how light and which way it faces: the game
gives everyone a row of colours of their own. So a few bodies and heads make a large crowd.
Who wears what, and how often, is up to PersonLook in the game.

They are painted facing down and to the right, or up and to the right; the game mirrors them.
"""
import numpy as np
import people
import stalls
from materials import Materials
from painter import Paint, Painter, Ramps, TONES, rgb
import looks

# Cloths and the like that differ from person to person. The colours here are only for looking
# at the pictures outside the game.
SLOTS = {"skin": "eebd92", "hair": "2c2430", "top": "4a6fb0", "accent": "f0ead8", "bottom": "4a5578", "sash": "d8a03c", "hat": "a08a68", "tint": "c84a3c"}
STEP_BITS = 8  # Steps to a slot in a pixel: a slot has TONES of them, which is less.
MOST_SLOTS = 256 // STEP_BITS
NEARLY = 0.11
FIRST = ["ee9f80"]  # Flushed cheeks, which nothing else should be mixed up with.
# Early dusk, but not as dark as on the stalls, or a crowd would be hard to follow.
LIGHT = looks.DUSK + (1 - looks.DUSK) * 0.45
WIDTH = 1024  # Of the one picture they are all in.

POSES = ["stand", "left", "right", "sit"]
ARMS = ["down", "hold", "bite"]
SIDES = {"front": ((1, 0), False), "back": ((0, -1), True)}


def wear(what, **more):
    return dict(wear=what) | more


CHILD, ELDER = dict(child=True, tall=0.84), dict(tall=0.92, lean=2.6)
BODIES = {
    # Women
    "yukata-flowers": wear("yukata", pattern="flowers", bow=True, carries="pouch", tall=0.97),
    "yukata-fan": wear("yukata", pattern="waves", bow=True, carries="fan", tall=0.97),
    "yukata-stripes": wear("yukata", pattern="stripes", bow=True, tall=0.94, wide=1.08),
    "blouse": wear("skirt", tall=0.97, carries="handbag"),
    "blouse-basket": wear("skirt", pattern="dots", tall=0.94, wide=1.12, carries="basket"),
    "dress": wear("dress", pattern="dots", tall=0.98, carries="handbag"),
    "dress-check": wear("dress", pattern="check", tall=0.95),
    # Men
    "yukata-man": wear("yukata", pattern="stripes", tall=1.03, wide=1.05),
    "yukata-man-fan": wear("yukata", pattern="dots", tall=1.0, wide=1.14, carries="fan"),
    "shirt": wear("shirt", tall=1.02),
    "shirt-case": wear("shirt", tall=1.04, wide=0.97, carries="case"),
    "shirt-stout": wear("shirt", tall=0.97, wide=1.24),
    "suit": wear("suit", tall=1.03, wide=1.04, carries="case"),
    # Students
    "student-boy": wear("shirt", tall=0.95, wide=0.92, carries="satchel"),
    "student-boy-case": wear("shirt", tall=0.97, wide=0.95, carries="case"),
    "student-girl": wear("sailor", tall=0.91, wide=0.93),
    "student-girl-case": wear("sailor", tall=0.93, wide=0.96, carries="case"),
    # Children
    "child-yukata": wear("yukata", pattern="flowers", bow=True, **CHILD),
    "child-jinbei": wear("jinbei", pattern="stripes", carries="fan", **CHILD),
    "child-shorts": wear("shorts", **CHILD),
    "child-hoops": wear("shorts", pattern="hoops", **CHILD | dict(tall=0.96)),
    "child-skirt": wear("pinafore", **CHILD | dict(tall=0.9)),
    # Grandparents
    "elder-woman": wear("yukata", pattern="waves", carries="stick", **ELDER),
    "elder-apron": wear("yukata", pattern="stripes", carries="basket", apron="f2eee2", **ELDER | dict(wide=1.06)),
    "elder-man": wear("shirt", carries="stick", **ELDER),
    "elder-man-yukata": wear("yukata", pattern="stripes", carries="fan", tall=0.95, lean=1.6),
}
SMALL_PATTERN = {"waves": "dots", "check": "check"}  # What a pattern turns into where it is too fine.

HEADS = {
    # Men
    "short": dict(style="short"), "part": dict(style="part"), "part-glasses": dict(style="part", glasses=True),
    "crop": dict(style="crop"), "brim": dict(style="short", hat="hat"), "straw": dict(style="short", hat="d8c08a"), "flat": dict(style="crop", hat="flat"),
    # Women
    "bob": dict(style="bob"), "bob-band": dict(style="bob", band="hair"), "bun": dict(style="bun"), "perm": dict(style="perm"),
    "perm-glasses": dict(style="perm", glasses=True), "pony": dict(style="pony"), "wave": dict(style="perm", band="hair"),
    # Students
    "school-cap": dict(style="crop", hat="school"), "school-cap-glasses": dict(style="crop", hat="school", glasses=True), "braids": dict(style="braids"),
    # Children
    "child-crop": dict(style="crop", child=True), "child-ball-cap": dict(style="crop", hat="ball", child=True), "child-bob": dict(style="bob", child=True),
    "child-tails": dict(style="tails", child=True), "child-sun-hat": dict(style="bob", hat="sun", child=True),
    # Grandparents
    "low-bun": dict(style="low"), "elder-scarf": dict(style="short", band="scarf"), "low-bun-glasses": dict(style="low", glasses=True), "bald": dict(style="bald"),
    "bald-glasses": dict(style="bald", glasses=True), "elder-straw": dict(style="crop", hat="d8c08a"),
}


# What people buy, by the stall it is from. Each is painted with the hand at (0, 0, 0), and
# goes where the hand is. Large for its kind, so that it can be told from afar.
def _yakitori(m):
    p = m.p
    p.cone((0, 0, -2.5), (1.3, -1.3, 8.6), 0.4, 0.4, m.plain("ecd29a", 0.8))
    for i, code in enumerate(("9a5226", "8fa850", "9a5226", "9a5226") if m.fine else ("9a5226", "9a5226", "9a5226")):
        t = (i * (1.95 if m.fine else 2.6) + 1.6) / 12
        p.ball((1.5 * t * 1.2, -1.5 * t * 1.2, t * 12 - 0.6), (1.45, 1.45, 1.15), m.plain(code, 0.5))


def _ramen(m):
    p = m.p
    p.cone((0, 0, -0.6), (0, 0, 2.6), 1.6, 3.5, m.plain("f4efe6", 0.4))
    p.cone((0, 0, 1.6), (0, 0, 2.1), 3.1, 3.3, m.plain("c8402f", 0.3))
    p.cone((0, 0, 2.6), (0, 0, 2.8), 2.9, 2.9, m.plain("e3b65a", 0.6))
    if m.fine:
        p.ball((0.8, 0.2, 2.8), (1.0, 1.0, 0.4), m.plain("f6a0a0", 0.8))
        p.ball((-1.0, 0.6, 2.8), (0.8, 0.8, 0.4), m.plain("6f9a48", 0.4))
    for i in range(2 if m.fine else 1):
        p.cone((0.4, -1.2 + i * 0.9, 2.8), (2.6, -3.2 + i * 0.9, 6.6), 0.3, 0.3, m.plain("b0463a", 0.8))


def _goldfish(m):  # In a bag of water, hanging from its string.
    p = m.p
    p.cone((0, 0, -3.0), (0, 0, 0.4), 0.35, 0.35, m.plain("d8452f", 0.6))
    p.ball((0, 0, -3.0), 0.9, m.plain("d8452f", 0.6))
    p.ball((0, 0, -6.6), (2.9, 2.9, 3.3), lambda q, n, o: Paint(m.ramp("b4e2f0"), 0.7 + 1.3 * (n[:, 2] > 0.8)))
    fish = [".ooo..o", "ooooooo", "eooooo.", ".ooo..o"] if m.fine else ["oo.o", "oooo"]
    p.dot((0, 0, -6.6), fish, {"o": (m.ramp("ff6a2a"), 0.5), "e": (m.ramp("2a1a22"), 0)}, slack=9)


def _taiyaki(m):  # Held level by a paper sleeve, head first, so that it is a fish at a glance.
    p = m.p
    gold = "dc963e"
    along = lambda a, z: (a * 0.71, -a * 0.71, z)  # Straight across the picture.
    p.ball(along(0, 1.6), (2.9, 2.9, 2.3), m.plain(gold, 0.6))
    p.cone(along(2.6, 1.7), along(5.6, 2.2), 0.9, 1.9, m.plain(gold, 0.1))
    p.cone(along(-0.2, 3.4), along(1.2, 4.3), 0.9, 0.5, m.plain(gold, 0.2))
    p.dot(along(-1.9, 2.2), ["k"], {"k": (m.ramp("3a2018"), 0)}, slack=9)
    p.cone((0.4, 0.4, -2.4), (0.4, 0.4, 0.8), 1.5, 3.1, m.plain("f6efdf", 0.5))


def _shooting(m):  # A round-bottomed doll from the shelf, its face to the viewer.
    p = m.p
    red, pale = m.ramp("d8382c"), m.ramp("fbeed8")
    def look(q, n, o):
        across, ahead = (o[:, 0] - o[:, 1]) * 0.71, (o[:, 0] + o[:, 1]) * 0.71
        return Paint(np.where((np.hypot(across, (o[:, 2] - 0.9) * 1.1) < 1.6) & (ahead > 0), pale, red), 0.5)
    p.ball((0, 0, -0.6), (2.6, 2.6, 2.8), look)
    p.dot((0, 0, 0.5), ["k.k"] if m.fine else ["kk"], {"k": (m.ramp("2a1a22"), 0)}, slack=9)


def _toys(m):
    stalls.rod(m, (0, 0, -4.5), (0, 0, 5.0), 0.45, "c99a5a", 0.6)
    stalls._pinwheel(m, (0, 0, 6.4), "d8452f")


def _ice(m):  # Much larger than at the stall: a white heap under red syrup, in a glass dish, with a spoon.
    p = m.p
    glass = m.plain("a9dcec", 0.7)
    p.cone((0, 0, -3.0), (0, 0, -1.4), 1.7, 0.7, glass)
    p.cone((0, 0, -1.4), (0, 0, 1.6), 1.2, 3.5, glass)
    white, red = m.ramp("f8fcff"), m.ramp("e23b4a")
    p.ball((0, 0, 2.2), (3.2, 3.2, 4.2), lambda q, n, o: Paint(np.where(o[:, 2] > 1.1, red, white), 0.7))
    p.cone((1.6, -1.6, 3.5), (3.4, -3.4, 7.2), 0.35 if m.fine else 0.6, 0.35 if m.fine else 0.6, m.plain("d6dbe4", 0.8))


def _plants(m):  # A small pine in a blue pot.
    stalls._pine_pot(m, (0, 0, -4.6), 0.92, 4)


HELD = {"yakitori": _yakitori, "ramen": _ramen, "goldfish": _goldfish, "taiyaki": _taiyaki, "shooting": _shooting, "toys": _toys, "ice": _ice, "plants": _plants}


def paint_held(name, scale):
    """In colours of its own. Gives the picture, which way it faces, and where its top left goes, in units."""
    p = Painter(24 * scale, 32 * scale, scale, (-12, -18))
    p.begin((0, 0, 0))
    HELD[name](Materials(p))
    there = p.depth > -1e8
    rows, columns = np.flatnonzero(there.any(1)), np.flatnonzero(there.any(0))
    # Whole units, so that the two sets cover the same spots.
    low = [int(a[0] // scale) * scale for a in (rows, columns)]
    cut = (slice(low[0], rows[-1] + 1), slice(low[1], columns[-1] + 1))
    place = (int(p.corner[0]) + low[1] // scale, int(p.corner[1]) + low[0] // scale)
    return looks.painted(p)[cut] * LIGHT, there[cut], p.normal[cut], place


class Slots:
    """Stands in for the painter's Ramps: numbers the cloths instead of mixing their colours."""

    def __init__(self):
        self.slots = list(SLOTS) + FIRST

    def __call__(self, code, contrast=1.0, glow=False):
        if code not in self.slots:
            # What hardly differs shares a slot: there is only room for so many.
            for known in self.slots[len(SLOTS) + len(FIRST):]:
                if np.abs(rgb(known) - rgb(code)).max() < NEARLY:
                    return self.slots.index(known)
            self.slots.append(code)
            if len(self.slots) > MOST_SLOTS:
                raise ValueError("too many colours for the visitors: use one that is there already")
        return self.slots.index(code)


def _painter(slots, scale):
    p = Painter(46 * scale, 56 * scale, scale, (-23, -36))
    p.ramps = slots
    return p


def paint_body(slots, name, pose, arm, side, scale):
    """A picture, and where the head and the hand go."""
    p = _painter(slots, scale)
    m = Materials(p)
    way, mirror = SIDES[side]
    p.begin((0, 0, 0), people.yaw_to(way))
    what = dict(BODIES[name])
    pattern = what.pop("pattern", None)
    if pattern and not m.fine:
        pattern = SMALL_PATTERN.get(pattern, pattern)
    clothes = what.pop("wear")
    joints = people.body(m, clothes, "top", "bottom", sash="sash", skin="skin", pose=pose, arm=arm, mirror=mirror, geta=clothes == "yukata",
                         pattern=(pattern, "accent") if pattern else None, **what)
    return _picture(p, [_on_screen(p, joints["head"]), _on_screen(p, joints["hand"])])


def paint_head(slots, name, side, scale):
    p = _painter(slots, scale)
    p.begin((0, 0, 0), people.yaw_to(SIDES[side][0]))
    what = dict(HEADS[name])
    size = 0.9 if what.pop("child", False) else 1.0
    # A little to the viewer, or only half of the face would show.
    people.head(Materials(p), (0, 0, 0), size, "hair", skin="skin", look=20 if side == "front" else -14, tint="tint", hat_band="sash" if what.get("hat") == "sun" else "3b2f3a", **what)
    return _picture(p, [])


def _on_screen(p, at):
    """In pixels from the middle of the picture."""
    x, y, z = p.world(at)
    return [int(round((x - y) * p.s)), int(round(((x + y) / 2 - z) * p.s))]


def _picture(p, joints):
    there = p.depth > -1e8
    values = np.where(there, p.ramp * STEP_BITS + looks.steps(p), 0)
    alpha = np.where(there, 255, 0)
    rows, columns = np.flatnonzero(alpha.any(1)), np.flatnonzero(alpha.any(0))
    cut = (slice(rows[0], rows[-1] + 1), slice(columns[0], columns[-1] + 1))
    corner = [int(columns[0] + p.corner[0] * p.s), int(rows[0] + p.corner[1] * p.s)]
    if rows[0] == 0 or columns[0] == 0 or rows[-1] == p.h - 1 or columns[-1] == p.w - 1:
        raise ValueError("a visitor doesn't fit: paint them on a larger picture")
    return np.dstack([values, looks.sides(p.normal, there)[..., :2], alpha]).astype(np.uint8)[cut], corner, joints


def arms(pose, side):
    """Only someone who stands still or sits takes a bite, and it can't be seen from behind."""
    return ARMS if side == "front" and pose in ("stand", "sit") else ARMS[:2]


def paint_all(slots, scale):
    """By name: a picture, where its top left goes, and the places of head and hand."""
    made = {}
    for name in BODIES:
        for side in SIDES:
            for pose in POSES:
                for arm in arms(pose, side):
                    made[f"{name}/{side}/{pose}/{arm}"] = paint_body(slots, name, pose, arm, side, scale)
    for name in HEADS:
        for side in SIDES:
            made[f"{name}/{side}"] = paint_head(slots, name, side, scale)
    return made


def pack(made):
    """Puts them in one picture. Also gives, by name, where each is in
    it, its size, where its top left goes, and for a body where the head and the hand are."""
    order = sorted(made, key=lambda name: (-made[name][0].shape[0], name))
    x, y, tall = 1, 1, 0  # One pixel between them, as the game looks for their edges.
    places = {}
    for name in order:
        h, w = made[name][0].shape[:2]
        if x + w + 1 > WIDTH:
            x, y, tall = 1, y + tall, 0
        tall = max(tall, h + 1)
        corner, joints = made[name][1:]
        places[name] = [x, y, w, h, *corner, *sum(joints, [])]
        x += w + 1
    sheet = np.zeros((y + tall, WIDTH, 4), np.uint8)
    for name, (left, top, w, h, *_) in places.items():
        sheet[top:top + h, left:left + w] = made[name][0]
    return sheet, {name: places[name] for name in made}


def table(slots, colors=None):
    """Colours for looking at the pictures: [slot, step]."""
    return np.clip([Ramps.mixed(rgb((SLOTS | (colors or {})).get(code, code))) for code in slots.slots], 0, 1)


def colored(picture, colors):
    values = picture[..., 0].astype(int)
    return np.dstack([(colors[values // STEP_BITS, np.minimum(values % STEP_BITS, TONES - 1)] * 255).astype(np.uint8), picture[..., 3]])
