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
