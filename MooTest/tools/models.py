"""Farm models. Run: Blender -b --python tools/models.py -- [name ...]   (no names = all)"""
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).parent))
import layout as L
from meshkit import Mesh, rot_x, rot_y, rot_z
from world import export, height, poly_dist, smooth_line

OUT = Path(__file__).parent.parent / "assets/models"
PI = np.pi
A = np.array

# tints over the painted textures
OAK, DARK, HONEY, GREY = A([.95, .86, .78]), A([.62, .52, .47]), A([1.25, 1.02, .78]), A([.95, .97, 1.0])
WHITE, OCHRE = A([1.0, .98, .94]), A([1.35, .92, .5])
STRAW = A([1.42, 1.28, .72])


# --- building blocks ---------------------------------------------------------

def wall(m, p0, p1, y0, y1, t, openings, mat="plaster", tint=WHITE, solid=True):
    """Straight wall with rectangular openings (u0, u1, v0, v1) measured along p0->p1 and from y0."""
    p0, p1 = A(p0, float), A(p1, float)
    d = p1 - p0
    ln = np.hypot(*d)
    d /= ln
    rot = rot_y(np.arctan2(-d[1], d[0]))
    cuts = sorted({0, ln, *[k for o in openings for k in o[:2]]})
    for a, b in zip(cuts[:-1], cuts[1:]):
        spans = [(y0, y1)]
        for u0, u1, v0, v1 in openings:
            if a >= u0 - 1e-6 and b <= u1 + 1e-6:
                spans = [(y0, y0 + v0), (y0 + v1, y1)]
        for lo, hi in spans:
            if hi - lo > .01:
                c = p0 + d * (a + b) / 2
                m.box((c[0], (lo + hi) / 2, c[1]), (b - a, hi - lo, t), mat, tint, rot, bevel=0, uvs=.45,
                      solid=solid, spread=0, cuts=2.2)


def boards(m, p0, p1, y0, top, openings, tint, w=.19, t=.045, gap=.012):
    """Vertical cladding; top(u) gives the upper edge."""
    p0, p1 = A(p0, float), A(p1, float)
    d = p1 - p0
    ln = np.hypot(*d)
    d /= ln
    rot = rot_y(np.arctan2(-d[1], d[0]))
    n = int(round(ln / w))
    w = ln / n
    for i in range(n):
        u = (i + .5) * w
        spans = [(y0, top(u))]
        for u0, u1, v0, v1 in openings:
            if u0 < u < u1:                             # a door and a hatch may share the same board
                spans = [s for lo, hi in spans for s in ((lo, min(hi, v0)), (max(lo, v1), hi))]
        for lo, hi in spans:
            if hi - lo > .05:
                c = p0 + d * u
                m.box((c[0], (lo + hi) / 2 + m.rng.normal(0, .008), c[1]), (w - gap, hi - lo, t), "wood", tint,
                      rot @ rot_z(m.rng.normal(0, .004)), bevel=.009, spread=.13)


def drystone(m, p0, p1, h, t=.44, cap=True, solid=True):
    p0, p1 = A(p0, float), A(p1, float)
    d = p1 - p0
    ln = np.hypot(*d)
    d /= ln
    yaw = np.arctan2(-d[1], d[0])
    r = m.rng
    mid = (p0 + p1) / 2
    m.box((mid[0], h * .46, mid[1]), (ln - .1, h * .9, t * .7), "stone", A([.35, .33, .36]), rot_y(yaw), bevel=0, spread=0)
    if solid:
        m.solid.append((A([mid[0], h / 2, mid[1]]), A([ln, h, t]), rot_y(yaw)))
    top = h - (.12 if cap else 0)
    y = 0.0
    while y < top - .05:
        hh = min(r.uniform(.17, .27), top - y)
        if top - y - hh < .08:
            hh = top - y
        u = -r.uniform(0, .2)
        while u < ln - .02:
            w = r.uniform(.26, .62)
            a, b = max(u, 0), min(u + w, ln)
            u += w
            if b - a < .07:
                continue
            c = p0 + d * (a + b) / 2
            warm = r.random()
            tint = A([1.02, .97, .9]) * warm + A([.9, .94, 1.02]) * (1 - warm)
            m.box((c[0], y + hh / 2, c[1]), (b - a - .018, hh - .016, t * r.uniform(.9, 1.08)), "stone", tint,
                  rot_y(yaw + r.normal(0, .02)) @ rot_z(r.normal(0, .02)), bevel=.045, wobble=.012, spread=.13, uvs=.8)
        y += hh
    if cap:
        u = 0.0
        while u < ln - .1:
            w = min(r.uniform(.4, .75), ln - u)
            c = p0 + d * (u + w / 2)
            m.box((c[0], h - .05 + r.normal(0, .01), c[1]), (w - .02, r.uniform(.1, .14), t * r.uniform(1.12, 1.25)), "stone",
                  A([1.08, 1.04, .98]), rot_y(yaw + r.normal(0, .03)) @ rot_z(r.normal(0, .02)), bevel=.04, wobble=.015, uvs=.7)
            u += w


def tile_roof(m, x0, x1, z0, z1, eave, pitch, over_e, over_g, tint=A([1., 1., 1.]), w=.25, sag=.07, moss=.05):
    """Gable roof with the ridge along x: deck, rafters, individual clay tiles, ridge caps."""
    first = len(m.v)
    r = m.rng
    zc, half = (z0 + z1) / 2, (z1 - z0) / 2
    tan = np.tan(pitch)
    ridge = eave + half * tan
    a, b = x0 - over_g, x1 + over_g
    slope = (half + over_e) / np.cos(pitch)
    for sg in (-1, 1):
        d = A([0, -np.sin(pitch), sg * np.cos(pitch)])
        n = A([0, np.cos(pitch), sg * np.sin(pitch)])
        top = A([0, ridge, zc])
        rot = rot_x(sg * pitch)
        c = top + d * slope / 2 + n * .02
        m.box(((a + b) / 2, c[1], c[2]), (b - a, .035, slope), "wood", OAK, rot, bevel=0, cuts=1.5)
        for x in np.arange(a + .06, b, .62):            # rafter tails under the eaves
            q = top + d * (slope - .02) - n * .06
            p = top + d * (slope * .02) - n * .06
            m.bar((x, p[1], p[2]), (x, q[1], q[2]), .08, .11, "wood", DARK, bevel=.01)
        rows = int(slope / .27)
        step = slope / rows
        cols = int((b - a) / w)
        cw = (b - a) / cols
        us = np.linspace(0, 1, 5)
        arch = np.sin(us * PI)
        sl = np.cos(us * PI)
        for j in range(rows):
            for i in range(cols):
                jit = r.normal(0, 1, 4)
                cx = a + (i + .5) * cw + jit[0] * .006
                s1 = (j + 1) * step + .03 + jit[1] * .012
                s0 = s1 - step - .06
                lift = .055 + max(0, jit[2]) * .008
                V, N, UV, C = [], [], [], []
                hue = r.random()
                col = tint * (A([1.12, 1.0, .9]) if hue > .85 else A([.8, .78, .85]) if hue < .12 else A([1., 1., 1.])) * m.tint(.10)
                if r.random() < moss * (1 + 2 * j / rows):
                    col = col * A([.72, 1.15, .85])
                off = r.random(2) * 5
                for s, y, k in ((s0, .02, .72), (s1, lift, 1.12), (s1 + .004, lift - .035, .55)):
                    for q in range(5):
                        p = top + d * s + n * (y + .045 * arch[q] * (1 if k > .6 else .75))
                        V.append((cx + (us[q] - .5) * cw * 1.04, p[1], p[2]))
                        nn = n + A([-sl[q] * .75, 0, 0]) if k > .6 else d + n * .2
                        N.append(nn / np.linalg.norm(nn))
                        UV.append((us[q] * .22 + off[0], s * .9 + off[1]))
                        C.append(np.minimum(col * k * (.8 + .28 * arch[q]), 1.8))
                F = [(k * 5 + q, k * 5 + 5 + q, k * 5 + 6 + q, k * 5 + 1 + q) for k in (0, 1) for q in range(4)]
                if sg < 0:
                    F = [f[::-1] for f in F]
                m.add(V, F, UV, C, "tile", N)
    for x in np.arange(a + .16, b, .33):                # ridge caps
        m.tube([(x - .19, ridge + .055, zc), (x + .19, ridge + .075, zc)], [.115, .13], "tile", tint * 1.05, seg=8, cap0=True, cap1=True)
    for sg in (-1, 1):                                  # barge boards on the gables
        d = A([0, -np.sin(pitch), sg * np.cos(pitch)])
        for x in (a, b):
            q = A([x, ridge, zc]) + d * slope
            m.bar((x, ridge - .02, zc), q - A([0, .02, 0]), .05, .2, "wood", DARK, bevel=.012)
    if sag:                                             # an old, slightly tired ridge line
        for k in range(first, len(m.v)):
            v = m.v[k]
            v[:, 1] -= sag * np.sin(np.clip((v[:, 0] - a) / (b - a), 0, 1) * PI) * np.clip((v[:, 1] - eave) / (ridge - eave), .2, 1)
    return ridge


def frame_at(c, yaw):
    """Local frame: u along the wall, y up, out of the wall."""
    R = rot_y(yaw)
    c = A(c, float)
    return lambda u, y, o: c + R @ A([u, y, o]), R


def window(m, c, yaw, w, h, shutters=True, box=None, wood=HONEY, recess=.12):
    """c: centre of the sill line on the outer wall face; the wall faces local +z."""
    P, R = frame_at(c, yaw)
    g = [P(-w / 2, 0, -recess), P(w / 2, 0, -recess), P(w / 2, h, -recess), P(-w / 2, h, -recess)]
    lo, hi = A([.42, .5, .62]), A([.95, 1.12, 1.25])
    m.quad(g, "glass", [lo, lo, hi, hi], uv=((0, 0), (w * .6, 0), (w * .6, h * .6), (0, h * .6)))
    for s in (-1, 1):                                   # curtains
        x0, x1 = s * w / 2, s * w * .24
        q = [P(min(x0, x1), 0, -recess + .01), P(max(x0, x1), 0, -recess + .01),
             P(max(x0, x1 * .55 if s > 0 else x1), h, -recess + .01), P(min(x0, x1), h, -recess + .01)]
        m.quad(q, "plaster", A([.78, .78, .82]))
    f = .065
    for u in (-w / 2 + f / 2, w / 2 - f / 2):
        m.box(P(u, h / 2, -recess + .04), (f, h, .07), "wood", wood, R)
    for y in (f / 2, h - f / 2):
        m.box(P(0, y, -recess + .04), (w, f, .07), "wood", wood, R)
    m.box(P(0, h / 2, -recess + .03), (.035, h, .04), "wood", wood, R)
    m.box(P(0, h * .62, -recess + .03), (w, .035, .04), "wood", wood, R)
    m.box(P(0, -.04, .05), (w + .2, .07, .2), "wood", wood, R, bevel=.015)
    m.box(P(0, h + .06, .02), (w + .22, .12, .1), "wood", DARK * 1.15, R, bevel=.015)
    if shutters:
        sw = w * .5
        for s in (-1, 1):
            for k in range(3):
                m.box(P(s * (w / 2 + .03 + sw * (k + .5) / 3), h / 2, .035), (sw / 3 - .008, h, .035), "wood", OCHRE, R, bevel=.008)
            for y in (.2, .8):
                m.box(P(s * (w / 2 + .03 + sw / 2), h * y, .06), (sw * .94, .07, .025), "wood", OCHRE * .8, R, bevel=.007)
    if box is not None:
        m.box(P(0, -.2, .17), (w + .05, .2, .22), "wood", OAK, R, bevel=.012)
        for u in np.arange(-w / 2 + .1, w / 2, .17):
            for _ in range(2):
                a = m.rng.uniform(0, PI)
                sz = m.rng.uniform(.3, .42)
                m.card(P(u + m.rng.normal(0, .03), -.02 + sz * .24, .2), sz, R @ A([np.cos(a), 0, np.sin(a)]), (0, 1, 0), 7, 4, 2,
                       "flowers", R @ A([0, .8, .6]), box)


def door(m, c, yaw, w, h, tint=HONEY):
    P, R = frame_at(c, yaw)
    n = 5
    for k in range(n):
        m.box(P((k + .5) / n * w - w / 2, h / 2, -.08), (w / n - .008, h, .05), "wood", tint * .9, R, bevel=.01)
    for y in (.18, .82):
        m.box(P(0, h * y, -.045), (w * .92, .11, .03), "wood", tint * .72, R, bevel=.008)
    for u in (-w / 2 - .06, w / 2 + .06):
        m.box(P(u, h / 2, 0), (.12, h + .06, .16), "wood", DARK, R, bevel=.014)
    m.box(P(0, h + .08, 0), (w + .34, .16, .18), "wood", DARK, R, bevel=.016)
    m.box(P(w * .36, h * .47, -.03), (.03, .14, .05), "metal", .5, R, bevel=.008)


def ball(m, c, r, mat, tint, seg=8, rings=5):
    a = np.linspace(-PI / 2, PI / 2, rings + 1)
    m.tube([A(c) + A([0, np.sin(t) * r, 0]) for t in a], np.maximum(np.cos(a) * r, r * .02), mat, tint, seg=seg)


def leaves_clump(m, c, r, n, cell, size, crown, tint, mat="leaves", cols=2, rows=2, up=.15):
    """Cards on a lump of foliage; normals point away from the lump so light forms big painted masses."""
    rng = m.rng
    c, crown = A(c, float), A(crown, float)
    out = c - crown
    out = out / (np.linalg.norm(out) + 1e-6)
    for i in range(n):
        d = rng.normal(0, 1, 3)
        d /= np.linalg.norm(d)
        d = d + out * .45
        d /= np.linalg.norm(d)
        face = d + rng.normal(0, .45, 3)
        face /= np.linalg.norm(face)
        rt = np.cross(face, rng.normal(0, 1, 3))
        rt /= np.linalg.norm(rt)
        u = np.cross(face, rt)
        p = c + d * r * rng.uniform(.35, .75)
        s = size * rng.uniform(.8, 1.2)
        corners = [p - rt * s / 2 - u * s / 2, p + rt * s / 2 - u * s / 2, p + rt * s / 2 + u * s / 2, p - rt * s / 2 + u * s / 2]
        N = [(q - c) / r * .55 + out * .55 + A([0, up, 0]) for q in corners]
        N = A([q / np.linalg.norm(q) for q in N])
        deep = np.clip(.68 + .32 * (d @ out) + .22 * d[1], .5, 1.12)
        col = tint * deep * (1 + rng.normal(0, .06))
        m.card(p, s, rt, u, cell, cols, rows, mat, N, col)


# --- buildings -----------------------------------------------------------------

def house(m):
    H, t = 2.65, .3
    px = -7.5
    zp = (L.PORCH[1] + L.PORCH[3]) / 2 - 8.25
    drystone(m, (-5.03, -2.42), (5.03, -2.42), .38, .3, cap=False, solid=False)
    drystone(m, (-5.03, 2.42), (5.03, 2.42), .38, .3, cap=False, solid=False)
    drystone(m, (4.93, -2.5), (4.93, 2.5), .38, .3, cap=False, solid=False)
    drystone(m, (-4.93, -2.5), (-4.93, 2.5), .38, .3, cap=False, solid=False)
    wins = [(-3.4, 1.05), (-.55, 1.05), (2.8, 1.35)]
    ops = [(x + 5 - w / 2, x + 5 + w / 2, .95, 2.05) for x, w in wins]
    wall(m, (-5, -2.35), (5, -2.35), 0, H, t, ops)
    wall(m, (-5, 2.35), (5, 2.35), 0, H, t, ops)
    dz = zp + 2.2
    wall(m, (-4.85, -2.2), (-4.85, 2.2), 0, H, t, [(dz - .48, dz + .48, 0, 2.42)])
    wall(m, (4.85, -2.2), (4.85, 2.2), 0, H, t, [(1.65, 2.75, .95, 2.05)])
    for x, w in wins:
        window(m, (x, .95, -2.5), PI, w, 1.1, box=A([1.5, .42, .36]) if x < 2 else A([1.25, .6, 1.0]))
        window(m, (x, .95, 2.5), 0, w, 1.1)
    window(m, (5, .95, 0), PI / 2, 1.1, 1.1, box=A([1.5, .42, .36]))
    door(m, (-5, .35, zp), -PI / 2, .96, 2.06)
    pitch = np.radians(45)
    for x, s in ((-5, -1), (5, 1)):                     # gable triangles
        ridge = H + 2.5 * np.tan(pitch)
        for k in range(8):                              # strips, so occlusion shades under the eaves
            a, b = k / 8, (k + 1) / 8
            q = [(x, H + (ridge - H) * a, -2.5 * (1 - a)), (x, H + (ridge - H) * a, 2.5 * (1 - a)),
                 (x, H + (ridge - H) * b, 2.5 * (1 - b)), (x, H + (ridge - H) * b, -2.5 * (1 - b))]
            q = q if s < 0 else q[::-1]
            m.quad(q, "plaster", WHITE, uv=[(p[2] * .45, p[1] * .45) for p in q], normal=(s, 0, 0))
        window(m, (x + s * .02, H + .75, 0), s * PI / 2, .8, .85, recess=-.03)
        for z in (-2.5, 2.5):
            m.box((x - s * .02, H / 2 + .18, z * .985), (.16, H - .3, .16), "wood", DARK, bevel=.02)
        m.box((x + s * .01, H, 0), (.14, .18, 5.1), "wood", DARK, bevel=.02)
    for z in (-2.52, 2.52):
        m.box((0, H - .06, z), (10.1, .18, .12), "wood", DARK, bevel=.02, uvs=.4)
    ridge = tile_roof(m, -5, 5, -2.5, 2.5, H, pitch, .5, .42)
    # chimney
    cx, cz, top = 2.4, -.9, ridge + .85
    y = ridge - 1.6
    while y < top:
        for k in range(4):
            a = k * PI / 2 + (.0 if int(y / .13) % 2 else .0)
            for q in (-.17, .17):
                o = rot_y(a) @ A([q + (.06 if int(y / .13) % 2 else -.06), 0, .27])
                m.box((cx + o[0], y + .065, cz + o[2]), (.31, .115, .15), "tile", A([.88, .74, .74]), rot_y(a), bevel=.012, spread=.14)
        y += .13
    m.box((cx, top + .04, cz), (.82, .1, .82), "stone", GREY, bevel=.03)
    m.box((cx, top + .05, cz), (.4, .12, .4), "stone", .15, bevel=0)
    # porch: 2.77 x 1.76 m
    x0, x1, z0, z1 = L.PORCH[0] + px, -5.0, L.PORCH[1] - 8.25, L.PORCH[3] - 8.25
    n = 11
    xs = x0 + .62
    for k in range(n):
        w = (z1 - z0) / n
        m.box(((xs + x1) / 2, .33, z0 + (k + .5) * w), (x1 - xs, .05, w - .01), "wood", OAK, bevel=.01, spread=.13)
    m.box(((xs + x1) / 2, .15, zp), (x1 - xs - .06, .3, z1 - z0 - .06), "wood", DARK * .8, bevel=.01)
    m.solid.append((A([(xs + x1) / 2, .17, zp]), A([x1 - xs, .35, z1 - z0]), np.eye(3)))
    for k, h in ((0, .11), (1, .22)):
        m.box((x0 + .16 + k * .31, h - .03, zp), (.33, .06, z1 - z0 - .3), "wood", OAK, bevel=.014)
        m.box((x0 + .2 + k * .31, h / 2 - .03, zp), (.26, h - .04, z1 - z0 - .4), "wood", DARK * .8, bevel=0)
    ln = np.hypot(.75, .35)                             # one smooth collision ramp instead of steps
    m.solid.append((A([x0 + .29, .13, zp]), A([ln, .06, z1 - z0 - .3]), rot_z(np.arctan2(.35, .75))))
    for z in (z0 + .07, z1 - .07):
        m.box((xs + .08, 1.36, z), (.13, 2.02, .13), "wood", OAK, bevel=.018, solid=True)
        m.box((x1 - .04, 1.36, z), (.1, 2.02, .12), "wood", OAK, bevel=.018)
        m.box(((xs + x1) / 2, 2.36, z), (x1 - xs + .1, .14, .14), "wood", OAK, bevel=.018)
        for q in (.62, 1.12):
            m.box(((xs + x1) / 2, q + (.12 if q > 1 else 0), z), (x1 - xs - .1, .07, .06), "wood", OAK, bevel=.012)
        for x in np.arange(xs + .3, x1 - .1, .22):
            m.box((x, .8, z), (.05, .85, .04), "wood", OAK, bevel=.008)
        m.solid.append((A([(xs + x1) / 2, .85, z]), A([x1 - xs, 1.0, .1]), np.eye(3)))
        s = np.sign(z - zp)
        m.bar((xs + .08, 1.95, z), (xs + .5, 2.3, z), .07, .07, "wood", OAK)
    m.box((xs + .08, 2.36, zp), (.14, .14, z1 - z0), "wood", OAK, bevel=.018)
    tile_roof(m, xs, x1 - .15, z0, z1, 2.43, np.radians(36), .2, .16, sag=.02, w=.22)
    for z, s in ((z0 + .3, 1.0), (z1 - .28, .85)):      # pots by the door
        pot(m, (x1 - .3, .355, z), s * .5, A([.7, .85, 1.5]) if s < 1 else A([1.5, .62, .7]))
    # ivy and roses climbing the north-west corner
    for k in range(34):
        y = m.rng.uniform(.2, 2.6)
        q = A([-5 + m.rng.exponential(.38) % .6 * (1.3 - y / 4), y, -2.58])
        a = m.rng.uniform(0, 2 * PI)
        m.card(q, m.rng.uniform(.4, .62), (np.cos(a), np.sin(a), .15), (-np.sin(a), np.cos(a), 0), 3 if k % 4 else 7, 2 if k % 4 else 4, 2,
               "leaves" if k % 4 else "flowers", (0, .5, -.85), A([.92, .98, .9]) if k % 4 else A([1.35, .85, .95]))


def pot(m, c, s, flower):
    c = A(c, float)
    m.tube([c, c + [0, s * .05, 0], c + [0, s * .55, 0], c + [0, s * .56, 0], c + [0, s * .68, 0]],
           A([.2, .22, .3, .34, .34]) * s, "tile", A([.95, .9, .88]), seg=12)
    m.tube([c + [0, s * .6, 0], c + [0, s * .62, 0]], A([.31, .31]) * s, "dirt", .35, seg=12, cap1=True)
    for k in range(7):
        a = k * 1.3
        m.card(c + A([np.cos(a) * .12, 1.0, np.sin(a) * .12]) * s, s * 1.05, (np.cos(a), 0, np.sin(a)), (0, 1, 0), 7, 4, 2, "flowers",
               (np.cos(a + 1.57) * .4, .85, np.sin(a + 1.57) * .4), flower)


def barn(m):
    H, base = 2.75, .9
    dw, de = L.PLATFORM[2] + 7.5, 0.0
    pitch = np.radians(38)
    zN, zS = -3.05, 3.05
    X = 4.8
    r = m.rng
    # stone plinth, broken by the two doors
    for a, b in (((-X, -3.25), (-X, dw - .9)), ((-X, dw + .9), (-X, 3.25)), ((X, -3.25), (X, de - 1.2)), ((X, de + 1.2), (X, 3.25)),
                 ((-5, zN), (5, zN)), ((-5, zS), (5, zS))):
        drystone(m, a, b, base, .4, cap=False)
    sill = 1.28
    wx = [x - 7.5 for x in L.STALLS_S]
    south = [(x + 5 - .55, x + 5 + .55, sill, 2.2) for x in wx] + [(5 - 3.35 - .4, 5 - 3.35 + .4, sill, 2.1)]
    north = [(x - 7.5 + 5 - .35, x - 7.5 + 5 + .35, 1.75, 2.3) for x in L.STALLS_N]
    flat = lambda u: H
    boards(m, (-5, -3.2), (5, -3.2), base, flat, north, A([.86, .72, .62]))
    boards(m, (-5, 3.2), (5, 3.2), base, flat, south, A([.92, .76, .64]))
    gable = lambda u: H + (3.25 - abs(u - 3.25)) * np.tan(pitch) - .03
    boards(m, (-4.95, -3.25), (-4.95, 3.25), base, gable, [(dw + 3.25 - .88, dw + 3.25 + .88, 0, 2.3), (2.75, 3.75, 3.2, 4.2)], A([.92, .76, .64]))
    boards(m, (4.95, -3.25), (4.95, 3.25), base, gable, [(de + 3.25 - 1.15, de + 3.25 + 1.15, 0, 2.35), (2.75, 3.75, 3.2, 4.2)], A([.86, .72, .62]))
    m.solid += [(A([0, 1.8, z]), A([10, 1.9, .12]), np.eye(3)) for z in (-3.2, 3.2)]
    for x, d, w in ((-4.95, dw, .9), (4.95, de, 1.2)):
        for a, b in ((-3.25, d - w), (d + w, 3.25)):
            m.solid.append((A([x, 1.8, (a + b) / 2]), A([.12, 1.9, b - a]), np.eye(3)))
    # frame: corner posts, plates, trusses
    for x in (-5, 5):
        s = np.sign(x)
        for z in (-3.2, 3.2):
            m.box((x * .995, H / 2, z), (.2, H, .2), "wood", DARK, bevel=.025)
        m.box((x + s * .02, H, 0), (.12, .2, 6.6), "wood", DARK, bevel=.02)
        d, w, h = (dw, .88, 2.3) if x < 0 else (de, 1.15, 2.35)
        for q in (d - w - .07, d + w + .07):
            m.box((x + s * .02, h / 2, q), (.2, h, .15), "wood", DARK, bevel=.02)
        m.box((x + s * .02, h + .09, d), (.22, .18, 2 * w + .5), "wood", DARK, bevel=.02)
        lx = x + s * .05                                # hay loft hatch, half open
        m.box((lx, 3.7, -.5 - .04), (.08, 1.05, .08), "wood", DARK)
        m.box((lx, 3.7, .5 + .04), (.08, 1.05, .08), "wood", DARK)
        m.box((lx, 4.22, 0), (.08, .09, 1.2), "wood", DARK)
        m.box((lx, 3.2, 0), (.16, .08, 1.25), "wood", DARK)
        m.box((lx + s * .02, 3.7, 1.02), (.05, .98, .95), "wood", OAK, bevel=.012)
    for x in (-2.5, 0, 2.5):
        m.box((x, H - .02, 0), (.18, .2, 6.4), "wood", DARK, bevel=.02)
        m.box((x, H + 1.1, 0), (.15, 2.1, .15), "wood", DARK, bevel=.02)
        for z in (-3.1, 3.1):
            m.box((x, H / 2 + .4, z), (.15, H - .8, .13), "wood", DARK, bevel=.02)
    for z in (-3.2, 3.2):
        m.box((0, H - .02, z), (10.1, .2, .2), "wood", DARK, bevel=.02, uvs=.4)
    for x in wx + [-3.35]:                              # window trims and half shutters towards the yard
        w = .55 if x != -3.35 else .4
        P, R = frame_at((x, sill, 3.25), 0)
        h = 2.2 - sill if w > .5 else 2.1 - sill
        for u in (-w, w):
            m.box(P(u, h / 2, 0), (.09, h + .1, .12), "wood", HONEY * .9, R)
        for y in (0, h):
            m.box(P(0, y, .01), (2 * w + .25, .09, .15), "wood", HONEY * .9, R)
        for s in (-1, 1):
            for k in range(3):
                m.box(P(s * (w + .08 + .15 * (k + .5)), h / 2, .05), (.14, h, .03), "wood", OCHRE * .92, R, bevel=.008)
            m.box(P(s * (w + .3), h * .5, .08), (.42, .07, .025), "wood", OCHRE * .7, R, bevel=.006)
    for x in L.STALLS_N:
        P, R = frame_at((x - 7.5, 1.75, -3.25), PI)
        for u in (-.35, .35):
            m.box(P(u, .27, 0), (.07, .62, .1), "wood", HONEY * .8, R)
        for y in (0, .55):
            m.box(P(0, y, 0), (.85, .07, .12), "wood", HONEY * .8, R)
    tile_roof(m, -5, 5, -3.25, 3.25, H + .06, pitch, .5, .45, tint=A([.92, .82, .84]), moss=.1, sag=.1)
    # floor and straw
    for i in range(10):
        for j in range(6):
            q = [(-4.8 + i * .96, .015, -3 + (j + 1)), (-4.8 + (i + 1) * .96, .015, -3 + (j + 1)),
                 (-4.8 + (i + 1) * .96, .015, -3 + j), (-4.8 + i * .96, .015, -3 + j)]
            m.quad(q, "dirt", A([1.02, .95, .82]), uv=[(p[0] * .4, p[2] * .4) for p in q])
    sw, sd = L.STALL
    for row, back, zz in ((L.STALLS_N, -1, -9.375 + 7.5), (L.STALLS_S, 1, -5.625 + 7.5)):
        for x in row:
            x -= 7.5
            straw(m, (x, .03, zz), sw, sd, 26)
            for s in (-1, 1):
                partition(m, x + s * (sw / 2 + .03), zz - back * sd / 2, zz + back * (sd / 2 + .15))
            zt = zz + back * (sd / 2 + .12)             # manger with hay
            m.box((x, .32, zt - back * .16), (sw - .06, .5, .04), "wood", OAK, bevel=.012)
            m.box((x, .3, zt + back * .14), (sw - .06, .55, .04), "wood", OAK, bevel=.012)
            m.box((x, .2, zt), (sw - .06, .04, .3), "wood", DARK, bevel=.008)
            m.box((x, .4, zt), (sw - .1, .18, .24), "wood", STRAW, bevel=.06, wobble=.03, uvs=1.6)
    for c, a in (((-3.95, .24, 2.3), .1), ((-3.05, .24, 2.35), -.06), ((-3.5, .72, 2.33), .03)):
        bale(m, c, a)


def partition(m, x, z0, z1):
    for z in (z0, z1):
        m.box((x, .62, z), (.1, 1.24, .1), "wood", DARK, bevel=.016)
    for y in (.3, .68, 1.06):
        m.box((x, y, (z0 + z1) / 2), (.05, .15, abs(z1 - z0) + .04), "wood", OAK, bevel=.014, wobble=.006)
    m.solid.append((A([x, .6, (z0 + z1) / 2]), A([.1, 1.2, abs(z1 - z0)]), np.eye(3)))


def straw(m, c, w, d, n):
    q = [(c[0] - w / 2, c[1], c[2] + d / 2), (c[0] + w / 2, c[1], c[2] + d / 2), (c[0] + w / 2, c[1], c[2] - d / 2), (c[0] - w / 2, c[1], c[2] - d / 2)]
    m.quad(q, "wood", STRAW * .9, uv=[(p[0] * 1.2, p[2] * 1.2) for p in q])
    for _ in range(n):
        p = A(c) + A([m.rng.uniform(-.5, .5) * w, .02, m.rng.uniform(-.5, .5) * d])
        m.box(p, (m.rng.uniform(.18, .4), .015, .03), "wood", STRAW * 1.05, rot_y(m.rng.uniform(0, 6)) @ rot_z(m.rng.normal(0, .15)), bevel=0)


def bale(m, c, yaw):
    m.box(c, (.88, .46, .46), "wood", STRAW, rot_y(yaw), bevel=.05, wobble=.018, uvs=1.5, solid=True)
    for u in (-.24, .24):
        m.box(A(c) + rot_y(yaw) @ A([u, 0, 0]), (.018, .475, .475), "wood", A([.8, .5, .4]), rot_y(yaw), bevel=0)
    for _ in range(14):
        a = m.rng.uniform(0, 6.28)
        o = rot_y(yaw) @ A([m.rng.uniform(-.44, .44), m.rng.uniform(-.2, .25), m.rng.choice([-.24, .24])])
        m.box(A(c) + o, (.16, .01, .012), "wood", STRAW * 1.15, rot_y(a) @ rot_z(m.rng.normal(0, .5)), bevel=0)


# --- yard ------------------------------------------------------------------------

def yard_wall(m):
    x0, z0, x1, z1 = L.YARD
    h = L.WALL_H
    gx, gz, gw = L.GATE
    ax, az, aw = L.ARCH
    drystone(m, (x0, z0 - .22), (x0, gz - gw / 2 - .2), h)
    drystone(m, (x0, gz + gw / 2 + .2), (x0, z1 + .22), h)
    drystone(m, (x0, z0), (L.BARN[0], z0), h)
    drystone(m, (L.BARN[2], z0), (ax - aw / 2, z0), h)
    drystone(m, (ax + aw / 2, z0), (x1, z0), h)
    drystone(m, (x1, z0 - .22), (x1, z1 + .22), h)
    drystone(m, (x0, z1), (L.HOUSE[0], z1), h)
    drystone(m, (L.HOUSE[2], z1), (x1, z1), h)
    for s in (-1, 1):                                   # gate posts and an open leaf
        m.box((x0, .8, gz + s * (gw / 2 + .1)), (.2, 1.6, .2), "wood", OAK, bevel=.03, solid=True)
        m.box((x0, 1.63, gz + s * (gw / 2 + .1)), (.26, .07, .26), "wood", DARK, bevel=.02)
    zg = gz + gw / 2 + .2
    for y in (.25, .62, 1.0, 1.3):
        m.box((x0 - .36, y, zg + .9), (.05, .13, 1.72), "wood", HONEY, bevel=.014, wobble=.008)
    for z in (.08, .88, 1.68):
        m.box((x0 - .32, .78, zg + z), (.05, 1.25, .12), "wood", HONEY * .85, bevel=.014)
    m.bar((x0 - .3, .25, zg + .1), (x0 - .3, 1.28, zg + 1.65), .04, .11, "wood", HONEY * .85)
    m.solid.append((A([x0 - .34, .7, zg + .9]), A([.12, 1.4, 1.75]), np.eye(3)))
    # stone arch, 2.9 m clear
    spring, R = 1.45, aw / 2
    for s in (-1, 1):
        cx = ax + s * (R + .24)
        y = 0
        while y < spring - .02:
            hh = min(m.rng.uniform(.2, .3), spring - y)
            m.box((cx + m.rng.normal(0, .01), y + hh / 2, az), (.5 * m.rng.uniform(.95, 1.08), hh - .012, .54), "stone", A([1.04, .99, .93]),
                  bevel=.04, wobble=.012, spread=.12, uvs=.8)
            y += hh
        m.solid.append((A([cx, spring / 2, az]), A([.5, spring, .54]), np.eye(3)))
    n = 15
    for k in range(n):
        a = (k + .5) / n * PI
        rr = R + .22
        w = PI * rr / n
        key = 1.15 if k == n // 2 else 1
        m.box((ax - np.cos(a) * rr, spring + np.sin(a) * rr, az), (w * 1.02, .44 * key, .5 * key), "stone", A([1.06, 1.0, .92]),
              rot_z(PI / 2 - a), bevel=.035, wobble=.01, spread=.12, uvs=.8)
    for k in range(95):                                 # climbing roses
        t = m.rng.beta(1.1, 1.5)
        a = t * PI
        if t < .12 or m.rng.random() < .25:
            c = A([ax - R - .24, m.rng.uniform(.1, spring + .3), az])
        else:
            c = A([ax - np.cos(a) * (R + .34), spring + np.sin(a) * (R + .34), az])
        o = m.rng.normal(0, 1, 3) * A([.17, .14, .27])
        q = c + o
        f = A([o[0], .5, o[2]])
        f /= np.linalg.norm(f)
        b = m.rng.uniform(0, 6.28)
        rose = k % 5 < 2
        m.card(q, m.rng.uniform(.38, .6), (np.cos(b), 0, np.sin(b)), (0, 1, 0), 7 if rose else 3, 4 if rose else 2, 2,
               "flowers" if rose else "leaves", f, A([1.45, .8, .92]) if rose else A([.95, 1, .9]))
    # ivy spilling over the wall here and there
    for cx, cz, dx, dz in ((-13, z0, 1, 0), (-2.5, z0, 1, 0), (x1, -3, 0, 1), (x1, 6.5, 0, 1), (-11, z1, 1, 0), (x0, 2.5, 0, 1), (14.6, z1, 1, 0)):
        for _ in range(26):
            u = m.rng.normal(0, .8)
            side = m.rng.choice([-1, 1])
            y = h * (1.05 - abs(m.rng.normal(0, .3)))
            o = side * (.27 if y < h - .05 else m.rng.uniform(0, .2))
            b = m.rng.uniform(0, 6.28)
            nx, nz = dz * side, dx * side
            rt = A([dx * np.cos(b), np.sin(b), dz * np.cos(b)])
            upv = A([-dx * np.sin(b), np.cos(b), -dz * np.sin(b)]) + A([nx, 0, nz]) * .2
            m.card((cx + dx * u + nx * o, y, cz + dz * u + nz * o), m.rng.uniform(.3, .5), rt, upv, 3, 2, 2, "leaves", (nx * .6, .75, nz * .6), A([.9, .97, .88]))


def platform(m):
    x0, x1, zc, w = L.PLATFORM
    mid = (x0 + x1) / 2
    ln, h = x1 - x0, .45
    n = int(ln / .165)
    for k in range(n):
        m.box((-ln / 2 + (k + .5) * ln / n, h - .025, m.rng.normal(0, .006)), (ln / n - .01, .05, w), "wood", OAK * 1.05,
              rot_y(m.rng.normal(0, .004)), bevel=.01, spread=.14)
    for z in (-w / 2 + .06, w / 2 - .06):
        m.box((0, h - .12, z), (ln, .15, .09), "wood", DARK, bevel=.018, uvs=.4)
        for x in np.arange(-ln / 2 + .08, ln / 2 + .1, 1.23):
            m.box((x, h / 2 - .08, z), (.13, h - .12, .11), "wood", DARK, bevel=.018)
            m.box((x, .03, z), (.24, .09, .22), "stone", 1.0, bevel=.025, wobble=.01)
    m.box((0, .15, 0), (ln - .1, .26, w - .3), "wood", A([.25, .22, .25]), bevel=0, spread=0)
    m.solid.append((A([0, h / 2, 0]), A([ln, h, w]), np.eye(3)))
    a = np.arctan2(h, L.RAMP)
    sl = np.hypot(h, L.RAMP)
    for s in (-1, 1):
        c = A([s * (ln / 2 + L.RAMP / 2), h / 2, 0])
        R = rot_z(-s * a)
        k = int(sl / .165)
        for i in range(k):
            m.box(c + R @ A([-sl / 2 + (i + .5) * sl / k, -.022, 0]), (sl / k - .01, .045, w), "wood", OAK, R, bevel=.01, spread=.14)
        for i in range(1, 6):
            m.box(c + R @ A([-sl / 2 + i * sl / 6, .02, 0]), (.05, .035, w * .86), "wood", DARK * 1.2, R, bevel=.01)
        for z in (-w / 2 + .05, w / 2 - .05):
            m.box(c + R @ A([0, -.1, z]), (sl - .15, .12, .08), "wood", DARK, R, bevel=.014)
        m.solid.append((c + R @ A([0, -.05, 0]), A([sl, .1, w]), R))
    # rail on the far (north) side, posts mark the four slots
    zr = -w / 2 - .02
    for x in np.arange(-ln / 2, ln / 2 + .1, 2.5):
        m.box((x, .85, zr), (.13, 1.7, .13), "wood", OAK * .92, bevel=.022)
        m.box((x, 1.72, zr), (.17, .05, .17), "wood", DARK, bevel=.015)
    for i in range(4):
        x = -ln / 2 + 2.5 * i + 1.25
        for y in (.85, 1.2, 1.55):
            m.box((x, y + m.rng.normal(0, .01), zr + .02), (2.48, .1, .05), "wood", OAK, rot_z(m.rng.normal(0, .004)), bevel=.016, wobble=.006)
        m.box((x - 1.05, 1.36, zr + .07), (.34, .24, .03), "wood", HONEY * 1.1, bevel=.012)       # slot board with tally marks
        for q in range(i + 1):
            m.box((x - 1.05 + (q - i / 2) * .06, 1.36, zr + .09), (.018, .13, .012), "plaster", 1.0, bevel=0)
    m.solid.append((A([0, 1.1, zr]), A([ln, 1.4, .1]), np.eye(3)))


def flagstones(m):
    lines = [[(-.7, 7.9), (-2.6, 8.0), (-5.6, 8.2)], [(-.9, 7.2), (-1.3, 3), (-.2, -1.5), (1.2, -4.6)], [(-6.2, 8.4), (-7.4, 3.0), (-8.5, -4.8)]]
    for ln in lines:
        for p in smooth_line(ln, .56):
            for k in range(2 if m.rng.random() < .35 else 1):
                q = p + m.rng.normal(0, .1, 2) + (k * m.rng.choice([-.42, .42]), 0)
                s = m.rng.uniform(.3, .5) * (1 if k == 0 else .7)
                slab(m, q, s * .62)


def slab(m, at, r):
    n = int(m.rng.integers(5, 8))
    a = (np.arange(n) + m.rng.uniform(-.28, .28, n)) / n * 2 * PI
    rr = r * m.rng.uniform(.82, 1.15, n)
    ring = np.stack([np.cos(a) * rr * 1.15, np.zeros(n), -np.sin(a) * rr], 1) @ rot_y(m.rng.uniform(0, 6.28)).T
    c = A([at[0], 0, at[1]])
    col = A([1.05, 1.0, .93]) * m.tint(.1)
    uv = ring[:, [0, 2]] * .9 + m.rng.random(2) * 5
    top = ring * (1 - .035 / r) + c + [0, .022, 0]
    m.add(top, [tuple(range(n))], uv, col, "stone", np.tile([0, 1., 0], (n, 1)))
    out = ring / np.linalg.norm(ring, axis=1, keepdims=True)
    side = [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    m.add(np.vstack([top, ring + c - [0, .02, 0]]), side, np.vstack([uv, uv * 1.1]),
          np.vstack([np.tile(col * 1.25, (n, 1)), np.tile(col * .6, (n, 1))]), "stone", np.vstack([out + [0, .8, 0], out]))


def bed(m, sx, sz, tall=True):
    q = [(-sx / 2, .1, sz / 2), (sx / 2, .1, sz / 2), (sx / 2, .1, -sz / 2), (-sx / 2, .1, -sz / 2)]
    m.quad(q, "dirt", A([.55, .45, .42]), uv=[(p[0] * .6, p[2] * .6) for p in q])
    for (ax, az), (bx, bz) in (((-1, -1), (1, -1)), ((-1, 1), (1, 1)), ((-1, -1), (-1, 1)), ((1, -1), (1, 1))):
        p0, p1 = A([ax * sx, az * sz]) / 2, A([bx * sx, bz * sz]) / 2
        ln = np.hypot(*(p1 - p0))
        k = max(2, int(ln / .27))
        yaw = np.arctan2(-(p1 - p0)[1], (p1 - p0)[0])
        for i in range(k):
            c = p0 + (p1 - p0) * (i + .5) / k
            m.box((c[0], .08, c[1]), (ln / k - .015, m.rng.uniform(.16, .23), .16), "stone", 1.0, rot_y(yaw + m.rng.normal(0, .08)),
                  bevel=.04, wobble=.014, spread=.13)
    kinds = [A([.62, .82, 1.5]), A([1.45, .72, .95]), A([1.3, 1.25, 1.2]), A([.95, .72, 1.45]), A([1.5, .5, .4])]
    n = int(sx * sz * 7.5)
    for i in range(n):
        x, z = (m.rng.random(2) - .5) * A([sx - .35, sz - .35])
        hue = int(np.clip((np.sin(x * 1.25 + 1) + np.sin(x * .55 + z)) * 1.2 + 2 + m.rng.normal(0, .35), 0, 4))
        if tall and m.rng.random() < .35:
            cell, h, tint = int(m.rng.choice([2, 5, 2])), m.rng.uniform(.75, 1.05), A([1., 1., 1.]) * m.rng.uniform(.9, 1.1)
        elif m.rng.random() < .3:
            cell, h, tint = int(m.rng.choice([0, 1, 3, 4])), m.rng.uniform(.4, .55), A([1., 1., 1.])
        else:
            cell, h, tint = 7, m.rng.uniform(.5, .78), kinds[hue]
        b = m.rng.uniform(0, PI)
        for q in range(3):
            a = b + q * PI / 3
            m.card((x, .06 + h * .46, z), h, (np.cos(a), 0, np.sin(a)), (0, 1, 0), cell, 4, 2, "flowers",
                   A([[x * .02, .6, z * .1 - .1]] * 2 + [[x * .02, 1, z * .1]] * 2), tint * A([.96, .96, 1]))


# --- props -------------------------------------------------------------------------

def stool(m):
    m.tube([(0, .36, 0), (0, .42, 0)], [.175, .18], "wood", HONEY, seg=16, cap0=True, cap1=True, uvs=1.2)
    for k in range(3):
        a = k * 2 * PI / 3 + .4
        d = A([np.cos(a), 0, np.sin(a)])
        m.tube([d * .19, d * .1 + [0, .38, 0]], [.02, .026], "wood", OAK, seg=8, cap0=True)


def bucket(m):
    r0, r1, h = .125, .165, .3
    m.tube([(0, 0, 0), (0, h * .08, 0), (0, h, 0)], [r0, r0 * 1.02, r1], "metal", 1.0, seg=18, cap0=True)
    m.tube([(0, h, 0), (0, .02, 0)], [r1 * .97, r0 * .95], "metal", A([.6, .63, .7]), seg=18)
    m.tube([(0, .021, 0), (0, .022, 0)], [r0 * .95, r0 * .95], "metal", .5, seg=18, cap1=True)
    m.tube([(0, h - .01, 0), (0, h + .012, 0)], [r1 * 1.05, r1 * 1.05], "metal", 1.2, seg=18, cap1=False)
    a = np.linspace(0, PI, 9)
    m.tube([(np.cos(t) * r1 * 1.05, h + np.sin(t) * .05 - .02, np.sin(t) * .17) for t in a], .006, "metal", .7, seg=5)


def tray(m):
    for x in (-.48, .48):
        for z in (-.18, .18):
            m.box((x, .2, z), (.06, .4, .06), "wood", DARK, bevel=.01)
    m.box((0, .4, 0), (1.12, .03, .5), "metal", 1.0, bevel=.006)
    for z in (-.24, .24):
        m.box((0, .47, z), (1.12, .14, .025), "metal", 1.05, bevel=.006)
    for x in (-.55, .55):
        m.box((x, .47, 0), (.025, .14, .5), "metal", 1.05, bevel=.006)
    m.box((0, .15, 0), (1.0, .05, .05), "wood", OAK, bevel=.01)
    m.solid.append((A([0, .27, 0]), A([1.12, .54, .5]), np.eye(3)))


def tank(m):
    r = L.TANK[2]
    prof = [(.32, r * .55), (.38, r * .9), (.46, r * .985), (.5, r), (.9, r), (1.3, r), (1.42, r * .97), (1.52, r * .86), (1.6, r * .62), (1.64, r * .3)]
    m.tube([(0, y, 0) for y, _ in prof], [q for _, q in prof], "metal", A([1.05, 1.05, 1.02]), seg=32, cap0=True, cap1=True, uvs=.8)
    for y in (.56, 1.28):
        m.tube([(0, y - .03, 0), (0, y + .03, 0)], r * 1.015, "metal", A([.78, .82, .9]), seg=32)
    for k in range(4):
        a = k * PI / 2 + PI / 4
        d = A([np.cos(a), 0, np.sin(a)]) * r * .72
        m.tube([d, d + [0, .45, 0]], .05, "metal", .75, seg=8, cap0=True)
        m.tube([d, d + [0, .02, 0]], .1, "metal", .6, seg=10, cap1=True)
    m.tube([(0, 1.6, 0), (0, 1.74, 0)], .26, "metal", .95, seg=20)
    m.tube([(0, 1.74, 0), (0, 1.79, 0), (0, 1.81, 0)], [.3, .3, .2], "metal", 1.2, seg=20, cap0=True, cap1=True)
    a = np.linspace(0, PI, 7)
    m.tube([(np.cos(t) * .09, 1.81 + np.sin(t) * .06, 0) for t in a], .012, "metal", .6, seg=6)
    f = A([.64, 0, -.77])                               # tap and gauge face the yard
    s = A([.77, 0, .64])
    m.tube([f * r * .97 + [0, .6, 0], f * (r + .16) + [0, .6, 0], f * (r + .2) + [0, .5, 0]], .035, "metal", .8, seg=8, cap1=True)
    m.box(f * (r + .1) + [0, .68, 0], (.16, .025, .03), "tile", A([1.1, .7, .7]), rot_y(np.arctan2(-s[2], s[0])))
    m.tube([f * (r - .02) + [0, 1.08, 0], f * (r + .04) + [0, 1.08, 0]], .09, "metal", .7, seg=16, cap1=True)
    m.tube([f * (r + .03) + [0, 1.08, 0], f * (r + .045) + [0, 1.08, 0]], .072, "plaster", 1.0, seg=16, cap1=True)
    yaw = np.arctan2(-s[2], s[0])                       # step for lifting the bucket to the hatch
    for k, h in ((.62, .2), (.34, .4)):
        c = f * (r + k)
        c = c - s * .55
        m.box(c + [0, h - .025, 0], (.62, .05, .29), "wood", OAK, rot_y(yaw), bevel=.012)
        for q in (-.27, .27):
            m.box(c + s * q + [0, h / 2 - .02, 0], (.05, h - .04, .26), "wood", DARK, rot_y(yaw), bevel=.01)
    m.solid += [(A([0, .85, 0]), A([r * 1.42, 1.7, r * 1.42]), rot_y(k)) for k in (0, PI / 4)]


def pump(m):
    m.box((0, .07, 0), (1.25, .16, .52), "stone", A([1.05, 1.0, .95]), bevel=.035, wobble=.01, solid=True, cuts=2)
    x = -.12
    m.tube([(x, .14, 0), (x, .2, 0), (x, .22, 0), (x, .86, 0), (x, .9, 0), (x, 1.18, 0), (x, 1.24, 0), (x, 1.3, 0)],
           [.13, .13, .075, .068, .1, .1, .12, .05], "metal", A([.42, .62, .56]), seg=16, cap1=True)
    m.tube([(x, 1.28, 0), (x, 1.42, 0)], .016, "metal", .8, seg=8, cap1=True)
    m.tube([(x + .06, 1.02, 0), (x + .3, 1.02, 0), (x + .4, .97, 0), (x + .42, .88, 0)], [.045, .04, .038, .042], "metal", A([.42, .62, .56]), seg=10, cap1=True)
    m.tube([(x + .1, 1.38, 0), (x, 1.41, 0), (x - .28, 1.32, 0), (x - .5, .98, 0), (x - .53, .82, 0)], [.018, .022, .02, .018, .024], "metal", A([.46, .66, .6]), seg=8, cap1=True)
    m.solid.append((A([x, .7, 0]), A([.25, 1.4, .25]), np.eye(3)))
    q = [(.1, .155, .17), (.5, .155, .17), (.5, .155, -.17), (.1, .155, -.17)]
    m.quad(q, "glass", A([.6, .85, .95]))


def trough(m):
    L_, W = L.TROUGH[2], L.TROUGH[3]
    for z in (-W / 2 + .045, W / 2 - .045):
        for y in (.17, .39):
            m.box((0, y, z), (L_, .21, .08), "wood", OAK, bevel=.02, wobble=.006)
    for x in (-L_ / 2 + .1, L_ / 2 - .1):
        m.box((x, .28, 0), (.08, .42, W - .1), "wood", OAK, bevel=.02)
        m.box((x * 1.02, .25, 0), (.09, .56, W + .06), "wood", DARK, bevel=.02) if False else None
        for z in (-W / 2 - .01, W / 2 + .01):
            m.box((x * .92, .26, z), (.09, .56, .05), "wood", DARK, bevel=.014)
    m.box((0, .1, 0), (L_ - .1, .06, W - .1), "wood", DARK, bevel=.01)
    n = 6
    for i in range(n):
        q = [(-L_ / 2 + .13 + i * (L_ - .26) / n, .42, W / 2 - .09), (-L_ / 2 + .13 + (i + 1) * (L_ - .26) / n, .42, W / 2 - .09),
             (-L_ / 2 + .13 + (i + 1) * (L_ - .26) / n, .42, -W / 2 + .09), (-L_ / 2 + .13 + i * (L_ - .26) / n, .42, -W / 2 + .09)]
        m.quad(q, "glass", A([.72, 1.0, 1.12]), uv=[(p[0] * .8, p[2] * .8) for p in q])
    m.solid.append((A([0, .27, 0]), A([L_, .54, W]), np.eye(3)))


def bench(m):
    w, d = L.BENCH[2], L.BENCH[3]
    for z in (-.17, 0, .17):
        m.box((0, .45, z - .03), (w, .045, .15), "wood", HONEY, bevel=.014, wobble=.004)
    for y in (.66, .86):
        m.box((0, y, d / 2 - .03 + (y - .6) * .12), (w, .13, .035), "wood", HONEY, rot_x(.12), bevel=.012, wobble=.004)
    for x in (-w / 2 + .16, w / 2 - .16):
        m.bar((x, 0, d / 2 - .06), (x, .95, d / 2 + .05), .07, .07, "wood", DARK)
        m.box((x, .21, -d / 2 + .07), (.07, .43, .07), "wood", DARK, bevel=.012)
        m.box((x, .4, -.02), (.06, .06, d - .12), "wood", DARK, bevel=.01)
    m.solid.append((A([0, .24, 0]), A([w, .48, d]), np.eye(3)))
    m.solid.append((A([0, .7, d / 2]), A([w, .5, .08]), np.eye(3)))


def milk_can(m):
    p = [(0, .17), (.03, .18), (.42, .18), (.52, .11), (.6, .1), (.62, .125), (.66, .125), (.68, .1)]
    m.tube([(0, y, 0) for y, _ in p], [r for _, r in p], "metal", A([1.05, 1.05, 1.0]), seg=18, cap0=True, cap1=True, uvs=1.2)
    for s in (-1, 1):
        m.tube([(s * .1, .58, 0), (s * .19, .56, 0), (s * .2, .46, 0), (s * .15, .44, 0)], .011, "metal", .7, seg=6)
    m.solid.append((A([0, .33, 0]), A([.32, .66, .32]), np.eye(3)))


def barrel(m):
    r = .29
    for k in range(14):
        a = k / 14 * 2 * PI
        ys = np.linspace(0, .85, 6)
        rr = r * (1 + .13 * np.sin(ys / .85 * PI))
        c = A([np.cos(a), 0, np.sin(a)])
        t = A([-np.sin(a), 0, np.cos(a)])
        w = 2 * PI / 14 * .49
        V, N, UV, C = [], [], [], []
        tint = OAK * m.tint(.12)
        off = m.rng.random(2) * 5
        for y, q in zip(ys, rr):
            for s in (-1, 1):
                V.append(c * q + t * s * w * q + [0, y, 0])
                N.append(c)
                UV.append((y * .8 + off[0], s * .05 + off[1]))
                C.append(tint)
        m.add(V, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(5)], UV, C, "wood", N)
    m.tube([(0, .02, 0), (0, .84, 0)], [r * .97, r * .97], "wood", DARK * .5, seg=14)
    m.tube([(0, .76, 0), (0, .765, 0)], r, "glass", A([.6, .85, .95]), seg=14, cap1=True)
    for y, k in ((.1, 1.05), (.28, 1.115), (.57, 1.115), (.75, 1.05)):
        m.tube([(0, y - .022, 0), (0, y + .022, 0)], r * k + .008, "metal", A([.5, .5, .55]), seg=20)
    m.solid.append((A([0, .42, 0]), A([.56, .85, .56]), np.eye(3)))


def firewood(m):
    r = .075
    for row in range(8):
        for k in range(14 - row % 2):
            x = -1.0 + k * .152 + (row % 2) * .076
            y = r + row * .132
            ln = m.rng.uniform(.42, .5)
            q = r * m.rng.uniform(.88, 1.05)
            z = m.rng.normal(0, .015)
            m.tube([(x, y, z - ln / 2), (x, y, z + ln / 2)], q, "bark", A([1.05, 1, .95]), seg=7, rough=.05)
            for s in (-1, 1):
                ring = [(x + np.cos(a) * q, y + np.sin(a) * q, z + s * ln / 2) for a in np.arange(7) / 7 * 2 * PI]
                m.add(ring, [tuple(range(7)) if s > 0 else tuple(range(7))[::-1]], [(p[0] * 2, p[1] * 2) for p in ring],
                      HONEY * m.tint(.12), "wood", [(0, 0, s)] * 7)
    for x in (-1.14, 1.14):
        m.box((x, .62, 0), (.07, 1.24, .07), "wood", DARK, bevel=.012)
    m.solid.append((A([0, .55, 0]), A([2.3, 1.1, .5]), np.eye(3)))


def hay_bales(m):
    for c, a in (((0, .24, 0), .12), ((.98, .24, .06), -.05), ((.45, .72, .02), .05)):
        bale(m, c, a)


# --- vegetation -----------------------------------------------------------------------

def limb(m, p0, p1, r0, r1, bend, seg=7, n=5):
    t = np.linspace(0, 1, n)[:, None]
    p0, p1 = A(p0, float), A(p1, float)
    pts = p0 + (p1 - p0) * t + A(bend) * np.sin(t * PI)
    m.tube(pts, r0 + (r1 - r0) * t[:, 0], "bark", A([1.0, .96, .95]), seg=seg, uvs=.7, rough=.06)
    return pts


def tree(m, crown_r, crown_h, base_y, trunk_r, clumps, per, size, cell, tint, lean=.15, solid=True):
    """Crown = shell of foliage lumps over an ellipsoid; every main lump gets a branch."""
    rng = m.rng
    cy = base_y + crown_h * .5
    crown = A([rng.normal(0, lean), cy, rng.normal(0, lean)])
    fork = A([crown[0] * .5, base_y * .82, crown[2] * .5])
    limb(m, (0, -.25, 0), fork, trunk_r * 1.15, trunk_r * .72, rng.normal(0, .08, 3), 10, 6)
    for k in range(5):                                  # root flare
        a = k * 2 * PI / 5 + rng.normal(0, .2)
        d = A([np.cos(a), 0, np.sin(a)])
        limb(m, d * trunk_r * 2.1 + [0, -.12, 0], d * trunk_r * .45 + [0, trunk_r * 2.2, 0], trunk_r * .3, trunk_r * .42, -d * trunk_r * .25, 6, 4)
    boughs = []
    for k in range(5):
        a = k * 2 * PI / 5 + rng.normal(0, .25)
        d = A([np.cos(a) * .52, rng.uniform(-.12, .3), np.sin(a) * .52]) if k else A([.08, .45, .05])
        end = crown + d * A([crown_r, crown_h * .5, crown_r])
        limb(m, fork, end, trunk_r * .6, trunk_r * .26, A([0, -.1 * crown_r, 0]) + rng.normal(0, .05 * crown_r, 3), 8, 6)
        boughs.append(end)
    boughs = A(boughs)
    for i in range(clumps):
        g = (i + .5) / clumps
        ph, th = np.arccos(1 - 1.72 * g), PI * (1 + 5 ** .5) * i + rng.normal(0, .25)
        d = A([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)])
        rr = rng.uniform(.55, .98) * (1 - .22 * max(0, -d[1]) - .12 * max(0, d[1]))
        c = crown + d * A([crown_r, crown_h * .5, crown_r]) * rr
        lump = crown_r * rng.uniform(.26, .44)
        warm = rng.random()
        t = tint * (A([1.06, 1.03, .85]) * warm + A([.9, .97, 1.05]) * (1 - warm))
        leaves_clump(m, c, lump, per, cell, size * rng.uniform(.85, 1.15), crown - A([0, crown_h * .22, 0]), t)
        if i % 2 == 0:
            near = boughs[np.argmin(np.linalg.norm(boughs - c, axis=1))]
            limb(m, near, c, trunk_r * .24, trunk_r * .05, A([0, rng.uniform(-.05, .15) * crown_r, 0]), 5, 4)
    for i in range(clumps * 3):                         # loose sprays break up the silhouette
        d = rng.normal(0, 1, 3)
        d[1] = d[1] * .8 + .15
        d /= np.linalg.norm(d)
        c = crown + d * A([crown_r, crown_h * .5, crown_r]) * rng.uniform(.92, 1.16)
        leaves_clump(m, c, size * .3, 1, cell, size * rng.uniform(.5, .75), crown - A([0, crown_h * .2, 0]), tint * rng.uniform(.92, 1.12))
    for i in range(clumps // 4):                        # dark core
        d = rng.normal(0, .35, 3)
        leaves_clump(m, crown + d * A([crown_r, crown_h * .5, crown_r]), crown_r * .4, per // 2, cell, size * 1.2, crown - A([0, 5, 0]), tint * A([.5, .56, .62]))
    if solid:
        m.solid.append((A([0, base_y / 2, 0]), A([trunk_r * 1.8, base_y, trunk_r * 1.8]), rot_y(.4)))
    return crown


def apples(m, crown, r, h, n):
    for _ in range(n):
        d = m.rng.normal(0, 1, 3)
        d /= np.linalg.norm(d)
        d[1] = d[1] * .7 - .1
        c = crown + d * A([r, h / 2, r]) * m.rng.uniform(.88, 1.04)
        ball(m, c, .045, "tile", A([1.15, .5, .42]) if m.rng.random() < .75 else A([1.3, 1.2, .55]), 7, 4)


def apple_a(m):
    c = tree(m, 2.0, 2.7, 1.55, .13, 24, 9, 1.0, 0, A([1., 1., 1.]))
    apples(m, c, 2.0, 2.7, 42)


def apple_b(m):
    c = tree(m, 1.9, 2.4, 1.45, .12, 22, 9, .98, 0, A([1.02, .99, .92]), lean=.3)
    apples(m, c, 1.9, 2.4, 30)


def apple_big(m):
    c = tree(m, 2.65, 3.5, 2.05, .2, 38, 10, 1.15, 0, A([1., 1., .98]), lean=.2)
    apples(m, c, 2.65, 3.5, 70)


def oak(m):
    tree(m, 4.9, 7.0, 3.6, .42, 64, 12, 1.9, 1, A([1., 1., 1.]), lean=.4)


def birch(m):
    tree(m, 2.6, 6.2, 2.6, .17, 36, 9, 1.35, 1, A([1.12, 1.1, .82]), lean=.3)


def tree_far(m):
    m.tube([(0, -.6, 0), (0, 3.2, 0)], [.3, .2], "bark", .8, seg=5)
    crown = A([0, 5.0, 0])
    for i in range(9):
        g = (i + .5) / 9
        ph, th = np.arccos(1 - 1.6 * g), 2.4 * i
        d = A([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)])
        leaves_clump(m, crown + d * A([2.4, 2.5, 2.4]), 1.4, 3, 1, 3.3, crown - A([0, 1.2, 0]), A([1., 1., .98]))


def conifer_parts(m, H, R, tiers, per, tr):
    m.tube([(0, -.6, 0), (0, H * .5, 0), (0, H * .96, 0)], [tr, tr * .6, .02], "bark", .85, seg=6)
    for i in range(tiers):
        t = i / (tiers - 1)
        y = H * (.16 + .78 * t)
        ln = R * (1 - t) ** .85 + .25
        for k in range(per if t < .8 else max(3, per - 2)):
            a = k / per * 2 * PI + i * 2.4 + m.rng.normal(0, .12)
            drop = 1.05 + m.rng.normal(0, .1)
            out = A([np.cos(a), -drop, np.sin(a)])
            out /= np.linalg.norm(out)
            side = A([-np.sin(a), 0, np.cos(a)])
            lo, hi = A([np.cos(a), .15, np.sin(a)]), A([np.cos(a) * .6, .9, np.sin(a) * .6])
            tint = A([1., 1., 1.]) * (.8 + .3 * t) * (1 + m.rng.normal(0, .07))
            size_ = ln * 1.25
            m.card(A([0, y, 0]) + out * size_ * .5, (size_, size_ * 1.15), out, side, 2, 2, 2, "leaves",
                   A([hi, lo, lo, hi]), A([tint * .55, tint * 1.12, tint * 1.12, tint * .55]))
    for a in (0, PI / 2):
        m.card((0, H * .955, 0), (H * .16, H * .055), (0, 1, 0), (np.cos(a), 0, np.sin(a)), 2, 2, 2, "leaves", (0, 1, 0), 1.1)


def conifer(m):
    conifer_parts(m, 9.5, 2.3, 13, 8, .2)
    m.solid.append((A([0, 1.5, 0]), A([.4, 3, .4]), np.eye(3)))


def conifer_far(m):
    conifer_parts(m, 9.5, 2.5, 7, 5, .22)


def bush(m):
    for k in range(8):
        a = k * 2.4
        r = .55 * np.sqrt(k / 8)
        c = A([np.cos(a) * r, .42 + .22 * (1 - r), np.sin(a) * r])
        leaves_clump(m, c, .42, 8, 3, .62, (0, -.15, 0), A([1., 1., .95]))
        if k % 3 == 0:
            leaves_clump(m, c + [0, .12, 0], .42, 3, 7, .5, (0, -.2, 0), A([1.3, 1.22, 1.15]), "flowers", 4, 2)


def rock(m, squash, seed):
    import bmesh
    from mathutils import Vector, noise as mn
    b = bmesh.new()
    bmesh.ops.create_icosphere(b, subdivisions=3, radius=1)
    planes = m.rng.normal(0, 1, (15, 3))
    planes /= np.linalg.norm(planes, axis=1, keepdims=True)
    planes[:, 1] = np.abs(planes[:, 1])
    cut = m.rng.uniform(.62, .9, 15)
    V = A([v.co for v in b.verts])
    for p, c in zip(planes, cut):                       # chisel flat facets
        over = V @ p - c
        V -= np.outer(np.maximum(over, 0) * .93, p)
    V *= A([.95, squash, .75])
    V += A([mn.noise_vector(Vector(v * 2.2) + Vector((seed, 0, 0))) for v in V]) * .05
    F = [tuple(v.index for v in f.verts) for f in b.faces]
    P = V[A(F)]
    fn = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    if (fn * P.mean(1)).sum() < 0:
        F, fn = [f[::-1] for f in F], -fn
    fn /= np.linalg.norm(fn, axis=1, keepdims=True)
    for f, n in zip(F, fn):                             # flat shaded, moss on top
        q = V[list(f)]
        ax = np.argmax(np.abs(n))
        uv = np.delete(q, ax, 1) * .6
        top = np.clip((n[1] - .55) * 2.5, 0, 1) * m.rng.uniform(.4, 1)
        col = A([1.02, .98, .95]) * (.72 + .38 * max(0, n[1] + .25)) * (1 - top) + A([.78, .95, .5]) * top
        m.add(q, [(0, 1, 2)], uv, col * m.tint(.05), "stone", np.tile(n, (3, 1)))
    m.solid.append((A([0, squash * .3, 0]), A([1.4, squash * .9, 1.1]), np.eye(3)))


def rock_a(m):
    rock(m, .62, 3)


def rock_b(m):
    rock(m, .85, 11)


def fence(m):
    """Crooked field fence along the milk road, in world coordinates on the terrain."""
    line = smooth_line(L.ROAD, .25)
    d = np.gradient(line, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    side = np.stack([-d[:, 1], d[:, 0]], 1)
    for off, ok in ((-2.9, lambda p: 16 < p[1] < 150), (2.9, lambda p: -175 < p[0] < -64), (-2.9, lambda p: -140 < p[0] < -74)):
        run = [p for p in (line + side * off) if ok(p)]
        pts, last = [], None
        for p in run:
            if last is None or np.hypot(*(p - last)) > 2.35:
                pts.append(p + m.rng.normal(0, .06, 2))
                last = p
        prev = None
        for p in pts:
            y = float(height(p[0], p[1]))
            lean = m.rng.normal(0, .035, 2)
            top = A([p[0] + lean[0], y + m.rng.uniform(1.12, 1.24), p[1] + lean[1]])
            m.bar((p[0], y - .3, p[1]), top, .15, .15, "wood", A([.84, .78, .8]), bevel=.03, wobble=.012)
            m.solid.append((A([p[0], y + .5, p[1]]), A([.16, 1.2, .16]), np.eye(3)))
            if prev is not None:
                for h in (.42, .84):
                    a = A([prev[0], prev[2] + h + m.rng.normal(0, .035), prev[1]])
                    b = A([p[0], y + h + m.rng.normal(0, .035), p[1]])
                    e = (b - a) / np.linalg.norm(b - a) * .1
                    m.bar(a - e, b + e, .055, .12, "wood", A([.92, .85, .84]), bevel=.018, wobble=.014)
                c = A([(prev[0] + p[0]) / 2, (prev[2] + y) / 2 + .6, (prev[1] + p[1]) / 2])
                v = p - A(prev[:2])
                m.solid.append((c, A([np.hypot(*v), 1.2, .1]), rot_y(np.arctan2(-v[1], v[0]))))
            prev = (p[0], p[1], y)


def cottage_far(m):
    """Low-poly farmstead for the hills."""
    for cx, cz, w, d, h, yaw, tint, wood in ((0, 0, 9, 5.5, 3, 0, WHITE, False), (9.5, 3.5, 8, 5.5, 2.8, .5, OAK, True)):
        R = rot_y(yaw)
        T = lambda p: R @ A(p, float) + A([cx, 0, cz])
        m.box(T((0, h / 2 - 1, 0)), (w, h + 2, d), "wood" if wood else "plaster", tint, R, bevel=0, spread=0)
        rh = d * .48
        for s in (-1, 1):
            q = [(-w / 2 - .4, h - .4, s * (d / 2 + .45)), (w / 2 + .4, h - .4, s * (d / 2 + .45)), (w / 2 + .4, h + rh, 0), (-w / 2 - .4, h + rh, 0)]
            q = [T(p) for p in (q if s > 0 else q[::-1])]
            m.quad(q, "tile", A([1.1, 1., .95]), uv=((0, 0), (3, 0), (3, 1.5), (0, 1.5)))
            q = [(s * w / 2, h, -s * d / 2), (s * w / 2, h, s * d / 2), (s * w / 2, h + rh, 0), (s * w / 2, h + rh, 0)]
            m.quad([T(p) for p in q[::-1]], "wood" if wood else "plaster", tint, normal=R @ A([s, 0, 0]))
        for x in (-w * .28, w * .02, w * .3):
            for s in (-1, 1):
                m.box(T((x, h * .55, s * d / 2)), (.95, 1.1, .1), "wood", A([.35, .33, .4]), R, bevel=0)
    m.box((2.2, 6.0, -.5), (.75, 1.8, .75), "tile", A([.85, .7, .7]), bevel=0)


def shingle_beds(sx, sz):
    return lambda m: bed(m, sx, sz)


def size(r):
    return r[2] - r[0], r[3] - r[1]


# name: (builder, seed, bake occlusion with a ground plane)
MODELS = {
    "house": (house, 1, True), "barn": (barn, 2, True), "yard_wall": (yard_wall, 3, True), "platform": (platform, 4, True),
    "flagstones": (flagstones, 5, False), "bed_main": (shingle_beds(*size(L.BED_MAIN)), 6, False),
    "bed_n": (shingle_beds(*size(L.BED_N)), 7, False), "bed_s": (shingle_beds(*size(L.BED_S)), 8, False),
    "stool": (stool, 9, True), "bucket": (bucket, 10, True), "tray": (tray, 11, True), "tank": (tank, 12, True), "pump": (pump, 13, True),
    "trough": (trough, 14, True), "bench": (bench, 15, True), "milk_can": (milk_can, 16, True), "barrel": (barrel, 17, True),
    "firewood": (firewood, 18, True), "hay_bales": (hay_bales, 19, True),
    "apple_a": (apple_a, 20, None), "apple_b": (apple_b, 21, None), "apple_big": (apple_big, 22, None), "oak": (oak, 23, None),
    "birch": (birch, 24, None), "tree_far": (tree_far, 25, None), "conifer": (conifer, 26, None), "conifer_far": (conifer_far, 27, None),
    "bush": (bush, 28, None), "rock_a": (rock_a, 29, None), "rock_b": (rock_b, 30, None), "fence": (fence, 31, None),
    "cottage_far": (cottage_far, 32, None),
}

if __name__ == "__main__":
    import time
    import bpy
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in want or MODELS:
        fn, seed, ao = MODELS[name]
        t = time.time()
        bpy.ops.wm.read_factory_settings(use_empty=True)
        m = Mesh(seed)
        fn(m)
        if ao is not None:
            m.bake_ao(floor=ao)
        tris = m.build(name)
        export(OUT / f"{name}.glb")
        print(f"MODEL {name}: {tris} tris, {time.time() - t:.1f}s", flush=True)
