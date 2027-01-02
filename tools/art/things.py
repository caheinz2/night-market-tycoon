"""The things that are drawn in the game's own style so far. Their fronts are at the largest y.

Nothing is written on any of them. Only the gate and a stall's main sign carry words.
"""
import numpy as np
from painter import Paint, dice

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
