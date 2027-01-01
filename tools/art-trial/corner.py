"""The corner of the market in the trial. The numbers of the layout are those in today.gd."""
import numpy as np
from materials import Materials, ground, tufts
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


def rod(m, a, b, r, code, tone=0.0):
    m.p.cone(a, b, r, r, m.plain(code, tone))


def tub(m, foot, radius, height, code, tone=0.0, look=None, top=None):
    x, y, z = foot
    m.p.cone((x, y, z), (x, y, z + height), radius * 0.92, radius, look or m.plain(code, tone))
    if top:
        m.p.cone((x, y, z + height - 0.1), (x, y, z + height + 0.05), radius * 0.78, radius * 0.78, m.plain(top, 0.2))


def red_lantern(m, at):
    x, y, z = at
    p = m.p
    rod(m, (x, y, z + 6.5), (x, y, z + 10), 0.35, "2a2026")
    p.cone((x, y, z - 6.6), (x, y, z - 5.2), 1.8, 2.1, m.plain("2a2026", 0.4))
    p.ball((x, y, z), (3.9, 3.9, 6.2), m.paper("f2472c", 2, 6.2, z, 2.2))
    p.cone((x, y, z + 5.0), (x, y, z + 6.6), 2.1, 1.8, m.plain("2a2026", 0.6))


def lamp(m, at, top):
    """A bare bulb under an enamel shade."""
    x, y, z = at
    rod(m, (x, y, z + 3), (x, y, top), 0.3, "2a2026")
    m.p.ball((x, y, z - 0.6), (1.5, 1.5, 1.7), m.plain("fff2c0", 1.5, glow=True))
    m.p.cone((x, y, z + 0.4), (x, y, z + 3.2), 3.6, 1.1, m.plain("4f8a7a", 0.5))


def crate(m, at):
    """Ramune, with a marble in the neck of every bottle."""
    x, y, z = at
    for i in range(4):
        for j in range(2):
            a, b = x + 2.4 + i * 4.3, y + 1.9 + j * 3.3
            m.p.cone((a, b, z + 3), (a, b, z + 7.5), 1.3, 1.25, m.plain("6fc3b8", 0.2))
            m.p.cone((a, b, z + 7.5), (a, b, z + 10), 0.75, 0.65, m.plain("a6e6da", 0.7))
            m.p.ball((a, b, z + 10.2), 0.75, m.plain("e8fbf4", 0.8))
    m.p.box((x, y, z), (18, 7, 6.5), m.wood("c89b3e", 0, 3.25, nails=True))


def yakitori(m, at):
    """A charcoal grill under a striped awning."""
    p, px = m.p, m.px
    p.begin(at, stands_at=(at[0] + 32, at[1] + 16))
    for x in (8, 24, 40, 56):
        p.blocks(x, 22, 7, 0, 18)
    # The back wall of thin boards, with things hanging from a rail.
    p.box((4, 3, 0), (56, 1.5, 22), m.wood(DARK, 2, 5, 0.3, nails=True))
    p.box((3, 2.5, 22), (58, 2.5, 2), m.wood(DARK, 0, 9, 0.6))
    for x, y, h in ((2, 1, 66), (60, 1, 66), (2, 20, 57), (60, 20, 57)):
        p.box((x, y, 0), (2, 2, h), m.wood(DARK, 2, 9, 0.5))
        p.box((x - 0.5, y - 0.5, 0), (3, 3, 2.5), m.plain("6a6570"))
    p.box((3, 1.5, 44), (58, 1, 1.2), m.wood(DARK, 0, 9, 0.9))
    for i, x in enumerate((10, 16, 22)):  # Ladle, net, tongs.
        rod(m, (x, 3.4, 35), (x, 3.4, 44), 0.45, "b9bac6", 0.5)
        p.ball((x, 3.9, 33.5), (1.9, 1.0, 1.9), m.plain("9a9cab", 0.7))
    # Whoever keeps it, on a low step.
    p.box((20, 7, 0), (22, 9, 3), m.wood(DARK, 0, 4.5))
    # The counter: boards, a rail worn smooth, and a strip of reed along the foot.
    p.box((4, 17, 0), (56, 12, 16), m.wood(WOOD, 2, 5.5, 0.0, nails=True))
    p.box((3.5, 28.8, 0), (57, 1, 2.6), m.wood(DARK, 0, 9))
    p.box((3.5, 28.8, 12.6), (57, 1, 1.8), m.wood(DARK, 0, 9, 0.5))
    p.box((2.5, 16, 16), (59, 15, 2), m.wood("c08e5c", 0, 3.7, 0.3, worn=0.6))
    # The grill: an iron trough, coals, and skewers turned at different times.
    p.box((5, 19, 18), (34, 9.5, 3.4), m.wood(IRON, 0, 20, 0.2))
    p.box((6, 20, 20.6), (32, 7.5, 1.0), m.coals())
    rod(m, (5, 20.5, 22), (39, 20.5, 22), 0.4, "8b8d9a", 0.8)
    rod(m, (5, 27.3, 22), (39, 27.3, 22), 0.4, "8b8d9a", 0.8)
    rng = np.random.default_rng(3)
    apart, fat = (3.35, 1.0) if m.fine else (5.0, 1.45)  # Fewer and fatter, or they run together.
    for i, x in enumerate(np.arange(7.6, 37.5, apart)):
        rod(m, (x, 17.8, 22.8), (x, 30.8, 22.8), 0.33, "f0d9a0", 0.6)
        done = ["a85a2a", "8c4522", "b86a34"][rng.integers(3)]
        for j in range(5):
            leek = j in (1, 3)
            code = ("a9c45e" if rng.random() < 0.5 else "dfe3b0") if leek else done
            p.ball((x, 19.6 + j * 1.95, 23.0), (1.25 * fat, 0.95, 1.05), _glazed(m, code))
    # Sauce with its brush, a stack of plates, a jar of sticks, leeks in a box.
    tub(m, (44, 24, 18), 3.3, 6.0, "6d3a2a", 0.4, top="2e150e")
    rod(m, (44.5, 23.5, 22), (46.5, 22, 30), 0.4, "e9d2a0", 0.6)
    plates = lambda q, n, o: Paint(m.ramp("dfe6ee"), np.where(n[:, 2] > 0.9, np.where(np.hypot(o[:, 0], o[:, 1]) > 2.5, 0.6, -0.5), np.where(np.mod(o[:, 2], 1.25) < 0.5, -1.3, 0.4)))
    p.cone((52, 25, 18), (52, 25, 23), 3.0, 3.3, plates)
    tub(m, (57.5, 21, 18), 1.7, 4.4, "3f6a94", 0.3)
    for dx, dy in ((-0.7, 0), (0.6, 0.5), (0.1, -0.7)):
        rod(m, (57.5 + dx, 21 + dy, 21), (57.5 + dx * 2.2, 21 + dy * 2.2, 27), 0.3, "f0dcae", 0.7)
    _awning(m)
    lamp(m, (50, 19, 39), 58)
    for x in (1.5, 62.5):
        red_lantern(m, (x, 25, 36))
    person(m, (at[0] + 30, at[1] + 11.5), (0.25, 1), "shirt", "3d5fa6", "3b3a4c", band="towel", apron="f0e8d4", height=3, look=-28)
    p.begin((at[0] + 41, at[1] - 5))
    crate(m, (0, 0, 0))
    p.begin((at[0] + 6, at[1] + 33))


def _glazed(m, code):
    ramp = m.ramp(code)
    return lambda q, n, o: Paint(ramp, np.where(n[:, 2] + 0.35 * n[:, 1] > 0.9, 1.5, 0.2))


def _awning(m):
    p = m.p
    drop = np.degrees(np.arctan2(9, 23))
    long = np.hypot(23, 9) + 1
    p.box((0, 11.5 - long / 2, 61.8), (64, long, 1.3), m.cloth([RED, CREAM], 8, folds=0.28, every=8), tilt=turn(-drop, 0))
    ink = m.lettering("やきとり", 32, 56.5)
    def cut(q):
        u = np.mod(q[:, 0], 8) / 8 - 0.5
        return q[:, 2] > 42.6 + 3.2 * (np.abs(u) * 2) ** 2.2
    p.box((0, 22.5, 41), (64, 1, 17.4), m.cloth(["ad2c20"], 64, folds=0.16, every=8, lettering=ink, keep=cut))
    side = lambda q: q[:, 2] > 50 + (23 - q[:, 1]) * 0.39 - 3 + 1.5 * np.abs(np.sin(q[:, 1] * 0.55))
    p.box((63.2, 0.5, 46), (0.8, 22.5, 20), m.cloth([RED], 64, 1, 0.2, 6, keep=lambda q: side(q) & (q[:, 2] < 67 - q[:, 1] * 0.39)))


def ramen(m, at):
    """A cart on two wheels with a roof of its own, a curtain, and stools."""
    p = m.p
    p.begin(at, stands_at=(at[0] + 32, at[1] + 16))
    for x in (10, 25, 40, 55):
        p.blocks(x, 19, 7, 6, 22)
    for x in (2.2, 61.8):
        _wheel(m, x, 19, 11)
    rod(m, (1, 19, 11), (63, 19, 11), 0.9, "3a3440")
    for y in (13, 24):  # The shafts it is pulled by.
        p.box((-9, y, 8), (16, 1.6, 1.6), m.wood(WOOD, 0, 9, 0.5))
    rod(m, (-8, 13, 8.8), (-8, 26, 8.8), 0.8, WOOD, 0.6)
    p.box((6, 12, 6), (52, 14, 14), m.wood("a66f45", 0, 4.7, 0.1))
    for i, x in enumerate((7.5, 24, 40.5)):  # Drawers with brass pulls.
        for z in (7.4, 13.6):
            p.box((x, 26, z), (15.5, 0.7, 5.2), m.wood("b57d4e", 0, 9, 0.5, seed=i + int(z)))
            rod(m, (x + 6.2, 27.2, z + 2.8), (x + 9.4, 27.2, z + 2.8), 0.5, "d9ad52", 0.9)
    p.box((4, 11, 20), (56, 17.5, 2), m.wood("c4935f", 0, 4.3, 0.4, worn=0.6))
    for x in (4, 58):
        for y in (1.5, 19):
            p.box((x, y, 0 if y < 5 else 22), (2, 2, 58 if y < 5 else 36), m.wood(DARK, 2, 9, 0.5))
    # Bowls in use and in a stack, chopsticks, and steaming pots.
    for x in (13, 24):
        p.cone((x, 24.8, 22), (x, 24.8, 25), 1.6, 3.3, _rimmed(m, x, 24.8, 25))
        p.cone((x, 24.8, 24.9), (x, 24.8, 25.1), 2.8, 2.8, _noodles(m))
    for i in range(5):
        p.cone((10, 16, 22 + i * 1.5), (10, 16, 24 + i * 1.5), 2.0, 3.3, m.plain("f4efe6", 0.4) if i % 2 else m.plain("c9483a", 0.2))
    tub(m, (33.5, 25, 22), 1.6, 4.0, "7a3a2a", 0.3)
    for dx, dy in ((-0.6, 0.2), (0.5, 0.5), (0.1, -0.6), (0.9, -0.2)):
        rod(m, (33.5 + dx, 25 + dy, 25), (33.5 + dx * 2, 25 + dy * 2, 30.5), 0.3, "e6c690", 0.6)
    tub(m, (48, 18.5, 22), 6.2, 8.5, "a7aebb", 0.2, look=_steel(m), top="9a6636")
    p.cone((48, 18.5, 30.3), (48, 18.5, 31.0), 6.6, 6.6, lambda q, n, o: Paint(m.ramp("c6ccd8"), 0.8, keep=np.hypot(o[:, 0], o[:, 1]) > 5.1))
    rod(m, (49.5, 17, 30), (52, 15, 39), 0.45, "dfe3ec", 0.9)
    tub(m, (38, 16, 22), 2.6, 5, "8a5a34", 0.3, top="5a321c")
    # The roof: boards covered with tin, and a chimney with a hat.
    p.prism((-2, -2, 57), (68, 26, 13), m.tiles("4d7268", 5.5, 30, gable=m.wood("8a5c3c", 2, 3.5)))
    p.box((-2.5, 9.2, 69), (69, 2.6, 1.6), m.plain("3f5f58", 0.8))
    p.box((-2, 23, 56), (68, 1.2, 2), m.wood(DARK, 0, 9, 0.5))
    tub(m, (51, 5, 58), 2.1, 22, IRON, 0.3)
    p.cone((51, 5, 80.5), (51, 5, 83), 3.5, 0.8, m.plain(IRON, 0.8))
    # Whoever comes from behind sees a board without words.
    p.box((6, 1, 40), (52, 1, 16), m.wood("9a6a45", 2, 6.5))
    ink = m.lettering("ラーメン", 32, 53.2)
    def slits(q):
        u = np.mod(q[:, 0] - 4, 14)
        open_ = (q[:, 2] < 44) & ((u < 0.55) | (u > 13.45)) & (q[:, 0] > 5) & (q[:, 0] < 59)
        return ~open_ & (q[:, 2] > 39.4 + 0.7 * np.sin(q[:, 0] * 0.9))
    p.box((4, 21.5, 38.5), (56, 1, 18.5), m.cloth(["2c4488"], 64, folds=0.2, every=7, lettering=ink, keep=slits))
    rod(m, (3, 22.3, 56.6), (61, 22.3, 56.6), 0.7, "c99f62", 0.5)
    lamp(m, (20, 18, 38), 57)
    red_lantern(m, (62.5, 25, 39))
    person(m, (at[0] + 29, at[1] + 9.5), (-0.1, 1), "shirt", "efe9de", "54566a", band="cap", apron="b9cbe2", look=-45)
    for x in (9, 21):
        p.begin((at[0] + x, at[1] + 29), stands_at=(at[0] + x, at[1] + 30))
        p.blocks(3.5, 3, 3.5, 7, 9)
        for a, b in ((0.6, 0.3), (6.4, 0.3), (0.6, 5.7), (6.4, 5.7)):
            p.cone((a, b, 0), (3.5 + (a - 3.5) * 0.7, 3 + (b - 3) * 0.7, 7.5), 0.65, 0.65, m.plain(DARK, 0.7))
        p.cone((3.5, 3, 7.2), (3.5, 3, 9.4), 3.5, 3.5, m.plain("bd3b30", 0.5))
        p.cone((3.5, 3, 7.6), (3.5, 3, 8.3), 3.62, 3.62, m.plain("d9dbe2", 0.8))


def _rimmed(m, x, y, top):
    def look(q, n, o):
        band = (o[:, 2] > 1.9) & (o[:, 2] < 2.5)
        return Paint(np.where(band, m.ramp("c43a2b"), m.ramp("f6f1e8")), 0.3)
    return look


def _noodles(m):
    def look(q, n, o):
        wave = np.sin(o[:, 0] * 3.2 + np.sin(o[:, 1] * 1.9) * 1.6)
        ramp = np.where(np.hypot(o[:, 0] - 1, o[:, 1] + 0.7) < 1.0, m.ramp("e79a86"), np.where(np.hypot(o[:, 0] + 1.3, o[:, 1]) < 0.7, m.ramp("7fa04a"), m.ramp("efc763")))
        return Paint(ramp, np.where(wave > 0.2, 1.0, -0.4))
    return look


def _steel(m):
    def look(q, n, o):
        side = (n[:, 1] - n[:, 0])
        return Paint(m.ramp("a7aebb"), np.where(np.abs(side - 0.35) < 0.16, 1.7, np.where(side < -0.9, -0.9, 0.0)) - 1.1 * (np.mod(o[:, 2], 8) < m.px))
    return look


def _wheel(m, x, y, z):
    def look(q, n, o):
        a, b = q[:, 1] - y, q[:, 2] - z
        away = np.hypot(a, b)
        angle = np.mod(np.arctan2(b, a) / (2 * np.pi) * 10, 1) - 0.5
        spoke = np.abs(angle) * away * 0.628 < 0.62
        rim, hub = away > 8.6, away < 2.6
        tone = np.where(rim & (away > 10.1), -1.4, np.where(hub, 0.9, 0.4)) - 0.8 * (np.abs(away - 8.8) < m.px / 2)
        ramp = np.where(away > 10.1, m.ramp(IRON), m.ramp("96633f"))
        return Paint(ramp, tone, keep=rim | hub | spoke)
    m.p.cone((x - 1.2, y, z), (x + 1.2, y, z), 11, 11, look)
    rod(m, (x - 2.3, y, z), (x + 2.3, y, z), 1.5, IRON, 0.6)


def bench(m, at):
    """Worn slats on a plain frame. Nothing is written on it."""
    p = m.p
    p.begin(at, stands_at=(at[0] + 16, at[1] + 16))
    p.blocks(8, 15, 6, 8, 12)
    p.blocks(24, 15, 6, 8, 12)
    for x in (3.5, 26):
        p.box((x, 4, 0), (2.4, 2.2, 25), m.wood(DARK, 2, 9, 0.5))
        p.box((x, 23, 0), (2.4, 2.2, 10), m.wood(DARK, 2, 9, 0.5))
        p.box((x, 6, 7), (2.4, 18, 2), m.wood(DARK, 1, 9, 0.2))
    for i in range(4):
        sag = [0.0, -0.3, 0.1, -0.2][i]
        p.box((1, 9.2 + i * 4.2, 10 + sag), (30, 3.5, 1.7), m.wood("b58557", 0, 20, [0.4, 0.0, 0.7, 0.2][i], worn=0.9, seed=i, nails=True))
    for i in range(2):
        p.box((0.5, 6.2, 15 + i * 5.6), (31, 1.5, 4.4), m.wood("a87649", 0, 20, [0.0, 0.5][i], worn=0.7, seed=7 + i, nails=True))


def lantern(m, at):
    """Paper on bamboo ribs, hung from a post with a small roof. Nothing is written on it."""
    p = m.p
    p.begin(at, stands_at=(at[0] + 16, at[1] + 16))
    p.blocks(16, 16, 2.0, 0, 27)
    p.box((10.5, 10.5, 0), (11, 11, 2.4), m.wood("8a8792", 0, 30, 0.3))
    p.box((12.3, 12.3, 2.4), (7.4, 7.4, 2), m.wood("7c7986", 0, 30, 0.5))
    p.box((14.5, 14.5, 4), (3, 3, 24), m.wood(DARK, 2, 9, 0.6))
    p.cone((16, 16, 26.5), (16, 16, 29), 4.0, 4.6, m.plain("33262a", 0.5))
    p.ball((16, 16, 40), (8.8, 8.8, 12.4), m.paper("ffc765", 3, 12.4, 40, 2.7))
    p.cone((16, 16, 50.4), (16, 16, 52.6), 4.7, 4.1, m.plain("33262a", 0.7))
    rod(m, (16, 16, 52), (16, 16, 57), 0.9, DARK, 0.5)
    p.prism((9, 9.5, 56), (14, 13, 5), m.tiles("5a5468", 3.2, 2.4, gable=m.plain(DARK, 0.4)))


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
