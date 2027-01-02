"""The stalls and the gate. A stall is 64 wide and 32 deep, with its front at the largest y.

Each has one sign, at its front. From behind, where it can't be read, people look over a low
back onto what is sold, so nothing tall may stand or hang there. Roofs end well before the
counters do, or the cloth at the front would hide whoever stands behind it.

In the half-size set food, fish, bottles and ribs are fewer and fatter, as thin ones run together.
"""
import numpy as np
import signs
from painter import Paint, dice, noise, turn
from people import person

WOOD, DARK, CREAM, RED, NAVY, IRON = "a8744a", "6a4631", "f2e3c2", "c43a2b", "2c4488", "4a4a56"
BLACK = "2a2026"


def rod(m, a, b, r, code, tone=0.0):
    m.p.cone(a, b, r, r, m.plain(code, tone))


def tub(m, foot, radius, height, code, tone=0.0, look=None, top=None):
    x, y, z = foot
    m.p.cone((x, y, z), (x, y, z + height), radius * 0.92, radius, look or m.plain(code, tone))
    if top:
        m.p.cone((x, y, z + height - 0.1), (x, y, z + height + 0.05), radius * 0.78, radius * 0.78, m.plain(top, 0.2))


def paper_lantern(m, at, code="f2472c", size=1.0):
    """A small one. `at` is its middle."""
    x, y, z = at
    p = m.p
    rod(m, (x, y, z + 6.5 * size), (x, y, z + 9 * size), 0.35 if m.fine else 0.6, BLACK)
    p.cone((x, y, z - 6.6 * size), (x, y, z - 5.2 * size), 1.8 * size, 2.1 * size, m.plain(BLACK, 0.4))
    p.ball((x, y, z), np.array([3.9, 3.9, 6.2]) * size, m.paper(code, 2, 6.2 * size, z, 2.2 if m.fine else 4.0))
    p.cone((x, y, z + 5.0 * size), (x, y, z + 6.6 * size), 2.1 * size, 1.8 * size, m.plain(BLACK, 0.6))


def _lamp(m, at, top):
    """A bare bulb under an enamel shade."""
    x, y, z = at
    rod(m, (x, y, z + 3), (x, y, top), 0.3, BLACK)
    m.p.ball((x, y, z - 0.6), (1.5, 1.5, 1.7), m.plain("fff2c0", 1.5, glow=True))
    m.p.cone((x, y, z + 0.4), (x, y, z + 3.2), 3.6, 1.1, m.plain("4f8a7a", 0.5))


def _planks(m, code, long, width, tone=0.0, **more):
    """Boards, twice as wide in the half-size set, where every gap is a whole pixel."""
    return m.wood(code, long, width if m.fine else width * 2, tone, **more)


def _vendor(m, at, top, bottom, **more):
    """Faces the front, and looks to whichever side of it the viewer is on."""
    side = np.sign(m.p.base[0, 0] + m.p.base[1, 0])
    person(m, at, (0.2 * side, 1), "shirt", top, bottom, look=-30 * side, **more)


def _post(m, low, size, code=DARK, tone=0.5):
    m.p.box(low, size, m.wood(code, 2, 9, tone) if m.fine else m.plain(code, tone))


def _hanging(m, low, every, deep):
    """Cuts the lower edge of a cloth in half rounds."""
    def keep(q):
        u = np.mod(q[:, 0], every) / every - 0.5
        return q[:, 2] > low + deep * (np.abs(u) * 2) ** 2.2
    return keep


def _awning(m, back, front, deep, codes, side):
    """Striped cloth that slopes down from height `back` to `front`, with a cloth at either end."""
    p, fall = m.p, (back - front) / deep
    p.box((0, deep / 2 - np.hypot(deep, back - front) / 2 - 0.5, (back + front) / 2 - 0.7), (64, np.hypot(deep, back - front) + 1, 1.3),
          m.cloth(codes, 8, folds=0.28, every=8), tilt=turn(-np.degrees(np.arctan(fall)), 0))
    def end(q):
        under = back - q[:, 1] * fall
        return (q[:, 2] < under) & (q[:, 2] > under - 5.5 + 1.5 * np.abs(np.sin(q[:, 1] * 0.55)))
    for x in (0, 63.2):
        p.box((x, 0.5, front - 8), (0.8, deep - 0.5, back - front + 8), m.cloth([side], 64, 1, 0.2, 6, keep=end))


def yakitori(m):
    """A charcoal grill under a striped awning."""
    p = m.p
    # A low wall, and behind it what the grill needs: bales of charcoal, and leeks.
    p.box((4, 6, 0), (56, 1.5, 18), _planks(m, DARK, 2, 5, 0.3, nails=True))
    p.box((3, 5.5, 18), (58, 2.5, 2), m.wood(DARK, 0, 9, 0.6))
    for x, z in ((8, 2.6), (8, 7.4), (21, 2.6)):
        _bale(m, (x, 2.8, z))
    _leeks(m, (40, 0.6, 0))
    for x, y, h in ((2, 1, 66), (60, 1, 66), (2, 20, 57), (60, 20, 57)):
        _post(m, (x, y, 0), (2, 2, h))
        p.box((x - 0.5, y - 0.5, 0), (3, 3, 2.5), m.plain("6a6570"))
    p.box((20, 8, 0), (22, 8, 3), m.wood(DARK, 0, 4.5))
    # The counter: boards, a rail worn smooth, and a strip along the foot.
    p.box((4, 17, 0), (56, 12, 16), _planks(m, WOOD, 2, 5.5, nails=True))
    p.box((3.5, 28.8, 0), (57, 1, 2.6), m.wood(DARK, 0, 9))
    if m.fine:
        p.box((3.5, 28.8, 12.6), (57, 1, 1.8), m.wood(DARK, 0, 9, 0.5))
    p.box((2.5, 16, 16), (59, 15, 2), _planks(m, "c08e5c", 0, 3.7, 0.3, worn=0.6))
    _grill(m)
    # Sauce with its brush, a stack of plates, a jar of sticks.
    tub(m, (44, 24, 18), 3.3, 6.0, "6d3a2a", 0.4, top="2e150e")
    rod(m, (44.5, 23.5, 22), (46.5, 22, 30), 0.4 if m.fine else 0.7, "e9d2a0", 0.6)
    every = 1.25 if m.fine else 2.5
    plates = lambda q, n, o: Paint(m.ramp("dfe6ee"), np.where(n[:, 2] > 0.9, np.where(np.hypot(o[:, 0], o[:, 1]) > 2.5, 0.6, -0.5), np.where(np.mod(o[:, 2], every) < every * 0.4, -1.3, 0.4)))
    p.cone((52, 25, 18), (52, 25, 23), 3.0, 3.3, plates)
    tub(m, (57.5, 21, 18), 1.7, 4.4, "3f6a94", 0.3)
    for dx, dy in ((-0.7, 0), (0.6, 0.5), (0.1, -0.7)) if m.fine else ((0, 0),):
        rod(m, (57.5 + dx, 21 + dy, 21), (57.5 + dx * 2.2, 21 + dy * 2.2, 27), 0.3 if m.fine else 0.8, "f0dcae", 0.7)
    _awning(m, 67, 58, 23, [RED, CREAM], RED)
    ink = m.lettering(signs.YAKITORI, 32, 56.5, (62, 13))
    p.box((0, 22.5, 41), (64, 1, 17.4), m.cloth(["ad2c20"], 64, folds=0.16, every=8, lettering=ink, keep=_hanging(m, 41.8, 8, 2.6)))
    _lamp(m, (50, 19, 39), 58)
    for x in (1.5, 62.5):
        paper_lantern(m, (x, 25, 36))
    with p.within():
        _vendor(m, (30, 12), "3d5fa6", "3b3a4c", band="towel", apron="f0e8d4", height=3)


def _grill(m):
    """An iron trough, coals, and skewers turned at different times."""
    p = m.p
    p.box((5, 19, 18), (34, 9.5, 3.4), m.wood(IRON, 0, 20, 0.2))
    p.box((6, 20, 20.6), (32, 7.5, 1.0), m.coals())
    for y in (20.5, 27.3):
        rod(m, (5, y, 22), (39, y, 22), 0.4, "8b8d9a", 0.8)
    rng = np.random.default_rng(3)
    stick, pieces = (0.33, [(19.6 + i * 1.95, 1.25, 0.95) for i in range(5)]) if m.fine else (0.6, [(20.4, 2.2, 1.8), (23.6, 2.0, 1.4), (26.8, 2.2, 1.8)])
    for x in np.arange(7.6, 37.5, 3.35 if m.fine else 5.9):
        rod(m, (x, 17.8, 22.8), (x, 30.8, 22.8), stick, "f0d9a0", 0.6)
        done = ["a85a2a", "8c4522", "b86a34"][rng.integers(3)]
        for j, (y, wide, long) in enumerate(pieces):
            code = ("a9c45e" if rng.random() < 0.5 or not m.fine else "dfe3b0") if j % 2 else done
            p.ball((x, y, 23.0), (wide, long, 1.05), _glazed(m, code))


def _glazed(m, code):
    ramp = m.ramp(code)
    return lambda q, n, o: Paint(ramp, np.where(n[:, 2] + 0.35 * n[:, 1] > 0.9, 1.5, 0.2))


def _bale(m, at):
    """Charcoal wrapped in straw, black where the ends are open."""
    x, y, z = at
    every = 1.2 if m.fine else 3.0
    straw = lambda q, n, o: Paint(m.ramp("bda061"), np.where(np.mod(np.arctan2(n[:, 1], n[:, 2]) * 2.5, every) < every * 0.35, -0.9, 0.4))
    m.p.cone((x, y, z), (x + 12, y, z), 2.4, 2.4, straw)
    for i in (2.5, 9.5):
        m.p.cone((x + i - 0.5, y, z), (x + i + 0.5, y, z), 2.6, 2.6, m.plain("6f5530"))
    for i in (-0.1, 11.6):
        m.p.cone((x + i, y, z), (x + i + 0.5, y, z), 1.8, 1.8, m.plain("2b2830", 0.3))


def _leeks(m, at):
    """A box of them, white at the foot and green at the top."""
    x, y, z = at
    count, thick = (7, 0.8) if m.fine else (4, 1.3)
    for i in range(count):
        a = x + 1.6 + i * 12.8 / (count - 1)
        lean = (dice(np.array([i]), seed=3)[0] - 0.5) * 3
        m.p.cone((a, y + 2, z + 3), (a + lean * 0.5, y + 2, z + 11), thick, thick, m.plain("eef0d6", 0.3))
        m.p.cone((a + lean * 0.5, y + 2, z + 11), (a + lean * 1.3, y + 1.6, z + 17), thick, thick * 0.6, m.plain("6f9a48", 0.3 * (i % 3)))
    m.p.box((x, y, z), (16, 4, 7), m.wood("c89b3e", 0, 3.5, nails=m.fine))


def ramen(m):
    """A cart on two wheels with a roof of its own, a curtain, and stools."""
    p = m.p
    for x in (2.4, 61.6):
        _wheel(m, x, 19, 11)
    rod(m, (1, 19, 11), (63, 19, 11), 0.9, "3a3440")
    p.box((6, 12, 6), (52, 14, 14), _planks(m, "a66f45", 0, 4.7, 0.1))
    for i, x in enumerate((7.5, 24, 40.5)):  # Drawers with brass pulls.
        for z in (7.4, 13.6):
            p.box((x, 26, z), (15.5, 0.7, 5.2), m.wood("b57d4e", 0, 9, 0.5, seed=i + int(z)))
            rod(m, (x + 6.2, 27.2, z + 2.8), (x + 9.4, 27.2, z + 2.8), 0.5, "d9ad52", 0.9)
    p.box((4, 11, 20), (56, 17.5, 2), _planks(m, "c4935f", 0, 4.3, 0.4, worn=0.6))
    for x in (4, 58):
        for y, low in ((1.5, 0), (19, 22)):
            _post(m, (x, y, low), (2, 2, 62 - low))
    # Bowls in use and in a stack, chopsticks, and steaming pots.
    for x in (14, 24.5):
        p.cone((x, 24.3, 22), (x, 24.3, 25.4), 1.7, 3.7, _rimmed(m))
        p.cone((x, 24.3, 25.3), (x, 24.3, 25.5), 3.1, 3.1, _noodles(m))
    bowls, tall = (5, 1.5) if m.fine else (3, 2.5)
    for i in range(bowls):
        p.cone((10, 15.5, 22 + i * tall), (10, 15.5, 22 + (i + 1.3) * tall), 2.0, 3.3, m.plain("f4efe6", 0.4) if i % 2 == 0 else m.plain("c9483a", 0.2))
    tub(m, (33.5, 25, 22), 1.7, 4.0, "7a3a2a", 0.3)
    for dx, dy in ((-0.6, 0.2), (0.5, 0.5), (0.1, -0.6), (0.9, -0.2)) if m.fine else ((0, 0),):
        rod(m, (33.5 + dx, 25 + dy, 25), (33.5 + dx * 2, 25 + dy * 2, 30.5), 0.3 if m.fine else 0.8, "e6c690", 0.6)
    tub(m, (50, 18.5, 22), 6.2, 8.5, "a7aebb", look=_steel(m), top="9a6636")
    p.cone((50, 18.5, 30.3), (50, 18.5, 31.0), 6.6, 6.6, lambda q, n, o: Paint(m.ramp("c6ccd8"), 0.8, keep=np.hypot(o[:, 0], o[:, 1]) > 5.1))
    # The ladle leans, and ends below the sign: upright and pale it looked like a stroke of the last character.
    rod(m, (48, 17, 30), (46, 13, 33.5), 0.45 if m.fine else 0.7, "8a8f9c", 0.4)
    # The roof: ribbed tin on boards, and a chimney with a hat.
    p.prism((-1, -1, 61), (66, 25, 13), m.tiles("4d7268", 5.5, 30, gable=m.wood("8a5c3c", 2, 3.5)))
    p.box((-1.5, 10.2, 73), (67, 2.6, 1.6), m.plain("3f5f58", 0.8))
    p.box((-1, 23, 60), (66, 1.2, 2), m.wood(DARK, 0, 9, 0.5))
    tub(m, (51, 5, 61), 2.1, 21, IRON, 0.3)
    p.cone((51, 5, 82.5), (51, 5, 85), 3.5, 0.8, m.plain(IRON, 0.8))
    ink = m.lettering(signs.RAMEN, 32, 57.6, (54, 13))
    gap = 0.55 if m.fine else 0.5
    def panels(q):
        # Between the characters, which a slit would cut into.
        slit = (q[:, 2] < 48) & (np.abs(q[:, 0][:, None] - [19.5, 32.5, 45.5]).min(1) < gap)
        return ~slit & (q[:, 2] > 44.0 + 0.5 * np.sin(q[:, 0] * 0.9))
    p.box((4, 21.5, 43), (56, 1, 18), m.cloth([NAVY], 64, folds=0.2, every=7, lettering=ink, keep=panels))
    rod(m, (3, 22.3, 59.6), (61, 22.3, 59.6), 0.7, "c99f62", 0.5)
    _lamp(m, (20, 17, 42), 60)
    paper_lantern(m, (62.5, 25, 43))
    with p.within():
        _vendor(m, (27, 8.3), "efe9de", "54566a", band="cap", apron="b9cbe2")
        for x in (9, 20):
            _stool(m, (x, 25.6))


def _stool(m, at):
    p = m.p
    p.begin(at)
    for a, b in ((0.6, 0.3), (6.4, 0.3), (0.6, 5.7), (6.4, 5.7)):
        p.cone((a, b, 0), (3.5 + (a - 3.5) * 0.7, 3 + (b - 3) * 0.7, 7.5), 0.65, 0.65, m.plain(DARK, 0.7))
    p.cone((3.5, 3, 7.2), (3.5, 3, 9.4), 3.5, 3.5, m.plain("bd3b30", 0.5))
    if m.fine:
        p.cone((3.5, 3, 7.6), (3.5, 3, 8.3), 3.62, 3.62, m.plain("d9dbe2", 0.8))


def _rimmed(m):
    low = 2.1 if m.fine else 1.8
    return lambda q, n, o: Paint(np.where((o[:, 2] > low) & (o[:, 2] < 2.9), m.ramp(RED), m.ramp("f6f1e8")), 0.3)


def _noodles(m):
    def look(q, n, o):
        wave = np.sin(o[:, 0] * 3.2 + np.sin(o[:, 1] * 1.9) * 1.6) if m.fine else np.ones(len(o)) * 0.5
        pork, leek = np.hypot(o[:, 0] - 1, o[:, 1] + 0.7) < 1.1, np.hypot(o[:, 0] + 1.4, o[:, 1]) < 0.9
        ramp = np.where(pork, m.ramp("e79a86"), np.where(leek, m.ramp("7fa04a"), m.ramp("efc763")))
        return Paint(ramp, np.where(wave > 0.2, 1.0, -0.4))
    return look


def _steel(m):
    def look(q, n, o):
        side = n[:, 1] - n[:, 0]
        return Paint(m.ramp("a7aebb"), np.where(np.abs(side - 0.35) < 0.16, 1.7, np.where(side < -0.9, -0.9, 0.0)) - 1.1 * (np.mod(o[:, 2], 8) < m.px))
    return look


def _wheel(m, x, y, z):
    spokes, thick = (10, 0.62) if m.fine else (6, 0.95)
    def look(q, n, o):
        a, b = q[:, 1] - y, q[:, 2] - z
        away = np.hypot(a, b)
        angle = np.mod(np.arctan2(b, a) / (2 * np.pi) * spokes, 1) - 0.5
        spoke = np.abs(angle) * away * 2 * np.pi / spokes < thick
        rim, hub = away > 8.6, away < 2.6
        tone = np.where(rim & (away > 10.1), -1.4, np.where(hub, 0.9, 0.4)) - 0.8 * (np.abs(away - 8.8) < m.px / 2)
        return Paint(np.where(away > 10.1, m.ramp(IRON), m.ramp("96633f")), tone, keep=rim | hub | spoke)
    m.p.cone((x - 1.2, y, z), (x + 1.2, y, z), 11, 11, look)
    rod(m, (x - 2.3, y, z), (x + 2.3, y, z), 1.5, IRON, 0.6)


# Where the fish are, which way they swim in degrees, and how long they are.
FISH = [(9, 18, 20, 1.0), (19, 25, 200, 1.1), (26, 18, -30, 0.9), (34, 24, 160, 1.0), (41, 18, 10, 1.1), (49, 25, -20, 1.0),
        (55, 18, 190, 0.9), (8, 26, 60, 0.9), (45, 21, 140, 0.8), (14, 21, 100, 0.8), (29, 27, 15, 0.8), (37, 20, -60, 0.8), (23, 21, 150, 0.7), (56, 25, 75, 0.8)]


def goldfish(m):
    """A low tub of goldfish to scoop from, and the catch hanging in bags."""
    p = m.p
    # The tub: planks held by iron bands, as they were before plastic, with a broad rim.
    p.box((1, 12, 0), (62, 19, 9), _planks(m, WOOD, 2, 4.4))
    for z in (2, 6):
        p.box((0.6, 11.6, z), (62.8, 19.8, 1), m.plain(IRON, 0.4))
    for low, size in (((0, 11, 9), (64, 3, 2)), ((0, 29, 9), (64, 3, 2)), ((0, 14, 9), (3, 15, 2)), ((61, 14, 9), (3, 15, 2))):
        p.box(low, size, m.wood("c99a66", 0 if size[0] > 5 else 1, 20, 0.4, worn=0.6))
    p.box((3, 14, 8), (58, 15, 1.6), _water(m))
    for i, (x, y, way, size) in enumerate(FISH if m.fine else FISH[:8]):
        _fish(m, (x, y, 9.7), way, size if m.fine else size * 1.25, "fff0e0" if i % 4 == 2 else "ff6a26")
    # Hoops with thin paper in them, to scoop with until they tear, and a bowl for the catch.
    for x, way in ((22, -25), (37, 15), (51, -10)):
        _scoop(m, (x, 30.4, 11.2), way)
    for x, y in ((8, 30), (58, 30)):
        p.cone((x, y, 11), (x, y, 13.6), 2.0, 3.3, _rimmed(m))
        p.cone((x, y, 13.5), (x, y, 13.7), 2.7, 2.7, m.plain("8fd0ea", 0.8))
    # Behind it a low box with spare bowls.
    p.box((6, 1, 0), (16, 6, 7), _planks(m, "5f86a8", 0, 3.5))
    for x in (10, 17.5):
        for i in range(3 if m.fine else 2):
            tall = 1.4 if m.fine else 2.2
            p.cone((x, 4, 7 + i * tall), (x, 4, 7 + (i + 1.3) * tall), 1.8, 2.9, m.plain("f4efe6", 0.4) if i % 2 == 0 else m.plain("5f9fc4", 0.3))
    tub(m, (50, 4, 0), 4.2, 8, "9aa3b4", look=_steel(m), top="6fb4dc")  # Water to top it up.
    for x, y, h in ((1, 1, 57), (61, 1, 57), (1, 11, 53), (61, 11, 53)):
        _post(m, (x, y, 0), (2, 2, h), "d8c8a4", 0.2)
    _awning(m, 58, 53, 13, ["4f9cc0", CREAM], "4f9cc0")
    ink = m.lettering(signs.GOLDFISH, 32, 51.6, (64, 14))
    p.box((0, 12.5, 35.5), (64, 1, 17.6), m.cloth(["fbf1da"], 64, folds=0.12, every=8, lettering=ink, ink="1c1f52", keep=_hanging(m, 36, 8, 1.6)))
    rod(m, (1, 15, 37.5), (63, 15, 37.5), 0.6, "b9a765", 0.4)
    for x, swims in ((6, 1), (14.5, -1), (49.5, 1), (58, -1)):
        _bag(m, (x, 15, 28.5), swims)
    with p.within():
        _vendor(m, (32, 7), "c8607a", "54566a", style="bob", band="scarf", apron="fbf4e6")


def _water(m):
    """Lit from above by the stall itself, so that the fish can be seen at night."""
    ramp = m.ramp("3c98d4", 0.8, True)
    def look(q, n, o):
        ripple = np.abs(noise(q[:, 0] / 4.5, q[:, 1] / 3, 2) - 0.5)
        near_edge = np.minimum(np.minimum(q[:, 0] - 3, 61 - q[:, 0]), np.minimum(q[:, 1] - 14, 29 - q[:, 1]))
        return Paint(ramp, np.where(ripple < (0.035 if m.fine else 0.05), 1.0, 0.0) - 1.2 * (near_edge < 1), glow=True)
    return look


def _fish(m, at, way, size, code):
    """Seen from above: a body and a tail."""
    p, c, tilt = m.p, np.array(at), turn(way)
    spot = lambda x, y: c + tilt @ np.array([x, y, 0]) * size
    for side in (-1, 1):
        p.ball(spot(-2.9, side * 0.75), np.array([1.5, 0.7, 0.3]) * size, m.plain(code, -0.9, glow=True), tilt=turn(way - side * 28))
    p.ball(c, np.array([2.3, 1.15, 0.6]) * size, m.plain(code, 0.5, glow=True), tilt=tilt)
    if m.fine:
        p.ball(spot(0.5, 0), np.array([1.2, 0.4, 0.75]) * size, m.plain(code, 1.8, glow=True), tilt=tilt)


def _scoop(m, at, way):
    p, c = m.p, np.array(at)
    out = turn(way) @ np.array([1.0, 0, 0])
    p.cone(c, c + [0, 0, 0.5], 2.7, 2.7, lambda q, n, o: Paint(np.where(np.hypot(o[:, 0], o[:, 1]) > (2.0 if m.fine else 1.8), m.ramp("d8452f"), m.ramp("fffaf0")), 0.6))
    rod(m, c + out * 2.6 + [0, 0, 0.4], c + out * 7 + [0, 0, 0.4], 0.5 if m.fine else 0.8, "d8452f", 0.5)


def _bag(m, at, swims):
    """Water in a clear bag with one fish in it, on a red string."""
    x, y, z = at
    p = m.p
    rod(m, (x, y, z + 4), (x, y, z + 9), 0.35 if m.fine else 0.6, "d8452f", 0.5)
    p.cone((x, y, z + 2.6), (x, y, z + 5.4), 1.7, 0.9, m.plain("e2f5fb", 0.8, glow=True))
    water, fish, white = m.ramp("9fd8ee", 1.0, True), m.ramp("ff6a26", 1.0, True), m.ramp("f4fcff", 1.0, True)
    def look(q, n, o):
        # Painted on across the line of sight, so that it shows from every side.
        at = o @ m.p.base.T
        a, up = (at[:, 0] - at[:, 1]) * swims - 0.5, at[:, 2] - (at[:, 0] + at[:, 1]) / 2
        b = up + 0.9
        body = np.hypot(a / 2.1, b / 1.3) < 1
        tail = (a < -1.3) & (a > -3.1) & (np.abs(b) < (-0.7 - a) * (0.75 if m.fine else 1.3))
        air = up > 2.0
        ramp = np.where(body | tail, fish, np.where(air, white, water))
        return Paint(ramp, np.where(body | tail, 0.3, 0.3 + up * 0.25), glow=True)
    p.ball((x, y, z), (3.3, 3.3, 3.9), look)


def taiyaki(m):
    """An iron griddle with a row of fish in it, and a wooden one on the roof."""
    p = m.p
    # Behind it, low: a sack of flour and tins of bean paste.
    p.ball((12, 5, 4.5), (5.5, 4, 5.5), m.plain("e6dcc4", 0.2))
    p.cone((12, 5, 8.6), (12, 5, 11), 1.6, 2.6, m.plain("d6c8a6", 0.3))
    for x, z in ((46, 0), (54, 0), (50, 7)):
        tub(m, (x, 4.5, z), 3.7, 6.6, "b0553a", 0.3, top="c9cdd6")
    for x, y, h in ((2, 2, 60), (60, 2, 60), (2, 20, 55), (60, 20, 55)):
        _post(m, (x, y, 0), (2, 2, h), "8a5c3c", 0.3)
    p.box((4, 16, 0), (56, 13, 15), _planks(m, "b98a52", 2, 7, 0.1, nails=True))
    p.box((3.5, 28.8, 0), (57, 1, 2.4), m.wood(DARK, 0, 9))
    p.box((2.5, 15, 15), (59, 16, 2), _planks(m, "d0a568", 0, 4, 0.3, worn=0.6))
    # The griddle on its fire.
    p.box((6, 17.5, 17), (29, 11.5, 2.2), m.coals())
    p.box((5.5, 17, 19), (30, 12.5, 1.8), m.wood(IRON, 0, 20, 0.2))
    across = (10.5, 17.2, 23.9, 30.6) if m.fine else (12, 20.5, 29)
    for x in across:
        for y, done in ((20.4, "c98436"), (26.0, "e0a24c")):
            _cake(m, (x, y, 21.2), 0, done, 1.0 if m.fine else 1.25)
    for x in (8, 33):
        rod(m, (x, 29.5, 20), (x, 32, 20.5), 0.5 if m.fine else 0.8, "8b8d9a", 0.6)
    # Done: a rack of them standing up, and paper bags to take them in.
    p.box((39, 21, 17), (13, 8, 1.4), m.wood("9a6b42", 0, 3, 0.4))
    for i in range(4 if m.fine else 3):
        _cake(m, (45.5, 22.4 + i * (1.9 if m.fine else 2.7), 20.9), 0, "d8953f", 1.35, up=True)
    for i in range(3 if m.fine else 2):
        p.box((54.5 + i * 0.5, 20 + i * 2.6, 17), (5, 1.4 if m.fine else 1.8, 6.5), m.plain("f3ead6", 0.5 - 0.4 * (i % 2)))
    # A tiled-looking roof of ochre cloth, and the fish that says what it is from afar.
    _awning(m, 61, 54, 23, ["d9982f", CREAM], "d9982f")
    ink = m.lettering(signs.TAIYAKI, 32, 52.3, (62, 13))
    p.box((0, 22.5, 37), (64, 1, 17), m.cloth(["6b3a24"], 64, folds=0.14, every=8, lettering=ink, keep=_hanging(m, 37.8, 8, 2.0)))
    for x in (22, 42):
        _post(m, (x - 1, 9, 57), (2, 2, 8), DARK, 0.4)
    _board_fish(m, (32, 10, 70.5))
    _lamp(m, (49, 17, 35), 55)
    paper_lantern(m, (62.5, 25, 34), "ffc765")
    with p.within():
        _vendor(m, (35, 11.5), "f0ece0", "4a5a78", band="towel", apron="c4593c")


def _cake(m, at, way, code, size=1.0, up=False):
    """A cake in the shape of a sea bream, lying down, or `up` on its belly and seen from the side."""
    p, c, flat = m.p, np.array(at, float), turn(90, 0) if up else np.eye(3)
    t = turn(way) @ flat
    spot = lambda x, y, z=0.0: c + t @ np.array([x, y, z]) * size
    ramp = m.ramp(code)
    def scales(q, n, o):
        a, b = o[:, 0] / size, o[:, 1] / size
        eye = np.hypot(a + 1.5, b - 0.3) < 0.36
        gill = np.abs(np.hypot(a + 2.6, b) - 1.9) < 0.22
        return Paint(ramp, np.where(m.fine & eye, -2.4, np.where(m.fine & gill, -0.9, 0.6)))
    p.ball(spot(0, 0), np.array([2.7, 1.7, 0.9]) * size, scales, tilt=t)
    for side in (-1, 1):
        p.ball(spot(3.0, side * 0.8), np.array([1.35, 0.8, 0.55]) * size, m.plain(code, 0.1), tilt=turn(way) @ flat @ turn(side * 38))
    p.ball(spot(0.2, 1.5), np.array([1.2, 0.7, 0.5]) * size, m.plain(code, -0.3), tilt=t)


def _board_fish(m, at):
    """Cut from thick boards and painted on both sides, with its head to the left of the front."""
    c, red, white = np.array(at, float), m.ramp("d4532f"), m.ramp("f6e6c6")
    def outline(a, b):
        body = (a / 13.5) ** 2 + (b / 6.6) ** 2 < 1
        tail = (a > 10.5) & (a < 19.5) & (np.abs(b) < 1.2 + (a - 10.5) * 0.78) & ~((a > 16) & (np.abs(b) < (a - 16) * 0.9))
        fin = (a > -6) & (a < 7) & (b > 0) & (b < 8.6 - 0.05 * (a - 1) ** 2)
        return body, tail, fin
    def look(q, n, o):
        a, b = o[:, 0], o[:, 2]
        body, tail, fin = outline(a, b)
        line = m.px * 1.1
        gill = np.abs(np.hypot(a + 13, b) - 6.2) < line
        row = np.mod(a - 2.9 * (np.mod(np.floor((b + 30) / 2.6), 2)) / 2, 2.9) - 1.45
        scale = (a > -5) & (a < 11) & (np.abs(np.hypot(row, np.mod(b + 30, 2.6) - 2.6) - 1.5) < 0.3) & m.fine
        eye = np.hypot(a + 9.4, b - 1.4)
        belly = body & (b < -2.6) & (a > -7)
        ribs = (tail | (fin & ~body)) & (np.mod(a + 0.4 * b, 2.6) < line)
        ramp = np.where((eye < 1.9) | belly, white, red)
        tone = np.where(eye < 0.95, -2.6, np.where(gill | ribs | (scale & ~belly), -1.1, 0.5))
        return Paint(np.where(eye < 0.95, m.ramp(BLACK), ramp), tone, keep=body | tail | fin)
    m.p.box(c - [20, 1.1, 9.5], (40, 2.2, 19), look)
    # Its rim, as a board that is only painted on can't be seen from the side.
    m.p.ball(c, (12.6, 1.6, 6.0), look)


def shooting(m):
    """Prizes on steps, cork guns on the counter, and a board with bulbs around it that shows from far off."""
    p = m.p
    green, red = "3f7a58", "b93a30"
    # Two steps of prizes under red cloth, low enough to look over from behind.
    p.box((3, 2, 0), (40, 7, 15), m.cloth([red], 64, folds=0.2, every=7))
    p.box((3, 9, 0), (40, 6, 9), m.cloth([red], 64, folds=0.2, every=7))
    for (x, y, z), prize in zip([(x, 5.5, 15) for x in (7, 15, 23, 31, 39)] + [(x, 12, 9) for x in (7.5, 15.5, 23.5, 31, 38.5)],
                                "dkbtdbtkdb"):
        _prize(m, (x, y, z), prize)
    for x in (1, 61):
        _post(m, (x, 2, 0), (2, 2, 53), "5d6a52", 0.3)
        _post(m, (x, 19, 0), (2, 2, 53), "5d6a52", 0.3)
    # The counter, in painted boards, with the guns on it and a plate of corks.
    p.box((2, 21, 0), (60, 8, 13), _planks(m, green, 2, 6, 0.1, nails=True))
    p.box((1.5, 28.9, 9.5), (61, 0.8, 1.8), m.plain("e6d9b4", 0.4))
    p.box((1, 20, 13), (62, 11, 2), _planks(m, "c08e5c", 0, 3.7, 0.3, worn=0.7))
    for x in (11, 27, 43):
        _cork_gun(m, (x, 30.2, 15.9))
    for x in (19, 35, 52):
        p.cone((x, 27, 15), (x, 27, 16.4), 1.7, 2.7, m.plain("e8eef2", 0.4))
        for dx, dy in ((-0.9, 0), (0.8, 0.5), (0, -0.9)) if m.fine else ((0, 0),):
            p.ball((x + dx, 27 + dy, 16.7), 0.75 if m.fine else 1.5, m.plain("b98450", 0.5))
    # A flat roof of cloth on a frame, with the board standing on its front edge.
    p.box((0, 1, 52), (64, 21, 1.6), m.cloth([green, CREAM], 8, folds=0.2, every=8))
    for y in (0.6, 21.6):
        p.box((0, y, 47.5), (64, 0.9, 5.5), m.cloth([green, CREAM], 8, folds=0.2, every=8, keep=_hanging(m, 47.9, 8, 1.8)))
    for x in (0, 63.2):
        p.box((x, 1, 48), (0.8, 21, 5), m.cloth([green], 64, 1, 0.2, 6))
    for x in (10, 52):
        _post(m, (x, 15.5, 53), (2, 2, 20), DARK, 0.3)
    ink = m.lettering(signs.SHOOTING, 32, 74.2, (48, 15), gap=7)
    p.box((5, 18, 55.5), (54, 2, 21.5), m.wood(red, 0, 30, 0.2))
    p.box((8, 19.3, 58), (48, 1.2, 16.6), _board(m, ink))
    bulb = m.plain("fff0b0", 1.3, glow=True)
    size = 1.15 if m.fine else 1.5
    for x in np.linspace(6.6, 57.4, 11 if m.fine else 8):
        for z in (56.7, 75.9):
            p.ball((x, 19.2, z), size, bulb)
    for z in (61.5, 66.3, 71.1) if m.fine else (63, 69.6):
        for x in (6.6, 57.4):
            p.ball((x, 19.2, z), size, bulb)
    _lamp(m, (22, 14, 40), 52)
    with p.within():
        _vendor(m, (49, 12), "d9a441", "3b3a4c", style="crop")


def _prize(m, at, kind):
    """d is a round-bottomed doll, k a wooden one, b a box of caramels, t a tin car."""
    p, (x, y, z) = m.p, at
    if kind == "d":
        face = lambda q, n, o: Paint(np.where((np.hypot(o[:, 0], o[:, 2] - 0.6) < 1.9) & (o[:, 1] > 0), m.ramp("fbeed8"), m.ramp("d8382c")), 0.5)
        p.ball((x, y, z + 3), (3.3, 3.0, 3.4), face)
        for side in (-1, 1):
            p.dot((x + side * 0.9, y + 2.9, z + 3.9), ["k"], {"k": (m.ramp(BLACK), -1.0)}, slack=2)
    elif kind == "k":
        bands = lambda q, n, o: Paint(np.where(np.mod(o[:, 2], 3.0) < 1.1, m.ramp("c9483a"), m.ramp("efd29a")), 0.4)
        p.cone((x, y, z), (x, y, z + 5.5), 1.9, 1.6, bands)
        p.ball((x, y, z + 7.2), 2.3, m.plain("f2d9a8", 0.5))
        p.ball((x, y - 0.3, z + 8.0), (2.35, 2.35, 1.9), m.plain(BLACK, 0.4))
    elif kind == "b":
        for i, code in enumerate(("e6b93c", "4f86b8")):
            p.box((x - 2.6 + i * 0.6, y - 1.5, z + i * 3.1), (5.2, 3, 3), m.plain(code, 0.4))
    else:
        p.box((x - 3.6, y - 1.6, z + 0.9), (7.2, 3.4, 2.2), m.plain("3f86a8", 0.3))
        p.box((x - 1.8, y - 1.4, z + 3.1), (3.8, 3.0, 1.9), m.plain("cfe6ee", 0.6))
        for side in (-2.2, 2.2):
            p.cone((x + side, y - 2, z + 1.0), (x + side, y + 2.1, z + 1.0), 1.05, 1.05, m.plain(BLACK, 0.6))


def _cork_gun(m, at):
    """Lies across the counter and points at the prizes."""
    x, y, z = at
    thick = 1.0 if m.fine else 1.35
    m.p.cone((x, y - 4.5, z), (x + 1.2, y + 1.5, z - 0.2), thick * 1.1, thick * 1.7, m.plain("8c5630", 0.5))
    rod(m, (x, y - 4, z + 0.4), (x - 1.2, y - 12.5, z + 0.9), thick * 0.72, "9aa0ae", 0.8)
    rod(m, (x, y - 4, z - 0.5), (x - 0.7, y - 9, z - 0.2), thick * 0.8, "8c5630", 0.2)


def toys(m):
    """Masks on a slanted rack, pinwheels above it, and paper balloons and tops in front."""
    p = m.p
    pink = "c0447c"
    # Behind it, low: a wicker trunk that it all travels in.
    p.box((8, 1, 0), (18, 8, 8), _planks(m, "c79a55", 0, 2.6, 0.2))
    for x in (11.5, 21):
        p.box((x, 0.8, 0), (1.4, 8.4, 8.4), m.plain("7a4a2c"))
    p.box((3, 15, 0), (58, 14, 10), m.cloth(["5a4a8c"], 64, folds=0.25, every=6))
    p.box((2, 14, 10), (60, 16.5, 1.8), _planks(m, "c08e5c", 0, 3.7, 0.3, worn=0.5))
    # The rack leans back. Seen from behind, it is a frame of bamboo, and low.
    lean = turn(24, 0)
    p.box((4, 14.2, 11), (31, 1, 19), m.wood("d8c08a", 0, 3.2 if m.fine else 6.4, 0.2), tilt=lean)
    kinds = ["fox", "okame", "oni", "hyottoko"]
    for row in range(2):
        for i in range(3):
            middle = np.array([19.5, 14.7, 20.5]) + lean @ np.array([(i - 1) * 9.9, 1.5, 4.6 - row * 9.0])
            _mask(m, middle, kinds[(i + row * 3) % 4], lean)
    # Pinwheels stuck in a bundle of straw, to be seen from every side.
    p.cone((57, 20, 11.8), (57, 20, 27), 2.6, 3.1, m.plain("c9a95c", 0.2))
    for z in (14.5, 24):
        p.cone((57, 20, z), (57, 20, z + 1.2), 3.2, 3.2, m.plain("7a5a30"))
    for dx, dy, z, code in ((-5.0, 4, 27, "e8473a"), (0, 0, 36, "ffd34e"), (4.5, 1.5, 30, "4fb3e0"), (0.5, 6, 25, "f286b0")):
        rod(m, (57, 20, 24), (57 + dx, 20 + dy, z), 0.35 if m.fine else 0.6, "e9d2a0", 0.5)
        _pinwheel(m, (57 + dx, 20 + dy, z), code)
    for x, y, r, codes in ((40.5, 26.5, 2.7, ("e8473a", "fff3dc", "4fb3e0")), (48.5, 25.5, 3.2, ("ffd34e", "fff3dc", "58a860"))):
        _paper_balloon(m, (x, y, 11.8 + r), r, codes)
    for x, code in ((8, "d8452f"), (15, "4f86b8"), (22, "e6b93c"), (29, "58a860"), (36, "d8452f")) if m.fine else ((9, "d8452f"), (20, "4f86b8"), (31, "e6b93c")):
        p.cone((x, 28, 11.8), (x, 28, 13.6), 0.5, 2.2, m.plain(code, 0.4))
        p.cone((x, 28, 13.6), (x, 28, 15.6), 0.6, 0.5, m.plain("f2e3c2", 0.6))
    for x, y, h in ((1, 1, 58), (61, 1, 58), (1, 18, 58), (61, 18, 58)):
        _post(m, (x, y, 0), (2, 2, h), "d8c8a4", 0.2)
    # A tent roof of two slopes, with the sign hung from its front edge.
    p.prism((-0.5, -0.5, 56), (65, 22, 11), m.cloth([pink, "f6dfe4"], 8, folds=0.28, every=8))
    ink = m.lettering(signs.MASKS, 32, 55.2, (62, 13), gap=10)
    p.box((0, 21, 40), (64, 1, 16.6), m.cloth(["fbf1da"], 64, folds=0.12, every=8, lettering=ink, ink="8c1f4c", keep=_hanging(m, 40.6, 8, 1.8)))
    for x in (0, 63.2):
        p.box((x, 0, 50.5), (0.8, 21, 6), m.cloth([pink], 64, 1, 0.2, 6, keep=lambda q: q[:, 2] > 51.2 + 1.2 * np.abs(np.sin(q[:, 1] * 0.55))))
    _lamp(m, (24, 12, 43), 57)
    with p.within():
        _vendor(m, (41, 10.5), "4f8f86", "54566a", style="bun", apron="fbf4e6")


def _mask(m, middle, kind, lean):
    """The old kinds only: a fox, a round-cheeked woman, a demon, and a man with a pursed mouth."""
    p, fine = m.p, m.fine
    base, tall, wide = {"fox": ("fbf6ee", 4.0, 3.4), "okame": ("fdf3ea", 3.9, 3.9), "oni": ("d23c2e", 4.0, 3.8), "hyottoko": ("f0bf8c", 4.0, 3.5)}[kind]
    c = np.asarray(middle, float)
    put = lambda x, z, y=0.0: c + lean @ np.array([x, y, z])
    if kind == "fox":
        for side in (-1, 1):
            p.cone(put(side * 2.0, 2.4), put(side * 2.9, 6.0), 1.5, 0.35, m.plain("fbf6ee", 0.3))
            p.cone(put(side * 2.1, 2.9, 0.6), put(side * 2.8, 5.2, 0.5), 0.9, 0.2, m.plain("d8452f", 0.3))
    if kind == "oni":
        for side in (-1, 1):
            p.cone(put(side * 1.7, 3.0), put(side * 2.3, 5.8), 0.95, 0.3, m.plain("f2d27a", 0.7))
    black, red, white = m.ramp(BLACK), m.ramp("cf3328"), m.ramp("fff6e6")
    def face(q, n, o):
        a, b = o[:, 0], o[:, 2]
        side = np.abs(a)
        ramp, tone = np.full(len(a), m.ramp(base)), np.full(len(a), 0.7)
        def ink(where, code, t):
            ramp[where], tone[where] = code, t
        thick = 0.38 if fine else 0.6
        if kind == "okame":
            ink((b > 2.0 + 0.12 * a * a) | (side > 3.3), black, 0.0)
            ink(np.hypot(side - 2.1, b + 0.9) < 0.95, m.ramp("f09a8a"), 0.5)
            ink((np.abs(b - 0.6 + 0.25 * (side - 1.5) ** 2) < thick) & (np.abs(side - 1.5) < 0.9), black, -1.0)
            ink(np.hypot(a, (b + 2.0) * 1.3) < 0.75, red, 0.0)
        elif kind == "fox":
            ink((np.abs(b - 0.5 - 0.35 * (side - 1.4)) < thick) & (np.abs(side - 1.5) < 1.0), black, -1.0)
            ink((side < 0.55) & (b > 1.4) & (b < 3.0), red, 0.3)
            ink(np.hypot(a, b + 2.0) < 0.6, black, -1.0)
            ink((np.abs(b + 1.3 - 0.3 * side) < 0.28) & (side > 1.6) & fine, red, 0.0)
        elif kind == "oni":
            ink(b > 2.5, black, 0.2)
            ink(np.hypot(side - 1.4, b - 0.4) < 0.95, white, 1.0)
            ink(np.hypot(side - 1.3, b - 0.4) < 0.45, black, -1.0)
            ink((np.abs(b + 2.0) < 0.75) & (side < 1.9), white, 1.0)
            ink((np.abs(b + 2.0) < 0.2) & (side < 1.9) & fine, black, 0.0)
        else:
            ink((b > 1.7) & ((np.floor(a * 1.1) + np.floor(b * 1.1)) % 2 == 0), m.ramp("3b62b0"), 0.3)
            ink((b > 1.7) & ((np.floor(a * 1.1) + np.floor(b * 1.1)) % 2 != 0), white, 0.6)
            ink(np.hypot(side - 1.4, b - 0.3) < (0.55 if fine else 0.75), black, -1.0)
        return Paint(ramp, tone)
    p.ball(c, (wide, 1.5, tall), face, tilt=lean, cuts=[((0, -1, 0), 0.2)])
    if kind == "hyottoko":
        p.cone(put(0.7, -1.6, 1.0), put(1.3, -1.9, 2.8), 0.75, 1.0, m.plain("e07a5c", 0.3))


def _pinwheel(m, at, code):
    """Painted across the line of sight, like the fish in bags, so that it shows from every side."""
    size = 3.6
    one, two, white = m.ramp(code), m.ramp("fff6e6"), m.ramp("fffdf0")
    def look(q, n, o):
        eye = o @ m.p.base.T
        a, b = (eye[:, 0] - eye[:, 1]) * 0.9, (eye[:, 2] - (eye[:, 0] + eye[:, 1]) / 2) * 0.95
        away, angle = np.hypot(a, b) / size, np.mod(np.arctan2(b, a) / (np.pi / 2), 1)
        vane = away < 1.15 - 0.55 * angle
        ramp = np.where(away < 0.18, white, np.where(angle < 0.5, one, two))
        return Paint(ramp, np.where(away < 0.18, 1.2, np.where(angle < 0.5, 0.3, 0.5)), keep=vane)
    m.p.ball(at, size, look)


def _paper_balloon(m, at, r, codes):
    ramps = np.array([m.ramp(c) for c in codes])
    def look(q, n, o):
        part = np.floor(np.mod(np.arctan2(n[:, 1], n[:, 0]) / (2 * np.pi), 1) * (9 if m.fine else 6)).astype(int)
        return Paint(ramps[part % len(ramps)], 0.5)
    m.p.ball(at, r, look)


SYRUPS = "e23b4a", "3fae5c", "f2c33a"  # Strawberry, melon and lemon.


def ice(m):
    """A crank machine with a block of ice in it, syrups and finished cups, in the shade of a reed mat."""
    p = m.p
    # Behind it, low: a chest with straw around the next blocks.
    p.box((6, 1, 0), (24, 8, 7), _planks(m, "8a6a4c", 0, 3.5, 0.2))
    p.box((7, 2, 6.4), (22, 6, 1.2), m.plain("c9a95c", 0.2))
    for x in (8.5, 19):
        p.box((x, 2.4, 7), (8, 5, 4.5), _ice(m))
    for x, y, h in ((2, 1, 55), (60, 1, 55), (2, 20, 62), (60, 20, 62)):
        _post(m, (x, y, 0), (2, 2, h), "b9a765", 0.2)
    # The counter is painted white and blue.
    p.box((4, 16, 0), (56, 13, 14), _planks(m, "dfe8ea", 2, 7, 0.1, nails=True))
    p.box((3.5, 28.8, 0), (57, 1, 2.6), m.plain("3f78b4", 0.2))
    p.box((3.5, 28.8, 10.5), (57, 1, 2), m.plain("3f78b4", 0.5))
    p.box((2.5, 15, 14), (59, 16, 2), _planks(m, "d6b078", 0, 4, 0.4, worn=0.6))
    _crank_machine(m, (15, 22.5, 16))
    # Syrup in clear bottles with spouts, and a cup of each.
    for i, code in enumerate(SYRUPS):
        x = 41 + i * 7.2
        p.cone((x, 19.5, 16), (x, 19.5, 24), 2.3, 2.3, m.plain(code, 0.6))
        p.cone((x, 19.5, 24), (x, 19.5, 26.4), 2.2, 0.9, m.plain(code, 1.0))
        p.cone((x, 19.5, 26.4), (x, 19.5, 29), 0.8 if m.fine else 1.0, 0.7 if m.fine else 1.0, m.plain("e9edf2", 0.8))
        _cup(m, (x - 8.5, 26.8, 16), code)
    # Reeds tied side by side, as a shade that lets the evening through at its edges.
    # It rises to the front, unlike the roofs of cloth.
    rise, deep = 9, 24
    p.box((-1, deep / 2 - 14, 58.5), (66, 28, 1.5), _reeds(m), tilt=turn(np.degrees(np.arctan(rise / deep)), 0))
    ink = m.lettering(signs.ICE, 32, 58.6, (62, 15))
    p.box((8, 22.5, 41), (48, 1, 20), _flag(m, ink, 41))
    rod(m, (1, 23, 61), (63, 23, 61), 0.8, "b9a765", 0.5)
    _lamp(m, (44, 15, 42), 59)
    for x in (4.5, 59.5):
        paper_lantern(m, (x, 25, 43), "8fd6ee", 0.85)
    with p.within():
        _vendor(m, (31, 12), "f0ece0", "3f6a94", style="crop", band="towel", apron="3f78b4", height=2)


def _ice(m):
    """Clear at the edges and white with cracks inside."""
    ramp = m.ramp("b4e0ee")
    return lambda q, n, o: Paint(ramp, 0.5 + 1.3 * (noise((q[:, 0] + q[:, 2]) / 1.8, (q[:, 1] - q[:, 2]) / 3.5, 5) > 0.6))


def _crank_machine(m, at):
    """Cast iron: a foot, a frame around the block, and a wheel at its side to turn it with."""
    x, y, z = at
    p, green = m.p, "2f7f72"
    p.box((x - 7, y - 5, z), (14, 10, 1.8), m.plain(green, 0.4))
    for side in (-6, 4.4):
        p.box((x + side, y - 1.2, z + 1.8), (1.6, 2.4, 19), m.plain(green, 0.3))
    p.cone((x, y, z + 7.2), (x, y, z + 8.8), 6.4, 6.4, m.plain(green, 0.8))
    p.box((x - 4, y - 3.8, z + 8.8), (8, 7.6, 7), _ice(m))
    p.cone((x, y, z + 15.8), (x, y, z + 17), 3.6, 3.6, m.plain("c9cdd6", 0.6))
    rod(m, (x, y, z + 17), (x, y, z + 23), 0.8, "c9cdd6", 0.7)
    p.box((x - 6, y - 1.4, z + 19.8), (12, 2.8, 2), m.plain(green, 0.7))
    _cup(m, (x, y, z + 1.8), None)
    # The wheel, with its handle out to the side.
    hub = np.array([x - 7.6, y, z + 15])
    rim, spokes = m.ramp("d8452f"), 4
    def look(q, n, o):
        a, b = q[:, 1] - hub[1], q[:, 2] - hub[2]
        away, angle = np.hypot(a, b), np.arctan2(b, a)
        across = np.abs(np.mod(angle / (2 * np.pi) * spokes, 1) - 0.5) * away * 2 * np.pi / spokes
        return Paint(rim, np.where(away > 5, 0.6, 0.2), keep=(away > 4.6) | (away < 1.5) | (across < (0.6 if m.fine else 0.9)))
    p.cone(hub - [0.7, 0, 0], hub + [0.7, 0, 0], 6.2, 6.2, look)
    rod(m, hub + [-0.5, 3.6, 3.6], hub + [-3.6, 3.6, 3.6], 0.8, "e9d2a0", 0.6)


def _cup(m, at, code):
    """A heap of ice in a glass dish on a foot, with syrup over it or none yet."""
    x, y, z = at
    p = m.p
    p.cone((x, y, z), (x, y, z + 1.2), 1.7, 0.7, m.plain("bfe3ee", 0.8))
    p.cone((x, y, z + 1.2), (x, y, z + 3.4), 1.2, 2.9, m.plain("bfe3ee", 0.6))
    white, sweet = m.ramp("f8fcff"), m.ramp(code or "f8fcff")
    p.ball((x, y, z + 3.8), (2.7, 2.7, 3.4), lambda q, n, o: Paint(np.where(q[:, 2] > z + 4.9 + 0.5 * np.sin(q[:, 0] * 2.5), sweet, white), 0.8))


def _reeds(m):
    ramp, rope, every = m.ramp("cbb06a"), m.ramp("6a5638"), 1.5 if m.fine else 3.0
    def look(q, n, o):
        reed = np.floor(q[:, 0] / every)
        tone = (dice(reed, seed=8) - 0.5) * 1.5 - 1.1 * (np.mod(q[:, 0], every) < m.px)
        tied = np.abs(np.mod(o[:, 1] + 30, 7.5) - 3.7) < 0.6
        return Paint(np.where(tied, rope, ramp), np.where(tied, 0.2, tone + 0.3))
    return look


def _flag(m, ink, low):
    """White cloth with waves along its foot and the sign above them in red."""
    base = m.cloth(["f6f4ee"], 64, folds=0.1, every=9, lettering=ink, ink="c8202c", keep=_hanging(m, low + 0.4, 8, 1.4))
    blue, pale = m.ramp("2f6fb8"), m.ramp("8fc4e6")
    def look(q, n, o):
        paint = base(q, n, o)
        edge = low + 3.4 + 1.0 * np.sin(q[:, 0] * 2 * np.pi / 12)
        sea, crest = q[:, 2] < edge, np.abs(q[:, 2] - edge) < 0.5
        paint.ramp = np.where(crest, pale, np.where(sea, blue, paint.ramp))
        paint.tone = np.where(crest | sea, 0.3, paint.tone)
        return paint
    return look


GLAZES = "3f6fa8", "7a4a34", "4f8a86", "d8d2c0"  # None of them clay red, which the pots of morning glories are.


def plants(m):
    """Small pines and bamboo in glazed pots on steps. No flowers: those are on the lot as decorations."""
    p = m.p
    violet = "7c5aa6"
    # Steps that fall towards the front. The highest is low enough to look over.
    for y, deep, top, tone in ((9, 7, 14, 0.0), (16, 7, 9.5, 0.2), (23, 8, 5, 0.4)):
        p.box((3, y, 0), (43, deep, top), _planks(m, "8a6446", 0, 3.5, tone - 0.3))
        p.box((2.5, y, top), (44, deep + 0.6, 1.3), _planks(m, "bd935e", 0, 4, 0.3, worn=0.6))
    for i, (x, kind) in enumerate(((8, "b"), (18.5, "p"), (29.5, "b"), (40.5, "p"))):
        (_bamboo_pot if kind == "b" else _pine_pot)(m, (x, 12.5, 15.3), 1.0, i)
    for i, x in enumerate((9.5, 24, 38.5)):
        _pine_pot(m, (x, 19.6, 10.8), 0.78, i + 1)
    for i, x in enumerate((7.5, 17, 26.5, 36)[: 4 if m.fine else 3] if m.fine else (9, 21.5, 34)):
        _moss_pot(m, (x, 27, 6.3), i)
    # A little table for the money, with a watering can, where the vendor stands.
    p.box((48, 20, 0), (13, 9, 12), _planks(m, "8a6446", 2, 4.5))
    p.box((47.2, 19.4, 12), (14.4, 10.4, 1.5), _planks(m, "bd935e", 0, 4, 0.3))
    tub(m, (53, 24.5, 13.5), 2.8, 5, "9fb0ba", 0.5, top="5f7f94")
    rod(m, (55, 24.5, 15), (59.5, 24.5, 19.5), 0.6 if m.fine else 0.9, "9fb0ba", 0.7)
    p.ball((59.8, 24.5, 19.8), 1.2, m.plain("c6d2da", 0.8))
    # Behind them: a bag of earth and empty pots.
    p.ball((10, 4.5, 3.6), (5.5, 3.6, 4.2), m.plain("b59a6c", 0.1))
    for i, x in enumerate((25, 32.5)):
        for k in range(2):
            p.cone((x, 4.5, k * 3), (x, 4.5, 4 + k * 3), 2.3, 3.2, m.plain(GLAZES[i + k], 0.3))
    for x, y, h in ((1, 1, 61), (61, 1, 61), (1, 20, 57), (61, 20, 57)):
        _post(m, (x, y, 0), (2, 2, h), "8a6446", 0.2)
    _awning(m, 62, 57.5, 22, [violet, CREAM], violet)
    ink = m.lettering(signs.PLANTS, 32, 55.6, (60, 14), gap=8)
    p.box((1, 21.5, 41), (62, 1, 16.5), m.cloth(["e9e4c8"], 64, folds=0.12, every=8, lettering=ink, ink="23512f", keep=_hanging(m, 41.5, 8, 1.8)))
    _lamp(m, (26, 14, 43), 58)
    with p.within():
        _vendor(m, (54, 12), "5d7f4c", "54566a", hat="d8c08a", apron="e6dcc0")


def _pot(m, at, size, i, wide=1.0):
    x, y, z = at
    code = GLAZES[i % len(GLAZES)]
    m.p.cone((x, y, z), (x, y, z + 3.8 * size), 2.6 * size * wide, 3.7 * size * wide, m.plain(code, 0.3))
    m.p.cone((x, y, z + 3.6 * size), (x, y, z + 4.6 * size), 4.0 * size * wide, 4.0 * size * wide, m.plain(code, 1.0))
    m.p.cone((x, y, z + 4.5 * size), (x, y, z + 4.7 * size), 3.3 * size * wide, 3.3 * size * wide, m.plain("4a3830", 0.2))
    return np.array([x, y, z + 4.6 * size])


def _pine_pot(m, at, size, i):
    """A bent trunk with flat clouds of needles."""
    foot, way = _pot(m, at, size, i), 1 if i % 2 else -1
    bark = m.plain("6a4a36", 0.4)
    bend, top = foot + np.array([1.8 * way, 0, 5.0]) * size, foot + np.array([-0.8 * way, 0, 11.0]) * size
    for a, b in ((foot, bend), (bend, top)):
        m.p.cone(a, b, 0.9 * size, 0.7 * size, bark)
    for (dx, dy, dz, r), code in zip(((3.4, 1.4, 5.4, 3.2), (-3.2, 1.0, 8.2, 3.2), (-0.4, 0, 12.0, 3.5)), ("3f7a50", "4a8858", "56965f")):
        ramp = m.ramp(code)
        def needles(q, n, o, ramp=ramp):
            light = noise(q[:, 0] * 1.5, (q[:, 1] + q[:, 2]) * 1.5, i) if m.fine else 0.5
            return Paint(ramp, 0.2 + 0.9 * n[:, 2] + (light - 0.5) * 1.6)
        m.p.ball(foot + np.array([dx * way, dy, dz]) * size, np.array([r, r, r * 0.55]) * size, needles)


def _bamboo_pot(m, at, size, i):
    """A few straight canes with long leaves."""
    foot = _pot(m, at, size, i + 2)
    canes = ((-1.6, 0.4, 17), (0.4, -0.8, 20), (1.8, 0.8, 14)) if m.fine else ((-1.4, 0, 16), (1.4, 0, 19))
    for k, (dx, dy, tall) in enumerate(canes):
        a, b = foot + [dx, dy, 0], foot + [dx * 1.5, dy, tall]
        m.p.cone(a, b, 0.5 if m.fine else 0.8, 0.45 if m.fine else 0.7, m.plain("9ab84e", 0.5))
        for j in range(5 if m.fine else 3):
            t = 0.38 + 0.62 * j / (4 if m.fine else 2)
            way = np.radians(j * 137 + k * 70)
            out = np.array([np.cos(way) * 2.0, np.sin(way) * 2.0, 0.3])
            m.p.ball(a + (b - a) * t + out, (2.3, 0.9 if m.fine else 1.3, 0.8 if m.fine else 1.1), m.plain("7fb04c" if j % 2 else "5f9844", 0.6), tilt=turn(np.degrees(way)) @ turn(18, 1))


def _moss_pot(m, at, i):
    """A flat dish with a mound of moss and a stone."""
    foot = _pot(m, at, 0.7, i + 1, 1.25)
    m.p.ball(foot, (2.7, 2.7, 1.9), m.plain("86a84a" if i % 2 else "6f9a48", 0.6))
    if m.fine:
        m.p.ball(foot + [1.5, 1.2, 0.8], (1.1, 1.0, 1.2), m.plain("a6a3ae", 0.6))


def gate(m):
    """Red posts with a tiled ridge, 夜市 on the board and a string of lanterns below it.
    People walk through along y."""
    p = m.p
    red, slate = "b93527", "4a4560"
    for x in (3, 61):
        p.box((x - 3.2, 12.8, 0), (6.4, 6.4, 4), m.wood("7c7986", 0, 30, 0.3))
        p.cone((x, 16, 4), (x, 16, 67), 2.3, 2.0, _painted(m, red))
        for z in (5, 42):  # Black at the foot, and a band where the beam goes through.
            p.cone((x, 16, z), (x, 16, z + 1.4), 2.6, 2.6, m.plain(BLACK, 0.6))
    p.box((-2, 14.4, 43.4), (68, 3.2, 3), m.wood(red, 0, 9, 0.2))
    for x in (17, 47):
        p.box((x - 1, 14.8, 46), (2, 2.4, 20), m.wood(red, 2, 9))
    # The board in its frame.
    ink = m.lettering(signs.GATE, 32, 62.9, (52, 15), gap=8)
    p.box((6, 15.4, 46.8), (52, 1.8, 18.6), m.wood(DARK, 0, 20, 0.2))
    p.box((7.2, 16.5, 48), (49.6, 1.3, 16.4), _board(m, ink))
    p.box((-4, 13.2, 65.4), (72, 5.6, 3), m.wood(red, 0, 9, 0.3))
    # A ridge of tiles that turns up at the ends.
    p.prism((-6, 9.5, 68), (76, 13, 6), m.tiles(slate, 3.6 if m.fine else 6, 2.6 if m.fine else 30, gable=m.plain(DARK, 0.4)))
    p.box((-6, 14.7, 73), (76, 2.6, 1.8), m.plain(slate, 0.8))
    for x in (-7, 68):
        p.box((x, 14, 72.4), (3, 4, 4), m.plain(slate, 1.0))
    rod(m, (4, 20.5, 43), (60, 20.5, 43), 0.3 if m.fine else 0.5, BLACK)
    for x in (3.4, 60.6):
        rod(m, (x, 16, 43), (x, 20.5, 43), 0.5, BLACK)
    for i in range(6):
        paper_lantern(m, (9.5 + i * 9.0, 20.5, 36.5), "ffc765" if i % 2 else "f2472c", 0.74)


def _painted(m, code):
    """Paint on a round post, worn in places."""
    ramp = m.ramp(code)
    return lambda q, n, o: Paint(ramp, np.where(noise(n[:, 0] * 2 + n[:, 1], q[:, 2] / 9, 4) > 0.7, -0.6, 0.3))


def _board(m, ink):
    wood, black = m.ramp("f3e6c8"), m.ramp("1d1828")
    def look(q, n, o):
        written = ink(q) & (n[:, 1] > 0.5)
        grain = (noise(q[:, 0] / 9, q[:, 2] / 1.2, 6) - 0.5) * 1.1
        return Paint(np.where(written, black, wood), np.where(written, -0.5, grain + 0.3))
    return look
