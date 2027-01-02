"""The corner of the market in the trial. The layout is that of today.gd, give or take a pixel
and a turn of the head."""
import shared
import numpy as np
import stalls
import things
from stalls import rod, tub
from corner_ground import ground, tufts
from materials import Materials
from painter import Paint, dice, noise, turn
from people import person

WOOD, DARK, CREAM, RED, NAVY, IRON = "a8744a", "6a4631", "f2e3c2", "c43a2b", "2b4080", "4a4a56"
LIT = "ffce78"
# Where lamps hang in the world, how far they reach, and how strong they are, for looks that use it.
LAMPS = [(5.5 * 32, 3.5 * 32, 41, 150, 1.0), (2 * 32 + 46, 3 * 32 + 23, 40, 62, 0.75), (7 * 32 + 20, 3 * 32 + 22, 41, 62, 0.75)]


def build(painter):
    m = Materials(painter)
    painter.ground(ground(m))
    tufts(m, 1500 if m.fine else 900, 5)
    house(m, (6 * 32, -3 * 32))
    yakitori(m, (2 * 32, 3 * 32))
    ramen(m, (7 * 32, 3 * 32))
    bench(m, (5 * 32, 4 * 32))
    lantern(m, (5 * 32, 3 * 32))
    crowd(m)
    return m


def crowd(m):
    c = lambda x, y: ((x + 0.5) * 32, (y + 0.5) * 32)
    person(m, c(2.35, 4.15), (0, -1), "yukata", "e6dcc8", pattern=("flowers", "b83a5a"), sash="b02f3c", style="bun", look=-35)
    person(m, c(2.35, 4.85), (0, -1), "shirt", "ece6d6", "5d6b62", hat="d8c08a", look=-20)
    person(m, c(2.30, 5.50), (0.35, -1), "shirt", "4f86b4", "7a6248", style="crop", child=True)
    person(m, c(7.25, 4.25), (0, -1), "suit", "6d7690", "6d7690", look=-45)
    person(m, c(6.10, 5.20), (1, 0.15), "yukata", "35559c", pattern=("flowers", "eef0f4"), sash="e2a93c", style="bob", pose="left", holds="fan", look=26)
    person(m, c(5.90, 6.05), (1, 0.05), "yukata", "5d7280", pattern=("stripes", "2f3f50"), sash="2a2c44", pose="right", holds="skewer", look=30)
    person(m, c(4.78, 4.10), (0, 1), "skirt", "f0e2c4", "b9483f", sash="7a2c30", style="bob", pose="sit", holds="bowl", height=11.5, look=-35)
    person(m, c(5.22, 4.10), (0, 1), "shirt", "b9ae8e", "5a5048", hair="a09ca4", hat="8a7558", pose="sit", holds="skewer", height=11.5, look=-15)
    person(m, c(6.60, 7.60), (0.2, 1), "yukata", "e889a0", pattern=("dots", "fff2ea"), sash="d8b23c", style="tails", child=True, pose="left", holds="fish", look=-25)
    person(m, c(0.90, 6.10), (1, 0), "suit", "4d5573", "4d5573", hat="6f6a72", pose="right", holds="case", sash="8a2f34", look=30)


def yakitori(m, at):
    m.p.begin(at, stands_at=(at[0] + 32, at[1] + 16))
    for x in (8, 24, 40, 56):
        m.p.blocks(x, 22, 7, 0, 18)
    stalls.yakitori(m)


def ramen(m, at):
    m.p.begin(at, stands_at=(at[0] + 32, at[1] + 16))
    for x in (10, 25, 40, 55):
        m.p.blocks(x, 19, 7, 6, 22)
    stalls.ramen(m)


def bench(m, at):
    m.p.begin(at, stands_at=(at[0] + 16, at[1] + 16))
    m.p.blocks(8, 15, 6, 8, 12)
    m.p.blocks(24, 15, 6, 8, 12)
    things.bench(m)


def lantern(m, at):
    m.p.begin(at, stands_at=(at[0] + 16, at[1] + 16))
    m.p.blocks(16, 16, 2.0, 0, 27)
    things.lantern(m)


def house(m, at):
    """A wooden house of the time: tiles, boards, paper doors onto a veranda, an aerial."""
    p, px = m.p, m.px
    p.begin(at, stands_at=(at[0] + 48, at[1] + 32))
    timber, slate = "4f382d", "586486"
    p.box((5, 7, 0), (86, 49, 2), m.plaster("88838e"))
    p.box((6, 8, 2), (84, 47, 18), m.wood("7b5840", 0, 2.6, 0.1))
    p.box((6, 8, 20), (84, 47, 18), m.plaster("d2c3a0", 20))
    for x in (6, 31, 46, 52, 73, 88):
        p.box((x, 54.6, 2), (2, 1, 36), m.wood(timber, 2, 9, 0.3))
    for y in (8, 20, 38, 53.5):
        p.box((89.6, y, 2), (1, 2, 36), m.wood(timber, 2, 9, 0.3))
    for z in (19.4, 30):
        p.box((6, 54.5, z), (84.5, 1, 1.4), m.wood(timber, 0, 9, 0.3))
        p.box((89.5, 8, z), (1, 47.5, 1.4), m.wood(timber, 1, 9, 0.3))
    # A window at the side, with a rail and somebody's shadow.
    p.box((90, 23, 8.5), (0.8, 14, 10.5), _panes(m, 1, 23, 8.5, 14, 10.5, 2, 3))
    p.box((91, 22, 7.5), (2, 16, 1), m.wood(timber, 1, 9, 0.5))
    for y in np.arange(22.5, 38, 2.5):
        rod(m, (92.3, y, 8), (92.3, y, 11.5), 0.35, timber, 0.6)
    p.box((91.8, 22, 11.4), (1, 16, 0.9), m.wood(timber, 1, 9, 0.7))
    # Paper doors onto the veranda.
    p.box((9, 55, 3.6), (35, 0.9, 16), _panes(m, 0, 9, 3.6, 35, 16, 4, 4, foot=3.2, shadow=(31, 6.5)))
    p.box((8, 55, 2.6), (38, 7.5, 1.5), m.wood("a67e56", 0, 1.9, 0.3, worn=0.5))
    for x in (9, 26, 43):
        p.box((x, 60.3, 0), (1.6, 1.6, 2.6), m.plain(DARK))
    p.box((20, 63, 0), (13, 4.5, 1.8), m.plaster("8d8893"))
    for x in (22, 25.4):  # Shoes left on the stone.
        p.ball((x, 65.2, 2.3), (0.9, 2.0, 0.7), m.plain("3a2a2c", 0.5))
    # The front door: narrow bars, dim light, and a lamp beside it.
    p.box((55, 55, 1), (16, 1, 19), _lattice(m, 55, 1, 16, 19))
    p.box((53.5, 56, 0), (19, 7, 1), m.plaster("8d8893"))
    p.ball((76, 56.5, 16), (1.5, 1.5, 1.8), m.plain("fff0c0", 1.3, glow=True))
    p.cone((76, 56.5, 17.5), (76, 56.5, 18.8), 2.2, 0.8, m.plain("54505c", 0.5))
    p.box((74.5, 55, 7), (4, 1.6, 5), m.plain("b03a30", 0.5))  # The letter box.
    porch = np.degrees(np.arctan2(5, 10))
    p.box((50, 54.5, 25), (27, 11.5, 1.6), _flat_tiles(m, slate), tilt=turn(-porch, 0))
    for x in (51, 74.5):
        p.box((x, 63.5, 1), (1.3, 1.3, 22), m.wood(timber, 2, 9, 0.4))
    # Morning glories up their canes, in pots.
    for i, x in enumerate((80, 85.5, 91)):
        y = 60.5 - i * 0.6
        tub(m, (x, y, 0), 2.1, 3.4, "b0603e", 0.3, top="3a2a22")
        for dx, dy in ((-1.3, 0), (1.3, 0), (0, 1.3)):
            rod(m, (x + dx, y + dy, 3), (x + dx * 0.5, y + dy * 0.5, 13), 0.28, "c9a45e", 0.4)
        rng = np.random.default_rng(i)
        for j in range(15):
            a, z = rng.uniform(0, 6.28), rng.uniform(4, 12.5)
            p.ball((x + np.cos(a) * 1.6, y + np.sin(a) * 1.6, z), (1.0, 1.0, 0.8), m.plain("56813f" if j % 2 else "6f9a4a", rng.uniform(-0.6, 0.8)))
        for j in range(4):
            a, z = rng.uniform(-0.4, 2.2), rng.uniform(5, 12)
            p.ball((x + np.cos(a) * 2.3, y + np.sin(a) * 2.3, z), 0.85, m.plain(["6a6fd0", "c25a9a", "8fb0ea"][i], 1.0))
    # The roof.
    gable = m.plaster("c9ba98", 36)
    boards = m.wood(timber, 1, 3, 0.2)
    def end(q, n, o):
        paint = gable(q, n, o)
        rake = 24 * (1 - np.abs(q[:, 1] - 32) / 33) - (q[:, 2] - 37)
        edge = boards(q, n, o)
        vent = (np.abs(q[:, 1] - 32) < 4) & (q[:, 2] > 43) & (q[:, 2] < 51)
        bars = np.mod(q[:, 1], 2) < 0.9
        paint.ramp = np.where((rake < 4.4) | (vent & bars), m.ramp(timber), paint.ramp)
        paint.tone = np.where(rake < 4.4, edge.tone - 1.4 * (rake > 4.4 - px), np.where(vent, np.where(bars, 0.3, -2.2), paint.tone))
        return paint
    p.prism((-1, -1, 37), (98, 66, 24), m.tiles(slate, 4, 2.7, gable=end))
    for x in np.arange(1, 97, 4):  # Round ends along the eaves.
        p.cone((x - 0.2, 63.6, 37.6), (x - 0.2, 65.4, 37.2), 1.15, 1.15, m.plain("6a7698", 0.7))
    p.box((-1, 63.5, 35.3), (98, 1, 1.5), m.wood(timber, 0, 9, 0.5))
    for i in range(3):
        p.box((-1.5, 30 - 0.5 * (2 - i), 59.2 + i * 1.5), (99, 4 + (2 - i), 1.5), m.wood(slate, 1, 4.2, 0.2 + 0.2 * i, seed=i))
    rod(m, (-1.5, 32, 64), (97.5, 32, 64), 1.2, "6a7698", 0.5)
    for x in (-2.2, 96):
        p.box((x, 28.5, 57.5), (2.6, 7, 9), m.plain("626e90", 0.4))
        p.ball((x + 1.3, 32, 61.5), (1.8, 2.5, 2.5), m.plain("717da0", 0.7))
    # A gutter pipe and the aerial, held by wires.
    rod(m, (90.5, 57, 1), (90.5, 57, 34), 0.6, "6c6a78", 0.6)
    metal = "b4b2c4"
    rod(m, (22, 32, 64), (22, 32, 85), 0.45, metal, 0.5)
    rod(m, (14, 32, 82), (31, 32, 82), 0.4, metal, 0.7)
    for x, r in ((14.5, 5.5), (18, 5), (22, 4.5), (26, 4), (30, 3.6)):
        rod(m, (x, 32 - r, 82), (x, 32 + r, 82), 0.35, metal, 0.6)
    for a, b in ((4, 20), (40, 20), (22, 54)):
        if m.fine:
            z = 61 - abs(b - 32) * 0.73
            rod(m, (22, 32, 79), (a, b, z), 0.16, "6f6c80", 0.2)


def _flat_tiles(m, code):
    ramp, px = m.ramp(code), m.px
    def look(q, n, o):
        u, v = np.mod(q[:, 0], 4) / 4, np.mod(o[:, 1] + 6, 2.9)
        roll = u < 0.38
        bump = np.zeros_like(n)
        bump[:, 0] = np.where(roll, (u / 0.38 - 0.5) * 1.9, (0.69 - u) * 1.1)
        value = np.where(roll, 0.5, -0.3) + (dice(np.floor(q[:, 0] / 4), np.floor((o[:, 1] + 6) / 2.9), seed=4) - 0.5)
        return Paint(ramp, np.where(v < px, -1.9, np.where(v > 2.9 - px, value + 1.0, value)), bump)
    return look


def _panes(m, axis, left, low, wide, tall, doors, rows, foot=0.0, shadow=None):
    """Paper in a grid of thin wood with light behind it."""
    paper, frame, board = m.ramp(LIT, 1.0, True), m.ramp("4a3026"), m.ramp("94704e")
    def look(q, n, o):
        a, z = q[:, axis] - left, q[:, 2] - low
        door = wide / doors
        u, v = np.mod(a, door), (z - foot) / (tall - foot)
        bar = 0.5 if m.fine else 0.95
        thick = (u < 0.95) | (u > door - 0.95) | (z > tall - 1.1) | (z < 1.0)
        thin = (np.mod(u - 0.9, (door - 1.8) / 3) < bar) | (np.mod(v * rows, 1) * (tall - foot) / rows < bar)
        low_board = z < foot
        middle = np.hypot((a - wide * 0.45) / wide, (z - tall * 0.62) / tall)
        value = 1.5 - middle * 3.4 + (noise(a / 3, z / 3, 8) - 0.5) * 0.7
        if shadow:  # Somebody sits inside.
            x, h = shadow
            body = (np.hypot(a - x + 2, (z - h - 3.6) * 0.95) < 1.9) | (np.hypot((a - x + 2) / 3.3, (z - h + 2.5) / 4.4) < 1)
            value = np.where(body, value - 2.4, value)
        solid = thick | thin
        glows = ~solid & ~low_board
        ramp = np.where(glows, paper, np.where(low_board & ~thick, board, frame))
        return Paint(ramp, np.where(glows, value, np.where(thick, 0.0, 0.9)), glow=glows)
    return look


def _lattice(m, left, low, wide, tall):
    light, frame, board = m.ramp("d99246", 1.0, True), m.ramp("4f3428"), m.ramp("8a6448")
    every = 1.5 if m.fine else 2.0
    def look(q, n, o):
        a, z = q[:, 0] - left, q[:, 2] - low
        u = np.mod(a, wide / 2)
        thick = (u < 0.9) | (u > wide / 2 - 0.9) | (z > tall - 1.2) | (np.abs(z - 5.5) < 0.6) | (np.abs(z - 13) < 0.45)
        foot = z < 5
        bar = np.mod(u - 0.9, every) < every * 0.5
        glows = ~thick & ~foot & ~bar
        pull = (np.hypot(np.abs(a - wide / 2) - 1.9, z - 9) < 0.8)
        ramp = np.where(pull, m.ramp("caa45a"), np.where(glows, light, np.where(foot & ~thick, board, frame)))
        return Paint(ramp, np.where(glows, 1.2 - np.abs(z - 11) * 0.16, np.where(foot, 0.3, 0.4)), glow=glows & ~pull)
    return look
