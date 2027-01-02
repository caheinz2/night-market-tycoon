"""The things that are drawn in the game's own style so far. Their fronts are at the largest y.

Nothing is written on any of them. Only the gate and a stall's main sign carry words.
"""
import numpy as np
from painter import Paint, dice, turn as _turn

WOOD, DARK = "a8744a", "6a4631"
BAMBOO = "b9a765"


def rod(m, a, b, r, code, tone=0.0):
    m.p.cone(a, b, r, r, m.plain(code, tone))


def bench(m):
    """Worn slats on a plain frame. The seat covers the middle of the cell, so that a click there finds it."""
    p = m.p
    _bench_frame(m, 2.4)
    for i in range(4):
        p.box((1, 9.2 + i * 4.6, 10), (30, 3.6, 1.7), m.wood("b58557", 0, 20, [0.4, 0.0, 0.7, 0.2][i], worn=0.9, seed=i, nails=True))
    for i in range(2):
        p.box((0.5, 6.2, 15 + i * 5.6), (31, 1.5, 4.4), m.wood("a87649", 0, 20, [0.0, 0.5][i], worn=0.7, seed=7 + i, nails=True))


def small_bench(m):
    """Three wide slats with clear gaps: four thin ones run together into stripes."""
    p = m.p
    _bench_frame(m, 3.0)
    for i in range(3):
        p.box((1, 8.6 + i * 6.5, 10), (30, 5.0, 2), m.plain("b58557", [0.2, 0.8, 0.4][i]))
    for i in range(2):
        p.box((0.5, 6.0, 14.4 + i * 6.4), (31, 2, 4.6), m.plain("a87649", [0.1, 0.7][i]))


def _bench_frame(m, thick):
    p = m.p
    for x in (3.5, 28.5 - thick):
        p.box((x, 4, 0), (thick, 2.2, 25), m.wood(DARK, 2, 9, 0.5))
        p.box((x, 24, 0), (thick, 2.2, 10), m.wood(DARK, 2, 9, 0.5))
        p.box((x, 6, 7), (thick, 19, 2), m.wood(DARK, 1, 9, 0.2))


def lantern(m):
    """Paper on bamboo ribs, hung from a post with a small roof."""
    _lantern(m, m.paper("ffc765", 3, 12.4, 40, 2.7), m.tiles("5a5468", 3.2, 2.4, gable=m.plain(DARK, 0.4)))


def small_lantern(m):
    """Fewer ribs, and a roof without tiles."""
    _lantern(m, m.paper("ffc765", 3, 12.4, 40, 5.0), m.plain("5a5468", 0.3))


def _lantern(m, paper, roof):
    p = m.p
    p.box((10.5, 10.5, 0), (11, 11, 2.4), m.wood("8a8792", 0, 30, 0.3))
    p.box((12.3, 12.3, 2.4), (7.4, 7.4, 2), m.wood("7c7986", 0, 30, 0.5))
    p.box((14.5, 14.5, 4), (3, 3, 24), m.wood(DARK, 2, 9, 0.6))
    p.cone((16, 16, 26.5), (16, 16, 29), 4.0, 4.6, m.plain("33262a", 0.5))
    p.ball((16, 16, 40), (8.8, 8.8, 12.4), paper)
    p.cone((16, 16, 50.4), (16, 16, 52.6), 4.7, 4.1, m.plain("33262a", 0.7))
    rod(m, (16, 16, 52), (16, 16, 57), 0.9, DARK, 0.5)
    p.prism((9, 9.5, 56), (14, 13, 5), roof)


def fence(m):
    """Bamboo canes tied to two rails, one cell long. It stands along the cell's front."""
    _fence(m, 5, 0.85, (0.0, 1.1, -0.5, 0.7, -0.2))


def small_fence(m):
    _fence(m, 3, 1.35, (0.0, 1.0, -0.6))


def _fence(m, canes, thick, rises):
    p, apart = m.p, 32.0 / canes
    for z in (5.0, 11.5):
        p.cone((0, 28.6, z), (32, 28.6, z), 0.8, 0.8, _cane(m, 0, 2))
    for i in range(canes):
        x, top = (i + 0.5) * apart, 15.5 + rises[i]
        p.cone((x, 27.0, 0), (x, 27.0, top), thick, thick * 0.92, _cane(m, 2, i))
        p.cone((x, 27.0, top - 0.3), (x, 27.0, top + 0.05), thick * 0.6, thick * 0.6, m.plain("6b5d38"))
        if m.fine:
            for z in (5.0, 11.5):  # Tied with black rope.
                p.box((x - 0.9, 26.2, z - 0.7), (1.8, 3.3, 1.4), m.plain("3b3230", 0.3))


def _cane(m, axis, seed):
    """Bamboo, with a pale ring at every joint."""
    ramp, px = m.ramp(BAMBOO), m.px
    def look(q, n, o):
        a = q[:, axis] + dice(np.array([seed]), seed=6)[0] * 5
        joint = np.mod(a, 6.4)
        return Paint(ramp, np.where(joint < px, -1.8, np.where(joint < 2 * px, 1.2, (dice(np.floor(a / 6.4), seed=seed) - 0.5) * 0.8)))
    return look


# Decorations

RED, NAVY, CREAM = "c43a2b", "2c4488", "f2e3c2"


def banner(m):
    """Two striped cloths on a tall pole, one to each side that can be seen. Nothing is written on them."""
    _banner(m, 3.0)


def small_banner(m):
    """Wider stripes."""
    _banner(m, 4.5)


def _banner(m, stripe):
    p, thick = m.p, 1.1 if m.fine else 1.5
    p.box((10.5, 10.5, 0), (11, 11, 2.6), m.wood("8a8792", 0, 30, 0.3))
    p.cone((16, 16, 2.6), (16, 16, 76), thick, thick * 0.8, _cane(m, 2, 3))
    p.ball((16, 16, 77.4), 2.0, m.plain("d9a63c", 0.8))
    for z, axis, codes in ((73, 0, (RED, CREAM)), (68, 1, (NAVY, CREAM))):
        # Each hangs from a cane of its own, away from the pole.
        low = np.array([16.0, 16.0, z])
        end = low.copy()
        end[axis] += 15.5
        p.cone(low, end, 0.7 if m.fine else 1.0, 0.7 if m.fine else 1.0, _cane(m, axis, axis + 1))
        corner, size = [17.6, 17.6, z - 40.0], [0.8, 0.8, 39.6]
        corner[1 - axis], size[axis] = 15.6, 13.5
        p.box(corner, size, m.cloth(codes, stripe, axis=axis, folds=0.3, every=6.5, seed=axis))


def chimes(m):
    """Glass bells under a small roof, each with a strip of paper that catches the wind."""
    _chimes(m, ((6.8, "8fd0dc"), (11.8, "e88a7a"), (16.8, "9fd8a8"), (21.8, "8fb4e8")), 2.7)


def small_chimes(m):
    """Three larger ones: four run together."""
    _chimes(m, ((7.0, "8fd0dc"), (14.0, "e88a7a"), (21.0, "9fd8a8")), 3.3)


def _chimes(m, bells, size):
    p = m.p
    for x in (2.5, 27.1):
        p.box((x - 0.8, 10, 0), (4, 12, 2.2), m.wood(DARK, 1, 9, 0.4))
        p.box((x, 14.8, 2.2), (2.4, 2.4, 43), m.wood(WOOD, 2, 9, 0.2))
    p.box((1, 15, 39), (30, 2, 2.2), m.wood(WOOD, 0, 9, 0.5))
    p.prism((-0.5, 9.5, 44.5), (33, 13, 5.5), m.tiles("5a5468", 3.2, 2.4, gable=m.plain(DARK, 0.4)) if m.fine else m.plain("5a5468", 0.3))
    for i, (x, code) in enumerate(bells):
        top = 36.5 - (i % 2) * 3.0
        rod(m, (x, 16.5, top), (x, 16.5, 39.5), 0.3 if m.fine else 0.5, "3b3230", 0.3)
        p.ball((x, 16.5, top - size), (size, size, size), m.plain(code, 1.0), cuts=[((0, 0, -1), size * 0.55)])
        if m.fine:  # Light on the glass.
            p.ball((x + 0.9, 18.6, top - size + 1.0), 0.8, m.plain("ffffff", 1.5))
        rod(m, (x, 16.5, top - size * 2 - 3), (x, 16.5, top - size), 0.25 if m.fine else 0.5, "3b3230", 0.5)
        p.box((x - size * 0.45, 16.2, top - size * 2 - 12), (size * 0.9, 0.6, 9), m.plain([CREAM, "f0b8b0", "cfe0c0", CREAM][i], 0.6), tilt=_turn(6 - 4 * i, 1))


POTS = (9, 9, 24), (23.5, 10.5, 21), (14, 23.5, 19)  # Where each stands, and how tall it is.


def glories(m):
    """Three pots with a ring of canes each, and the flowers climbing up them."""
    for i, (x, y, tall) in enumerate(POTS):
        _glory(m, x, y, tall, ("4f5fd0", "c85a9c", "7a4cc0")[i], i, 11, 2.3)


def small_glories(m):
    """Fewer and larger flowers."""
    for i, (x, y, tall) in enumerate(POTS):
        _glory(m, x, y, tall, ("4f5fd0", "c85a9c", "7a4cc0")[i], i, 5, 2.9)


def _glory(m, x, y, tall, code, seed, flowers, size):
    p = m.p
    p.cone((x, y, 0), (x, y, 7.4), 4.0, 5.4, m.plain("a8583c", 0.2))
    p.cone((x, y, 6.6), (x, y, 8.4), 5.9, 5.9, m.plain("b8684a", 0.6))
    p.cone((x, y, 8.3), (x, y, 8.6), 5.0, 5.0, m.plain("4a3830"))
    for k in range(3):
        a = np.pi * (0.25 + k * 2 / 3)
        rod(m, (x + 4.4 * np.cos(a), y + 4.4 * np.sin(a), 8), (x + 4.4 * np.cos(a), y + 4.4 * np.sin(a), 8 + tall), 0.4 if m.fine else 0.6, BAMBOO, 0.3)
    spots = dice(np.arange(60), seed=40 + seed), dice(np.arange(60), seed=50 + seed)
    for k in range(26 if m.fine else 14):  # Leaves all around.
        a, z = spots[0][k] * 2 * np.pi, 10 + (tall - 3) * (k + 0.5) / (26 if m.fine else 14)
        p.ball((x + 3.7 * np.cos(a), y + 3.7 * np.sin(a), z), (2.6, 2.6, 2.1), m.plain(["4e7c40", "3f6a3a", "64904a"][k % 3], spots[1][k] - 0.3))
    for k in range(flowers):  # On the sides that are seen.
        a = np.pi / 4 + (spots[1][k + 30] - 0.5) * np.pi * 1.1
        at = np.array([x + 5.6 * np.cos(a), y + 5.6 * np.sin(a), 11 + (tall - 3) * (k + 0.5) / flowers])
        p.ball(at, size, m.plain(code, 1.0))
        p.ball(at + size * 0.62, size * 0.5, m.plain("fdf4ff", 1.3))


def tub(m):
    """A wide wooden tub of water with bottles and a block of ice in it."""
    _tub(m, ((11, 11), (16.5, 8.5), (8.5, 17), (22, 11.5), (12, 21.5)), 1.5)


def small_tub(m):
    """Three thicker bottles."""
    _tub(m, ((10, 12), (18, 9), (10.5, 20.5)), 2.1)


def _tub(m, bottles, thick):
    p = m.p
    p.cone((16, 16, 0), (16, 16, 12), 12.6, 14.2, m.wood("b08a5c", 2, 3.2, 0.3) if m.fine else m.plain("b08a5c", 0.2))
    for z, r in ((2.6, 13.3), (8.4, 14.0)):
        p.cone((16, 16, z), (16, 16, z + 1.3), r, r + 0.15, m.plain("c9a95a", 0.4))
    p.cone((16, 16, 11.9), (16, 16, 12.1), 12.6, 12.6, _water(m))
    p.box((17.5, 16.5, 9.5), (7.5, 6.5, 5.5), m.plain("d8eef4", 1.3), tilt=_turn(20, 2))
    for i, (x, y) in enumerate(bottles):
        glass = m.plain("7cc4b0", 0.5 + 0.5 * (i % 2))
        p.cone((x, y, 10), (x, y, 17), thick, thick, glass)
        p.cone((x, y, 17), (x, y, 18.6), thick * 0.55, thick * 0.55, glass)
        p.cone((x, y, 18.6), (x, y, 21), thick * 0.8, thick * 0.75, glass)
        p.ball((x, y, 21.2), thick * 0.55, m.plain("e8f6f0", 1.4))


def _water(m):
    ramp = m.ramp("4f8fb4")
    return lambda q, n, o: Paint(ramp, (np.sin(np.hypot(q[:, 0] - 13, q[:, 1] - 19) * 1.5) > 0.55) * 1.3 + 0.2)
