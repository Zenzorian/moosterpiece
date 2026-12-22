"""Paints every texture of the location. Run: Blender -b --python tools/textures.py [-- name ...]"""
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).parent))
from painter import Brushes, fbm, paint, ramp, repaint, rgb, save_png

OUT = Path(__file__).parent.parent / "assets/textures"
N = 1024
PI = np.pi


def const(a):
    return lambda xs, ys: np.full(len(xs), a)


def grass(rng):
    t = fbm(N, N, 4, rng, 5) * 0.7 + fbm(N, N, 24, rng, 2) * 0.3
    t = np.clip((t - 0.3) / 0.4, 0, 1)
    ref = ramp(t, [(0, rgb("40632f")), (.35, rgb("5c833a")), (.65, rgb("7f9d45")), (1, rgb("aab35c"))])
    return repaint(ref, rng, [(70, 1.6), (38, 1.8), (22, 1.0)], const(PI / 2), wobble=.55, jitter=.045, aspect=4.5)


def dirt(rng):
    t = np.clip((fbm(N, N, 5, rng, 5) - .3) / .4, 0, 1)
    ref = ramp(t, [(0, rgb("8d694c")), (.4, rgb("ac8862")), (.75, rgb("c5a47c")), (1, rgb("dbc19b"))])
    out = repaint(ref, rng, [(90, 1.6), (44, 1.5)], const(0.15), wobble=.5, jitter=.03)
    n = 260                                             # painted pebbles: dark dab, light dab on top
    xs, ys = rng.integers(0, N, n), rng.integers(0, N, n)
    br = Brushes(rng, [14, 22], aspect=1.5, taper=.1, round_=1)
    si = rng.integers(0, 2, n)
    paint(out, np.tile(rgb("7d5a45"), (n, 1)), xs + 2, ys + 4, si, rng.random(n) * .6, br, rng)
    paint(out, np.tile(rgb("d9c3a5"), (n, 1)), xs, ys, si, rng.random(n) * .6, br, rng, jitter=.06)
    return out


def wood(rng):
    grain = fbm(N, N, 48, rng, 3, aspect=1 / 24)
    t = np.clip((grain * .75 + fbm(N, N, 4, rng, 3) * .25 - .28) / .44, 0, 1)
    ref = ramp(t, [(0, rgb("6d4a33")), (.3, rgb("946a48")), (.65, rgb("b98d62")), (1, rgb("d8b487"))])
    out = repaint(ref, rng, [(150, 1.8), (90, 1.3)], const(0), wobble=.035, jitter=.03, aspect=11)
    n = 70                                              # dark cracks
    xs, ys = rng.integers(0, N, n), rng.integers(0, N, n)
    paint(out, np.tile(rgb("553828"), (n, 1)), xs, ys, 0, rng.normal(0, .03, n) % PI,
          Brushes(rng, [110], aspect=28), rng, opacity=.7)
    return out


def plaster(rng):
    t = np.clip((fbm(N, N, 3, rng, 5) - .3) / .4, 0, 1)
    ref = ramp(t, [(0, rgb("d3c7b4")), (.35, rgb("e8dfcd")), (.7, rgb("f5efe0")), (1, rgb("fffaf0"))])
    return repaint(ref, rng, [(130, 1.6), (64, 1.4)], lambda x, y: rng.random(len(x)) * PI,
                   jitter=.018, impasto=.07, aspect=2.6)


def stone(rng):
    t = np.clip((fbm(N, N, 5, rng, 5) - .28) / .44, 0, 1)
    ref = ramp(t, [(0, rgb("77736f")), (.35, rgb("9b958c")), (.7, rgb("bdb5a6")), (1, rgb("dcd4c2"))])
    moss = np.clip((fbm(N, N, 6, rng, 4) - .56) * 9, 0, 1)[..., None]
    ref = ref * (1 - moss * .55) + np.array(rgb("8c9a55"), np.float32) * moss * .55
    return repaint(ref, rng, [(80, 1.6), (40, 1.5)], lambda x, y: rng.random(len(x)) * PI, jitter=.035, aspect=2.3)


def tile(rng):
    t = np.clip((fbm(N, N, 5, rng, 4) - .3) / .4, 0, 1)
    ref = ramp(t, [(0, rgb("a5482b")), (.4, rgb("cb6236")), (.75, rgb("e07d45")), (1, rgb("f0a265"))])
    return repaint(ref, rng, [(90, 1.6), (44, 1.4)], const(PI / 2), wobble=.3, jitter=.035)


def metal(rng):
    t = np.clip((fbm(N, N, 3, rng, 3, aspect=3) - .3) / .4, 0, 1)
    ref = ramp(t, [(0, rgb("8b9fac")), (.5, rgb("a7b8c0")), (.8, rgb("bfcccf")), (1, rgb("dfe5e2"))])
    return repaint(ref, rng, [(150, 1.6), (70, 1.0)], const(PI / 2), wobble=.08, jitter=.02, aspect=6)


def bark(rng):
    t = np.clip((fbm(N, N, 10, rng, 4, aspect=2.4) - .3) / .4, 0, 1)
    ref = ramp(t, [(0, rgb("463327")), (.4, rgb("705341")), (.75, rgb("97755a")), (1, rgb("bd9d79"))])
    return repaint(ref, rng, [(90, 1.7), (44, 1.4)], const(PI / 2), wobble=.22, jitter=.04, aspect=5)


def forest(rng):
    """Tree-crown dabs for distant wooded slopes: each crown is shadow, body, highlight."""
    out = np.tile(np.array(rgb("2f5240"), np.float32), (N, N, 1))
    n = 1500
    xs, ys = rng.integers(0, N, n), np.sort(rng.integers(0, N, n))
    br = Brushes(rng, [54, 40, 24], aspect=1.35, taper=.1, round_=1)
    tone = rng.random((n, 1))
    body = np.array(rgb("416f3f")) * (1 - tone) + np.array(rgb("6d9348")) * tone
    hi = np.array(rgb("7fa24e")) * (1 - tone) + np.array(rgb("b2bd62")) * tone
    for i in range(0, n, 25):                           # interleave so crowns overlap back to front
        s = slice(i, i + 25)
        m = len(xs[s])
        a = PI / 2 + rng.normal(0, .3, m)
        paint(out, np.tile(rgb("24443a"), (m, 1)), xs[s], ys[s] + 8, 0, a, br, rng)
        paint(out, body[s], xs[s], ys[s], 1, a, br, rng)
        paint(out, hi[s], xs[s] - 5, ys[s] - 9, 2, a, br, rng, opacity=.85)
    return out


def rock(rng):
    t = np.clip((fbm(N, N, 5, rng, 5, aspect=.6) - .28) / .44, 0, 1)
    ref = ramp(t, [(0, rgb("5f6579")), (.35, rgb("868797")), (.7, rgb("aba6a6")), (1, rgb("d0c8bb"))])
    return repaint(ref, rng, [(110, 1.6), (54, 1.4)], const(PI * .62), wobble=.5, jitter=.03, aspect=2.6)


# --- alpha cards -----------------------------------------------------------

def card(size, base):
    c = np.zeros((size, size, 4), np.float32)
    c[..., :3] = rgb(base)
    return c


def dabs(c, rng, xs, ys, length, angles, cols, aspect=2.2, taper=.6, jitter=.035, impasto=.09, round_=1):
    """Opaque dabs with alpha; cols Nx3."""
    col = np.hstack([np.asarray(cols, np.float32), np.ones((len(xs), 1), np.float32)])
    return paint(c, col, np.asarray(xs), np.asarray(ys), 0, np.asarray(angles) % PI,
                 Brushes(rng, [length], aspect=aspect, taper=taper, bristle=.3, round_=round_), rng,
                 jitter=jitter, impasto=impasto, opacity=1, wrap_y=False, wrap_x=False)


def mix(a, b, t):
    t = np.asarray(t)[:, None]
    return np.array(rgb(a)) * (1 - t) + np.array(rgb(b)) * t


def leaf_clump(rng, dark, mid, light, leaf=30, n=620):
    """Ragged spray of leaves: twigs radiate from the centre, leaves sit along them."""
    s = 512
    c = card(s, mid)
    twigs = 15
    ta = np.arange(twigs) / twigs * 2 * PI + rng.normal(0, .12, twigs)
    tl = rng.uniform(150, 232, twigs)
    for k, (a, b, frac) in enumerate([(dark, mid, 1.0), (mid, light, .8), (mid, light, .45)]):
        m = int(n * frac)
        ti = rng.integers(0, twigs, m)
        t = rng.random(m) ** .7 * (1 - .13 * k)
        spread = (22 + 26 * (1 - t)) * rng.normal(0, .8, m)
        x = s / 2 + np.cos(ta[ti]) * tl[ti] * t - np.sin(ta[ti]) * spread
        y = s / 2 + np.sin(ta[ti]) * tl[ti] * t + np.cos(ta[ti]) * spread + (10, -4, -18)[k]
        x, y = np.clip(x, 24, 488), np.clip(y, 24, 488)
        tone = np.clip(.5 - (y - s / 2) / 420 + rng.normal(0, .2, m), 0, 1)
        dabs(c, rng, x, y, leaf - 3 * k, ta[ti] + rng.choice([-1, 1], m) * rng.uniform(.3, 1.1, m),
             mix(a, b, tone), aspect=1.9, taper=.3)
    return c


def conifer(rng):
    s = 512
    c = card(s, "33583f")
    for layer, (a, b) in enumerate([("1f4035", "33583f"), ("33583f", "5f8650")]):
        m = 420 if layer == 0 else 300
        u = rng.random(m)                               # along the bough, left -> right
        side = rng.random(m) * 2 - 1
        x = 30 + u * 440
        half = 120 * np.sin(np.clip(u, 0.02, 1) * PI) ** .6 * (1.1 - .5 * u)
        y = 230 + side * half + 30 * u - layer * 12
        ang = np.where(side > 0, .75, -.75) + rng.normal(0, .2, m)
        dabs(c, rng, x, y, 56, ang, mix(a, b, rng.random(m)), aspect=5)
    return c


def stems(c, rng, tops, base_y, colour="4f7a35", width=9, lean=26):
    """Curved stems as chains of short strokes; returns nothing, paints on c."""
    for tx, ty in tops:
        bx = c.shape[1] / 2 + (tx - c.shape[1] / 2) * .45 + rng.normal(0, lean * .3)
        t = np.linspace(0, 1, int((base_y - ty) / 14) + 2)
        x = bx + (tx - bx) * t ** 1.6
        y = base_y + (ty - base_y) * t
        ang = np.arctan2(np.gradient(y), np.gradient(x))
        dabs(c, rng, x, y, 34, ang, np.tile(rgb(colour), (len(t), 1)), aspect=34 / width, taper=0, round_=0)


def blades(c, rng, n, base_y, top, cols=("3f6b2a", "9dbb47"), spread=200):
    for _ in range(n):
        tx = 256 + rng.normal(0, spread * .5)
        ty = base_y - (base_y - top) * rng.uniform(.45, 1)
        t = np.linspace(0, 1, 16)
        bx = 256 + (tx - 256) * .4
        x, y = bx + (tx - bx) * t ** 2, base_y + (ty - base_y) * t
        ang = np.arctan2(np.gradient(y), np.gradient(x))
        for lo, hi, w in ((0, 8, 14), (8, 13, 10), (13, 16, 6)):
            dabs(c, rng, x[lo:hi], y[lo:hi], 44, ang[lo:hi], mix(*cols, t[lo:hi]), aspect=44 / w, taper=0, round_=.2)


def rosette(c, rng, x, y, r, petals, col_a, col_b, centre=None, squash=.55, aspect=2.0, inner=.55):
    """One flower head seen at an angle: petals are single brush dabs."""
    th = np.arange(petals) / petals * 2 * PI + rng.random() * PI
    order = np.argsort(np.sin(th))
    th = th[order]
    px, py = x + np.cos(th) * r * inner, y + np.sin(th) * r * inner * squash
    ang = np.arctan2(np.sin(th) * squash, np.cos(th))
    dabs(c, rng, px, py, int(r * 1.15), ang, mix(col_a, col_b, .5 - .5 * np.sin(th)), aspect=aspect, taper=.1)
    if centre:
        dabs(c, rng, [x, x - 1], [y, y - r * .08], max(8, int(r * .62)), [0, 0],
             [np.array(rgb(centre)) * .8, rgb(centre)], aspect=1.35, taper=0)


def spots(rng, n, x0, x1, y0, y1, gap):
    pts = []
    for _ in range(4000):
        p = (rng.uniform(x0, x1), rng.uniform(y0, y1))
        if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > gap ** 2 for q in pts):
            pts.append(p)
        if len(pts) == n:
            break
    return sorted(pts, key=lambda p: p[1])


def f_daisy(rng):
    c = card(512, "7d9a4a")
    tops = spots(rng, 7, 60, 450, 50, 320, 105)
    blades(c, rng, 26, 508, 150)
    stems(c, rng, tops, 508)
    for x, y in tops:
        rosette(c, rng, x, y, rng.uniform(36, 46), 12, "b9c0dc", "f8f3e6", "f2b62c", aspect=3.0)
    return c


def f_poppy(rng):
    c = card(512, "8a6a35")
    tops = spots(rng, 5, 80, 430, 80, 290, 120)
    blades(c, rng, 12, 508, 260)
    stems(c, rng, tops, 508, "5b7a3a")
    for x, y in tops:
        rosette(c, rng, x, y, 62, 6, "b32518", "f2582e", None, .7, aspect=1.25, inner=.42)
        rosette(c, rng, x, y + 5, 40, 4, "d93a20", "ff7a45", "3a2030", .7, aspect=1.3, inner=.4)
    return c


def f_lupine(rng, a="5b3f9e", b="b48be0", tip="d9c3f0"):
    c = card(512, "6b6a80")
    tops = spots(rng, 4, 90, 420, 30, 120, 85)
    blades(c, rng, 12, 508, 330)
    stems(c, rng, tops, 508)
    for x, y in tops:
        m = 85
        t = np.sort(rng.random(m))[::-1]                # bottom -> top
        length = rng.uniform(230, 290)
        w = 34 * (1 - (1 - t) * .75)
        side = rng.uniform(-1, 1, m)
        px, py = x + side * w, y + t * length
        col = mix(a, b, np.clip(.55 - side * .35 + rng.normal(0, .15, m), 0, 1))
        col = col * t[:, None] ** .3 + np.array(rgb(tip)) * (1 - t[:, None] ** .3)
        dabs(c, rng, px, py, 26, side * .7, col, aspect=1.6, taper=.2)
    return c


def f_cornflower(rng):
    c = card(512, "5f7a7a")
    tops = spots(rng, 6, 80, 430, 60, 290, 100)
    blades(c, rng, 14, 508, 230)
    stems(c, rng, tops, 508, "5e8155")
    for x, y in tops:
        rosette(c, rng, x, y, 52, 11, "2f4fc0", "7fa6f5", "3a2f8a", .65, aspect=2.4)
    return c


def f_buttercup(rng):
    c = card(512, "a3a040")
    tops = spots(rng, 11, 60, 450, 60, 330, 72)
    blades(c, rng, 14, 508, 230)
    stems(c, rng, tops, 508, width=7)
    for x, y in tops:
        rosette(c, rng, x, y, 34, 5, "e39a18", "ffe04a", "d07a10", .7, aspect=1.3, inner=.45)
    return c


def f_pink(rng):
    c = card(512, "8a6a70")
    tops = spots(rng, 8, 70, 440, 60, 260, 85)
    blades(c, rng, 12, 508, 260)
    stems(c, rng, tops, 508)
    for x, y in tops:                                   # loose heads of small dabs
        m = 26
        r, th = np.sqrt(rng.random(m)) * 42, rng.random(m) * 2 * PI
        order = np.argsort(-np.sin(th) * r)
        r, th = r[order], th[order]
        dabs(c, rng, x + r * np.cos(th), y + r * np.sin(th) * .75, 25, rng.random(m) * PI,
             mix("b8317f", "ff9fd0", np.clip(.5 - np.sin(th) * .4 + rng.normal(0, .15, m), 0, 1)), aspect=1.4)
    return c


def f_seed(rng):
    c = card(512, "a9a357")
    tops = spots(rng, 9, 60, 450, 20, 160, 45)
    blades(c, rng, 22, 508, 160)
    stems(c, rng, tops, 508, "8f9a5c", width=6)
    for x, y in tops:
        m = 26
        t = np.sort(rng.random(m))
        side = rng.choice([-1, 1], m)
        dabs(c, rng, x + side * 11 * t, y + t * 120, 22, side * -1.0,
             mix("8f9a68", "cdbfae", rng.random(m)), aspect=3)
    return c


def f_hydrangea(rng):
    """Garden flower heads on leaves; used for beds, bushes and climbing plants."""
    c = leaf_clump(rng, "2c4d2b", "4d7a35", "86a84a", 36, 420)
    for x, y in spots(rng, 7, 110, 400, 100, 380, 105):
        m = 46
        r, th = np.sqrt(rng.random(m)) * 50, rng.random(m) * 2 * PI
        t = np.clip(.5 - np.sin(th) * r / 70 + rng.normal(0, .12, m), 0, 1)
        dabs(c, rng, x + r * np.cos(th), y + r * np.sin(th) * .85, 27, rng.random(m) * PI,
             mix("8f8f9f", "ffffff", t), aspect=1.35, taper=.1)   # near-white: tinted per plant
    return c


def atlas(cells, cols):
    rows = [np.hstack(cells[i:i + cols]) for i in range(0, len(cells), cols)]
    return np.vstack(rows)


def leaves(rng):
    return atlas([
        leaf_clump(rng, "2c5136", "527c3b", "95a951"),          # apple tree
        leaf_clump(rng, "234838", "456f3b", "879e4c", 27, 700),  # broadleaf
        conifer(rng),
        leaf_clump(rng, "29482f", "487037", "85a04c", 28, 620),  # bush, ivy
    ], 2)


def flowers(rng):
    return atlas([f_daisy(rng), f_poppy(rng), f_lupine(rng), f_cornflower(rng),
                  f_buttercup(rng), f_pink(rng), f_seed(rng), f_hydrangea(rng)], 4)


ALL = [grass, dirt, wood, plaster, stone, tile, metal, bark, forest, rock, leaves, flowers]

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for i, fn in enumerate(ALL):
        if not want or fn.__name__ in want:
            save_png(OUT / f"{fn.__name__}.png", fn(np.random.default_rng(100 + i)))
