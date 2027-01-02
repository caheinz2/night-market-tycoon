"""What makes the neighbourhood one particular place: the bathhouse, the tobacco shop with its post box, the
truck and the train. Nothing is written on any of them, and the train has colours of no real line: they have to
be known by their shape. Fronts are at the largest y, as everywhere."""
import numpy as np
import people
from homes import (BACK, DIM, FRONT, LEFT, LIT, RIGHT, STONE, TIMBER, body, boards, gable_end, gable_roof, lattice, lean_to,
                   panel, paper, pot, rod, roofing, shutters, sill)
from painter import Paint, dice, noise, turn
from street import CONCRETE, IRON, bicycle

CHIMNEY = (112, 50, 102)  # Where its smoke leaves it. The game has the same place in Town.
EAVES = 30


def bathhouse(m):
    """4x2 cells. Like a temple: a wide gable toward the front, a curved one over the door, and a tall
    chimney where the water is heated. The roof stays low, or the chimney would be lost in front of it."""
    p, slate = m.p, "4d5668"
    p.box((3, 1, 0), (90, 52, 2), m.plaster(STONE))
    body(m, (6, 3, 2), (84, 46, 29), "64493a", "cdbf9f", 12, (28, 62), (26,))
    for x in (9, 69):
        panel(m, FRONT, 49, x, 15, 18, 12, paper(m, 18, 12, 2, 3))
        sill(m, FRONT, 49, x, 15, 18)
    for y in (7, 29):  # High windows, for the steam.
        panel(m, RIGHT, 90, y, 16, 16, 12, paper(m, 16, 12, 2, 2))
    with p.within():
        p.begin((0, 0), yaw=90, pivot=(0, 0))  # Its own x points to the front now, and its y to the left.
        end = gable_end(m, _gable_wall(m), -48, 50, EAVES, 22)
        p.prism((-1, -98, EAVES), (55, 100, 22), roofing(m, slate, "tile", end, 41))
        p.box((-2, -50.6, EAVES + 20), (57, 5.2, 3), m.plain(slate, 0.5))
        rod(m, (-2, -48, EAVES + 24), (55, -48, EAVES + 24), 1.5, slate, 1.0)
        for x in (-2.5, 52):
            p.box((x, -51.5, EAVES + 18), (3, 7, 8.5), m.plain(slate, 0.9))
    _curved_porch(m, slate)
    # The shed for the fire, its wood, and the chimney.
    p.box((94, 4, 0), (26, 30, 17), boards(m, "5c483b", 2, 4))
    lean_to(m, RIGHT, 90, 2, 34, 33, 25, 7, "6a5a58", seed=9)
    for i in range(4 if m.fine else 2):
        for j in range(4 if m.fine else 2):
            r = 1.5 if m.fine else 2.7
            y, z = 37 + i * r * 2 + (j % 2) * r, r + j * r * 1.8
            p.cone((93, y, z), (100, y, z), r, r, m.plain("8a6a4c", [0.2, -0.6, 0.7][(i + 2 * j) % 3]))
    _chimney(m)


def _gable_wall(m):
    """Plaster between timbers, for the wide gable."""
    wall, beam = m.plaster("cbbd9c", EAVES), m.ramp(TIMBER)
    def look(q, n, o):
        paint, a, z = wall(q, n, o), q[:, 1] + 48, q[:, 2] - EAVES
        timber = (np.mod(a + 6, 12) < 1.6) | (np.abs(z - 8) < 0.9) | (z < 1.5)
        paint.ramp, paint.tone = np.where(timber, beam, paint.ramp), np.where(timber, 0.4, paint.tone)
        return paint
    return look


def _curved_porch(m, slate):
    """High in the middle, with a wave down to either side: nothing says bathhouse more clearly."""
    p, middle, half = m.p, 48, 24
    rise = lambda u: 11.5 * np.exp(-(u / 0.43) ** 2) + 2.2 * np.abs(u) ** 3
    panel(m, FRONT, 49, 31, 2, 34, 20, paper(m, 34, 20, 4, 4, foot=4.0))
    for x in (26, 67):
        p.box((x, 58, 0), (3, 3, 25), m.plain(TIMBER, 0.6))
        p.box((x - 1, 57, 0), (5, 5, 2.5), m.plaster(STONE))
    p.box((30, 50, 0), (36, 12, 2), m.plaster(STONE))
    p.box((25, 58.4, 21), (46, 2.4, 3), m.plain(TIMBER, 0.7))
    # A short curtain in the door, in strips: blue, as they are, and plain.
    blue = m.ramp("3f5f9a")
    def cloth(q, n, o):
        u = np.mod(q[:, 0] - 32, 8)
        return Paint(blue, 0.5 + 0.7 * np.sin(u / 8 * 6.28) + 0.5 * (q[:, 2] > 19), keep=u > 0.7)
    p.box((32, 57, 11.5), (32, 0.8, 10), cloth)
    def boarded(q, n, o):  # What the wave leaves open above the door.
        return Paint(m.ramp("a8936c"), -0.3, keep=q[:, 2] < 25 + rise((q[:, 0] - middle) / half))
    p.box((middle - half, 59, 24), (2 * half, 1, 13), boarded)
    def over(y, deep, low, thick, look):
        """Along the wave, in pieces that each lean the way it goes there."""
        parts = 24
        for i in range(parts):
            u, v = i / parts * 2 - 1, (i + 1) / parts * 2 - 1
            wide, up = (v - u) * half, rise(v) - rise(u)
            long = np.hypot(wide, up) + 0.5
            x, z = middle + (u + v) / 2 * half, low + (rise(u) + rise(v)) / 2
            p.box((x - long / 2, y, z), (long, deep, thick), look, tilt=turn(-np.degrees(np.arctan2(up, wide)), 1))
    def tiles(q, n, o):
        row = np.mod(q[:, 1], 4.0 if m.fine else 5.0)
        return Paint(m.ramp(slate), 0.5 - 1.3 * (row < m.px) + 0.5 * (row > 2.5))
    over(47, 14, 25, 2.2, tiles)
    over(61, 1.2, 23.6, 3.4, m.plain("8a684c", 1.0))
    p.box((middle - 2, 61.6, 29), (4, 1.2, 5.5), m.plain("a8845a", 1.2))  # What hangs from its top.
    p.box((middle - 2.2, 48, 37.5), (4.4, 14, 2.4), m.plain(slate, 1.0))
    p.ball((middle, 55, 21.5), (2, 2, 2.2), m.plain("f6d48c", 0.7, glow=True))


def _chimney(m):
    p, (x, y, top) = m.p, CHIMNEY
    brick = m.ramp("94604e")
    def look(q, n, o):
        row = np.floor(q[:, 2] / (2.0 if m.fine else 4.0))
        a = np.arctan2(q[:, 1] - y, q[:, 0] - x) * (2.6 if m.fine else 1.3) + 0.5 * np.mod(row, 2)
        joint = np.mod(q[:, 2], 2.0) < m.px if m.fine else np.zeros(len(q), bool)
        soot = np.clip((q[:, 2] - top + 26) / 20, 0, 1) * 1.7
        return Paint(brick, (dice(np.floor(a), row, seed=3) - 0.5) * 1.2 - 0.7 * joint - soot)
    p.box((x - 9, y - 9, 0), (18, 18, 12), lambda q, n, o: Paint(brick, (dice(np.floor((q[:, 0] + q[:, 1]) / 4), np.floor(q[:, 2] / 2), seed=5) - 0.5) * 1.1))
    p.box((x - 10, y - 10, 12), (20, 20, 1.6), m.plaster(CONCRETE))
    p.cone((x, y, 13), (x, y, top), 6.2, 4.2, look)
    for z in (34, 55, 76):
        p.cone((x, y, z), (x, y, z + 1.4), 6.4 - (z - 13) / 51, 6.4 - (z - 13) / 51, m.plain(IRON, 0.8))
    p.cone((x, y, top - 4), (x, y, top), 5.4, 5.4, m.plain("a89a90", 0.3))
    p.cone((x, y, top), (x, y, top + 0.3), 3.6, 3.6, m.plain("201a24", -1))


def tobacco(m):
    """2x2 cells. A shop not much larger than its window, where the corner is all counter."""
    p, slate = m.p, "5b5364"
    p.box((7, 8, 0), (50, 44, 2), m.plaster(STONE))
    body(m, (9, 10, 2), (46, 40, 34), "6b4f3c", "c9bb9b", 10, (28,), (26,))
    panel(m, FRONT, 50, 11, 1, 15, 22, lattice(m, 15, 22, light=LIT))
    p.box((10, 51, 0), (17, 5, 1), m.plaster(STONE))
    _counter(m)
    # A striped awning over the counter, on both sides of the corner.
    for side, wall, start, wide in ((FRONT, 50, 29, 27), (RIGHT, 55, 27, 24)):
        _awning(m, side, wall, start, wide)
    panel(m, RIGHT, 55, 11, 11, 12, 10, paper(m, 12, 10, 2, 3, light=DIM))
    panel(m, LEFT, 9, 20, 9, 16, 11, shutters(m, 16, 2, 4))
    panel(m, BACK, 10, 18, 9, 16, 11, paper(m, 16, 11, 2, 3, light=DIM))
    gable_roof(m, (5, 5, 36), (53, 49, 13), slate, "tile", m.plaster("b9ab8a", 36), seed=51)


def _counter(m):
    """Glass on two sides, rows of small packets behind it, and the old woman who has always been there."""
    p = m.p
    glass, frame = m.ramp("dba75c", 1.0, True), m.ramp("5a3a2a")
    packs = np.array([m.ramp(c, 1.0, True) for c in ("e8e0c8", "b8503c", "5f86a8", "e0b050", "6f9a68")])
    def shop(wide, someone):
        def look(a, z):
            edge = (a < 1.1) | (a > wide - 1.1) | (z > 18.8) | (z < 1)
            case = z < 6.4
            size = 2.4 if m.fine else 3.6
            i, j = np.floor(a / size), np.floor((z - 1) / 2.7)
            gap = (np.mod(a, size) < m.px) | (np.mod(z - 1, 2.7) < m.px)
            ramps = np.where(case & ~gap, packs[(dice(i, j, seed=9) * len(packs)).astype(int)], glass)
            value = np.where(case, np.where(gap, -2.2, -0.4), 0.9 - np.abs(z - 13) * 0.15)
            if someone:
                head = np.hypot(a - someone, z - 12.2) < 2.5
                value = np.where(head & ~case, -2.4, value)
                shoulders = (np.abs(a - someone) < 4.4) & (z < 9.8 - 0.14 * (a - someone) ** 2 + 0.3) & ~case
                value = np.where(shoulders, -1.9, value)
            shelf = np.abs(z - 6.6) < 0.5
            solid = edge | shelf
            return Paint(np.where(solid, frame, ramps), np.where(solid, 0.5, value), glow=~solid)
        return look
    panel(m, FRONT, 50, 30, 8, 25, 20, shop(25, 13))
    panel(m, RIGHT, 55, 28, 8, 22, 20, shop(22, None))
    p.box((29, 50, 2), (28, 4.5, 6), boards(m, "8a6446", 2, 3))
    p.box((55, 27, 2), (4.5, 27.5, 6), boards(m, "8a6446", 2, 3))
    p.box((28.5, 50, 7.6), (31.5, 5.2, 1.3), m.plain("b08a5e", 0.5))
    p.box((55, 26.5, 7.6), (5.2, 28.7, 1.3), m.plain("b08a5e", 0.5))


def _awning(m, side, wall, start, wide):
    red, pale = m.ramp("a8483c"), m.ramp("c9bda4")
    axis = 0 if side == FRONT else 1
    low, size = np.zeros(3), np.zeros(3)
    low[axis], low[1 - axis], low[2] = start, wall - 0.5, 28.5
    size[axis], size[1 - axis], size[2] = wide, 8, 1
    width = 3.4 if m.fine else 5.0
    m.p.box(low, size, lambda q, n, o: Paint(np.where(np.mod(np.floor((q[:, axis] - start) / width), 2) == 0, red, pale), 0.2),
            tilt=turn(-18, 0) if axis == 0 else turn(18, 1))


def post_box(m):
    """The round kind, of cast iron."""
    p, red = m.p, "c8382c"
    p.cone((16, 16, 0), (16, 16, 2.4), 6.0, 6.0, m.plaster(CONCRETE))
    p.cone((16, 16, 2.4), (16, 16, 4.6), 5.3, 5.0, m.plain(red, -0.3))
    p.cone((16, 16, 4.6), (16, 16, 20), 4.6, 4.6, m.plain(red, 0.4))
    p.cone((16, 16, 20), (16, 16, 21.6), 5.9, 5.9, m.plain(red, 0.8))
    p.ball((16, 16, 21.4), (5.3, 5.3, 3.4), m.plain(red, 0.5))
    p.ball((16, 16, 25), 1.1, m.plain(red, 0.9))
    p.box((13, 19.6, 16), (6, 1.6, 1.7), m.plain("1e161c", -1))  # The slot, and the door below it.
    if m.fine:
        p.box((13.4, 19.9, 7), (5.2, 0.9, 6.6), m.plain(red, 1.0))
        p.box((16, 20.4, 9.6), (1.2, 0.8, 1.2), m.plain("3a2026", 0))


def truck(m):
    """2x1 cells along x, with its nose at x = 0: a single wheel in front, and boards around the back."""
    p, paint = m.p, "5f8a86"
    dark = m.plain("2c2a34", 0.2)
    for y in (4.5, 24):  # The two wheels at the back.
        p.cone((48, y, 5.6), (48, y + 3.5, 5.6), 5.6, 5.6, dark)
        p.cone((48, y - 0.1, 5.6), (48, y + 3.6, 5.6), 2.5, 2.5, m.plain("a8a49c", 0.4))
    p.box((14, 9, 6), (46, 14, 2.6), m.plain("3a3640", 0.4))
    # The back: a floor with low sides, and what there is to bring.
    p.box((26, 4, 9), (35, 24, 1.6), boards(m, "7a5f48", 0, 3.4))
    for low, size in (((26, 27, 10), (35, 1.2, 8)), ((26, 3.8, 10), (35, 1.2, 8)), ((60, 4, 10), (1.2, 24, 8)), ((26, 4, 10), (1.2, 24, 11))):
        p.box(low, size, boards(m, "7f8f84", 0 if size[0] > 2 else 1, 2.8))
    for x in (26, 43, 59.5):
        p.box((x, 27.8, 9), (1.6, 0.9, 9.4), m.plain("4a5a58", 0.6))
    for i, (x, y, z) in enumerate(((29, 7, 10.6), (29, 17, 10.6), (42, 6, 10.6), (30, 11, 18))):
        p.box((x, y, z), (11, 9, 7.2), boards(m, ["94754f", "8b6e4c", "7d6248", "9a7c56"][i], 0, 2.4, seed=i))
    p.ball((49, 20, 14), (5, 5, 5), m.plaster("b8a888"))
    # The cab narrows toward its one wheel.
    p.cone((6.6, 14.2, 5.2), (6.6, 17.8, 5.2), 5.2, 5.2, dark)
    p.cone((6.6, 14, 5.2), (6.6, 18, 5.2), 2.3, 2.3, m.plain("a8a49c", 0.4))
    p.box((12, 5, 7), (14, 22, 12), m.plain(paint, 0.0))
    p.ball((12.5, 16, 12.5), (10, 9.6, 6.6), m.plain(paint, 0.5))  # The bonnet.
    p.cone((6.6, 12.2, 7), (6.6, 19.8, 7), 6.6, 6.6, lambda q, n, o: Paint(m.ramp(paint), -0.2, keep=q[:, 2] > 7.5))  # Over the wheel.
    glass, rim = m.ramp("5a6a84"), m.ramp("3f5f5e")
    def window(wide, tall, parts):
        def look(a, z):
            edge = (np.mod(a, wide / parts) < 0.9) | (a > wide - 0.9) | (z < 0.9) | (z > tall - 0.9)
            return Paint(np.where(edge, rim, glass), np.where(edge, 0.6, 0.4 + 1.1 * (np.mod(a + z, 9) < 2.5)))
        return look
    p.box((13.5, 5, 19), (12.5, 22, 10.5), m.plain(paint, 0.3))
    panel(m, LEFT, 13.5, 6, 19.5, 20, 9, window(20, 9, 2))
    panel(m, FRONT, 27, 15, 19, 9.6, 9, window(9.6, 9, 1))
    panel(m, FRONT, 27, 14.6, 8, 10.6, 10.6, lambda a, z: Paint(m.ramp(paint), np.where((a < 0.6) | (a > 10) | (z < 0.6), -1.6, 0.5)))
    p.box((12, 4, 29), (15, 24, 1.8), m.plain("8a9a90", 0.8))
    for y in (8.4, 23.6):  # Lamps, out now that it is parked.
        p.ball((7.6, y, 14.6), (2.4, 2.3, 2.3), m.plain("c8c4b4", 1.0))


# The train. Cars are five cells long and run on into each other, with their front at x = 0.
CAR, WAIST, TOP = 160, 23, 43
LOWER, UPPER = "5a6c5c", "b9a988"  # No line had quite these.
DOORS = (26, 80, 134)


def train_front(m):
    """The first car: lit windows over the driver's place, one large lamp, and what takes power from the wire."""
    _car(m)
    p = m.p
    glass, frame, lower, upper = m.ramp("d8b070", 1.0, True), m.ramp("3c3438"), m.ramp(LOWER), m.ramp(UPPER)
    def face(a, z):
        z = z + 11
        pane = (z > 25.5) & (z < 36.5) & (np.mod(a - 1.2, 8.0) > 1.0) & (a > 1.2) & (a < 24.8)
        rim = (z > 24.7) & (z < 37.3) & ~pane
        return Paint(np.where(pane, glass, np.where(rim, frame, np.where(z < WAIST, lower, upper))), np.where(pane, 0.1 - 0.16 * np.abs(a - 13), 0.5), glow=pane)
    panel(m, LEFT, 1, 3, 11, 26, 32, face)
    p.box((-1.2, 3, 9), (2, 26, 3), m.plain("3a3640", 0.7))
    p.cone((-0.9, 16, 41.5), (1.5, 16, 41.5), 3.6, 3.6, m.plain("4a4650", 0.6))
    p.cone((-1.2, 16, 41.5), (1.4, 16, 41.5), 2.7, 2.7, m.plain("ffe9b0", 1.0, glow=True))
    for y in (6.5, 25.5):
        p.cone((-0.6, y, 19), (1, y, 19), 1.4, 1.4, m.plain("8a3a34", 0.3))
    thick = 0.5 if m.fine else 0.8
    for y in (10, 22):
        rod(m, (100, y, 52), (112, y, 58), thick, IRON, 0.9)
        rod(m, (112, y, 58), (102, y, 64), thick, IRON, 0.9)
        rod(m, (124, y, 52), (112, y, 58), thick, IRON, 0.6)
    p.box((100, 7, 63.6), (4, 18, 1), m.plain(IRON, 1.2))
    p.box((98, 10, 50), (26, 12, 1.6), m.plain(IRON, 0.4))


def train_car(m):
    _car(m)
    m.p.box((-2, 10, 12), (4, 12, 26), m.plain("2e2a34", 0.3))  # The way through to the next one.


def _car(m):
    p = m.p
    p.box((4, 6, 3), (152, 20, 8), m.plain("2c2832", 0.0))
    for x in (20, 36, 124, 140):
        p.cone((x, 25, 5), (x, 27.5, 5), 4.8, 4.8, m.plain("4a4650", 0.3))
    p.box((58, 24, 4), (40, 3, 6), m.plain("3c3842", 0.4))
    p.box((1, 3, 10), (158, 26, TOP - 10), _side(m))
    p.box((0.6, 2.4, TOP - 0.6), (158.8, 27.2, 1.6), m.plain("77737c", -0.6))
    edges = [(16 - 13.6 * np.cos(a), TOP + 7.4 * np.sin(a)) for a in np.linspace(0, np.pi, 13)]
    for i, ((y, z), (y1, z1)) in enumerate(zip(edges, edges[1:])):  # Rounded, in pieces that lean.
        long = np.hypot(y1 - y, z1 - z) + 0.4
        p.box((0.6, (y + y1) / 2 - long / 2, (z + z1) / 2 - 1), (158.8, long, 2), m.plain("77737c", 0.9 - 0.15 * i), tilt=turn(np.degrees(np.arctan2(z1 - z, y1 - y)), 0))
    for x in (1, 157.4):
        p.cone((x, 16, TOP), (x + 1.6, 16, TOP), 7.6, 7.6, m.plain("77737c", 0.0), squash=1.78)
    for x in (22, 52, 82, 142):  # Vents.
        p.box((x, 12.5, 49), (9, 7, 2.4), m.plain("77737c", 0.9))


def _side(m):
    """Wide bands of window between the doors: with narrow ones the train would flicker as it passes."""
    lit, dim, frame = m.ramp("f2c070", 1.0, True), m.ramp("dca860", 1.0, True), m.ramp("4a4040")
    lower, upper, door = m.ramp(LOWER), m.ramp(UPPER), m.ramp("8c8670")
    def look(q, n, o):
        a, z = q[:, 0], q[:, 2]
        away = np.min([np.abs(a - x) for x in DOORS], axis=0)
        is_door = away < 9
        pane = (z > 26) & (z < 37.5)
        in_door = is_door & pane & (away > 1.4) & (away < 7.2)
        in_bay = ~is_door & pane & (away > 11.5) & (a > 4) & (a < 156)
        bar = in_bay & (np.abs(away - 19.2) < 0.45) & m.fine
        # Those who sit with their back to the window, and a few who stand.
        seat = np.floor(a / 5.2)
        there = dice(seat, seed=14) < 0.5
        x = np.mod(a, 5.2) - 2.6
        high = 29.2 + 3.0 * (dice(seat, seed=15) < 0.2)
        someone = there & ((np.hypot(x, z - high) < 1.75) | ((np.abs(x) < 2.3) & (z < high - 1.5)))
        glow = (in_door | in_bay) & ~bar
        ramps = np.where(in_bay & ~bar, lit, np.where(in_door, dim, np.where(pane & (away > 10.7) & ~is_door | bar, frame, np.where(is_door, door, np.where(z < WAIST, lower, upper)))))
        value = np.where(glow, np.where(someone & in_bay, -1.5, 0.6 + 0.1 * (z - 32)), 0.1)
        value = np.where(is_door & ~glow, np.where((away < 0.5) | (away > 8.4), -1.6, 0.3), value)
        value = np.where(~is_door & (np.abs(z - WAIST) < 0.6), -1.2, value)
        return Paint(ramps, value, glow=glow)
    return look


def mast(m):
    """Between the tracks, with an arm over each for the wire. It stands along y."""
    p = m.p
    p.box((14.8, 14.8, 0), (2.4, 2.4, 78), m.plain("5f5b66", 0.3))
    p.box((13, 13, 0), (6, 6, 3), m.plaster(CONCRETE))
    p.box((15.2, -20, 72), (1.6, 72, 1.6), m.plain("5f5b66", 0.6))
    for y in (-16, 48):
        rod(m, (16, y, 72), (16, y, 66), 0.5 if m.fine else 0.7, "c4c4cc", 0.2)
        rod(m, (16, 16, 62), (16, y * 0.5 + 8, 72), 0.5 if m.fine else 0.7, "5f5b66", 0.4)


# Who comes by

def cyclist(m):
    _cyclist(m, 0.0)


def cyclist_later(m):
    """Half a turn of the pedals on."""
    _cyclist(m, np.pi)


def _cyclist(m, turned):
    """On the way home from work, toward the largest x."""
    bicycle(m)
    p = m.p
    shirt, trousers, shoe = m.plain("b4b8bc", 0.3), m.plain("4a5068", 0.1), m.plain("33282a")
    with p.within():
        p.begin((0, 0, 0))
        for side in (-1, 1):
            a = turned + (np.pi if side > 0 else 0)
            foot = (14.5 + 2.8 * np.cos(a), 16 + side * 2.2, 5 + 2.8 * np.sin(a))
            knee = (17.2 + 0.8 * np.cos(a), 16 + side * 2.4, 12.2 + 1.6 * np.sin(a))
            p.limb([(11.5, 16 + side * 1.6, 15.5), knee], [2.0, 1.7], trousers)
            p.limb([knee, foot], [1.6, 1.2], trousers)
            p.ball((foot[0] + 0.8, foot[1], foot[2] - 0.4), (2.0, 1.2, 1.0), shoe)
        p.cone((11.3, 16, 14.6), (13.4, 16, 22.5), 3.0, 3.3, shirt)
        p.ball((13.5, 16, 22.4), (2.8, 3.9, 2.4), shirt)
        for side in (-1, 1):
            p.limb([(13.8, 16 + side * 3.7, 22.4), (16.6, 16 + side * 4.3, 18.4), (19.4, 16 + side * 3.0, 16)], [1.5, 1.2, 1.0], shirt)
        p.cone((13.7, 16, 23.5), (14.2, 16, 26), 1.3, 1.3, m.plain(people.SKIN))
        p.begin((14.6, 16, 29), people.yaw_to((1, 0)))
        people.head(m, (0, 0, 0), 1.0, "2c2430", "crop", hat="8f7f66")
