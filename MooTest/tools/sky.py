"""Paints the cloud panorama (azimuth 0..360, elevation 0..90 deg) and the shared stroke-noise texture.

Clouds are piles of shaded spheres; the shaded image is then repainted with brush strokes that follow the forms.
Run: Blender -b --python tools/sky.py
"""
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).parent))
from layout import SUN_AZIMUTH, SUN_ELEVATION
from painter import Brushes, fbm, paint, ramp, rgb, save_png

OUT = Path(__file__).parent.parent / "assets/textures"
W, H = 8192, 2048
PPD = W / 360                                           # pixels per degree, both axes
rng = np.random.default_rng(12)


def puffs(az, base, width, height):
    """One cumulus as spheres in degrees: rows of (x, y, z, r, mass x, mass y, mass r), y up from the base."""
    out = []
    n = int(4 + width / 8)
    peak = rng.uniform(-.45, .45)
    for i in range(n):                                  # main masses, tallest near an off-centre peak
        u = (i + .5) / n * 2 - 1 + rng.normal(0, .1)
        env = np.clip(1 - abs(u - peak) ** 1.5, .2, 1) * rng.uniform(.6, 1.1)
        r = min(width / n * rng.uniform(.7, 1.0), height * .45)
        y = r * .4
        while y < env * height:
            k = r * (1 - .25 * y / height) * rng.uniform(.8, 1.1)
            x = u * width / 2 * (1 - .15 * y / height) + rng.normal(0, r * .25)
            out.append((x, y, rng.normal(0, r * .5), k, x, y, k))
            y += k * rng.uniform(.6, .95)
    level = list(out)
    for scale, kids in ((.55, 9), (.45, 6)):            # cauliflower: smaller spheres on top of bigger
        nxt = []
        for x, y, z, r, mx, my, mr in level:
            for _ in range(kids):
                a, f = rng.uniform(-.4, np.pi + .4), rng.random()
                nxt.append((x + np.cos(a) * r * .9 * f ** .5, y + np.sin(a) * r * .9 * f ** .5,
                            z + r * .85 * (1 - f) ** .5, r * scale * rng.uniform(.6, 1.15), mx, my, mr))
        out += nxt
        level = nxt
    p = np.array(out, np.float32)
    p[:, [0, 4]] += az
    return p[p[:, 1] > -p[:, 3] * .2], base, height


def render(clouds):
    rough = fbm(H, W, 32, rng, 4, aspect=4) - .5
    alpha = np.zeros((H, W), np.float32)
    col = np.zeros((H, W, 3), np.float32)
    ang = np.zeros((H, W), np.float32)
    s_az, s_el = np.radians(SUN_AZIMUTH), np.radians(SUN_ELEVATION)
    for p, base, height in clouds:                      # far to near
        depth = np.full((H, W), -1e9, np.float32)
        nrm = np.zeros((H, W, 3), np.float32)
        for x, y, z, r, mx, my, mr in p:
            el = base + y
            sx = 1 / max(.3, np.cos(np.radians(min(el, 80))))
            cx, cy, rp = x * PPD, H - el * PPD, r * PPD
            y0 = max(0, int(cy - rp * 1.2))
            y1 = min(H, int(cy + rp * 1.2) + 1, int(H - (base - p[:, 3].max() * .1) * PPD))
            if y1 <= y0:
                continue
            xs = np.arange(int(cx - rp * sx * 1.2), int(cx + rp * sx * 1.2) + 1)
            ys = np.arange(y0, y1)
            ix = np.ix_(ys, xs % W)
            dx, dy = np.meshgrid((xs - cx) / sx / rp, (cy - ys) / rp)
            d2 = (dx * dx + dy * dy) * (1 + rough[ix] * .8)
            dz = np.sqrt(np.clip(1 - d2, 0, 1))
            zz = z + dz * r
            hit = (d2 < 1) & (zz > depth[ix])
            d = depth[ix]; d[hit] = zz[hit]; depth[ix] = d
            # light falls on the big lump first, the small puff only modulates it
            lx, ly = (x - mx + dx * r) / mr / 1.5, (y - my + dy * r) / mr / 1.5
            n3 = np.stack([lx * .8 + dx * .32, ly * .8 + dy * .32 + .1, .35 + dz * .4], -1)
            q = nrm[ix]; q[hit] = n3[hit]; nrm[ix] = q
        yy, xx = np.nonzero(depth > -1e8)
        n = nrm[yy, xx]
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-6
        az = xx / PPD * np.pi / 180
        sun = np.stack([np.sin(s_az - az) * np.cos(s_el), np.full(len(az), np.sin(s_el) + .15),
                        np.maximum(-np.cos(s_az - az) * np.cos(s_el), .05)], -1)
        rel = np.clip(((H - yy) / PPD - base) / height, 0, 1)
        lit = np.clip(((n * sun).sum(1) + .1) / .95, 0, 1) * (.5 + .5 * np.clip(rel * 2.4, 0, 1)) + rough[yy, xx] * .12
        c = ramp(lit, [(0, rgb("8096c2")), (.2, rgb("9db0d4")), (.36, rgb("c3cde4")), (.46, rgb("efe6e4")),
                       (.6, rgb("fff6e4")), (1, rgb("fffefa"))])
        haze = np.clip(1 - (H - yy) / PPD / 24, 0, 1)[:, None] ** 1.4 * .6
        c = c * (1 - haze) + np.array(rgb("d3e6f3"), np.float32) * haze
        soft = np.clip((rel + .03) * 9, 0, 1)           # bases dissolve
        a0 = alpha[yy, xx]
        t = np.where(a0 > 0, soft, 1)[:, None]
        col[yy, xx] = c * t + col[yy, xx] * (1 - t)
        alpha[yy, xx] = np.maximum(a0, soft)
        ang[yy, xx] = np.arctan2(-n[:, 1], n[:, 0]) + np.pi / 2
        del depth, nrm
    return alpha, col, ang


def brush(alpha, col, ang):
    out = np.zeros((H, W, 4), np.float32)
    out[..., :3] = np.where(alpha[..., None] > 0, col, np.array(rgb("eef1f5"), np.float32))
    out[..., 3] = np.clip(alpha * 1.6 - .6, 0, 1)       # underpainting, so no sky shows between strokes
    yy, xx = np.nonzero(alpha > .3)
    for length, density, op in ((84, 2.0, .95), (52, 1.5, .9), (28, .45, .85)):
        asp = 2.6
        n = int(len(yy) / (length * length / asp) * density)
        k = rng.integers(0, len(yy), n)
        c = np.hstack([col[yy[k], xx[k]], alpha[yy[k], xx[k]][:, None]])
        paint(out, c, xx[k], yy[k], 0, (ang[yy[k], xx[k]] + rng.normal(0, .35, n)) % np.pi,
              Brushes(rng, [length], aspect=asp), rng, jitter=.014, impasto=.07, opacity=op, wrap_y=False)
    # cirrus: thin sweeping dry strokes high in the sky
    for _ in range(26):
        az, el, L = rng.uniform(0, W), rng.uniform(32, 74), rng.uniform(300, 900)
        a = rng.normal(-.25, .15)
        m = int(L / 6)
        t = np.linspace(-.5, .5, m)
        x = az + t * L * np.cos(a) + rng.normal(0, 14, m)
        y = H - el * PPD + t * L * np.sin(a) + 60 * t * t + rng.normal(0, 16, m)
        c = np.hstack([np.tile(rgb("f6f8fb"), (m, 1)), (.3 * (1 - (2 * np.abs(t)) ** 2) * rng.random(m))[:, None]])
        keep = out[np.clip(y, 0, H - 1).astype(int), x.astype(int) % W, 3] < .05
        paint(out, c[keep], x[keep], y[keep], 0, np.full(keep.sum(), a % np.pi),
              Brushes(rng, [110], aspect=9, bristle=.9), rng, jitter=.01, impasto=.03, opacity=.7, wrap_y=False)
    return out


def strokes():
    """R: horizontal strokes, G: free strokes, B: soft blobs. Tileable grey noise made of brush marks."""
    n = 1024
    ch = []
    for angle, asp in ((lambda k: np.zeros(k), 4.5), (lambda k: rng.random(k) * np.pi, 3)):
        g = np.repeat(fbm(n, n, 4, rng, 4)[..., None], 3, 2)
        g = np.clip((g - .3) / .4, 0, 1)
        for length, dens in ((110, 2), (56, 1.6)):
            k = int(n * n / (length ** 2 / asp) * dens)
            xs, ys = rng.integers(0, n, k), rng.integers(0, n, k)
            paint(g, g[ys, xs], xs, ys, 0, angle(k) + rng.normal(0, .25, k), Brushes(rng, [length], aspect=asp), rng,
                  jitter=.11, impasto=.12)
        ch.append(g.mean(-1))
    blob = np.clip((fbm(n, n, 4, rng, 5) - .3) / .4, 0, 1)
    return np.stack(ch + [blob], -1)


if __name__ == "__main__":
    save_png(OUT / "strokes.png", strokes())
    C = [puffs(rng.uniform(0, 360), rng.uniform(1.5, 5), rng.uniform(12, 26), rng.uniform(2.5, 5)) for _ in range(20)]
    # big compositions: (azimuth, base elevation, width, height); 0 = north, 90 = east
    big = [(332, 9, 46, 27), (18, 13, 34, 17), (62, 8, 40, 22), (112, 12, 44, 24), (160, 9, 38, 19),
           (204, 11, 46, 26), (246, 14, 32, 15), (287, 8, 44, 24), (352, 44, 24, 9), (85, 48, 26, 10),
           (185, 46, 28, 10), (268, 45, 24, 9)]
    C += [puffs(a, b, w, h) for a, b, w, h in big]
    a, c, g = render(C)
    save_png(OUT / "clouds.png", brush(a, c, g))
