"""Brush-stroke painter: turns flat colour fields into tileable hand-painted textures.

Runs inside Blender's Python (numpy + bpy for PNG output). Colours are sRGB 0..1.
"""
import numpy as np


def save_png(path, img):
    """img: HxWx3 or HxWx4 float array, row 0 = top."""
    import bpy
    h, w = img.shape[:2]
    if img.shape[2] == 3:
        img = np.dstack([img, np.ones((h, w), np.float32)])
    out = bpy.data.images.new("out", w, h, alpha=True)
    out.alpha_mode = "STRAIGHT"
    out.pixels.foreach_set(np.clip(img[::-1], 0, 1).astype(np.float32).ravel())
    out.file_format = "PNG"
    out.filepath_raw = str(path)
    out.save()
    bpy.data.images.remove(out)
    print("saved", path, w, h, flush=True)


def value_noise(h, w, cells_y, cells_x, rng):
    """Tileable smooth value noise in 0..1."""
    g = rng.random((cells_y, cells_x))
    y = np.arange(h) * cells_y / h
    x = np.arange(w) * cells_x / w
    y0, x0 = y.astype(int), x.astype(int)
    fy, fx = y - y0, x - x0
    fy, fx = (fy * fy * (3 - 2 * fy))[:, None], (fx * fx * (3 - 2 * fx))[None]
    y1, x1 = (y0 + 1) % cells_y, (x0 + 1) % cells_x
    a = g[np.ix_(y0, x0)] * (1 - fx) + g[np.ix_(y0, x1)] * fx
    b = g[np.ix_(y1, x0)] * (1 - fx) + g[np.ix_(y1, x1)] * fx
    return (a * (1 - fy) + b * fy).astype(np.float32)


def fbm(h, w, cells, rng, octaves=5, gain=0.5, aspect=1):
    out, amp, tot = np.zeros((h, w), np.float32), 1.0, 0.0
    for i in range(octaves):
        c = cells * 2 ** i
        out += amp * value_noise(h, w, c, max(1, int(c * aspect)), rng)
        tot += amp
        amp *= gain
    return out / tot


def ramp(t, stops):
    """stops: [(pos, (r,g,b)), ...] -> interpolated colour image."""
    ps = [s[0] for s in stops]
    return np.stack([np.interp(t, ps, [s[1][c] for s in stops]) for c in range(3)], -1).astype(np.float32)


def rgb(hexstr):
    return tuple(int(hexstr[i:i + 2], 16) / 255 for i in (0, 2, 4))


class Brushes:
    """Bristly brush stamps, pre-rotated: masks[kind][size][angle] -> (alpha, height)."""

    ANGLES = 24

    def __init__(self, rng, sizes, aspect=3.2, variants=3, taper=0.35, bristle=0.55, round_=0.3):
        self.sizes = sizes
        self.v = variants
        self.m = [[[self._stamp(rng, s, aspect, taper, bristle, round_, a * np.pi / self.ANGLES)
                    for a in range(self.ANGLES)] for _ in range(variants)] for s in sizes]

    @staticmethod
    def _stamp(rng, length, aspect, taper, bristle, round_, ang):
        half = int(np.ceil(length / 2)) + 1
        yy, xx = np.mgrid[-half:half + 1, -half:half + 1].astype(np.float32)
        c, s = np.cos(ang), np.sin(ang)
        u = (xx * c + yy * s) / (length / 2)             # along stroke, -1..1
        v = (-xx * s + yy * c) / (length / 2 / aspect)   # across
        wid = (1 - taper * np.clip(u, 0, 1) ** 2) * (1 - round_ + round_ * np.sqrt(np.clip(1 - u * u, 0, 1))) + 1e-3
        hairs = np.interp(v.ravel(), np.linspace(-1, 1, 15), rng.random(15)).reshape(v.shape)
        end = 1 - bristle * 0.35 * hairs                 # ragged ends
        edge = np.clip((1 - np.abs(v / wid)) * (length / aspect) * 0.5, 0, 1)
        tip = np.clip((end - np.abs(u)) * length * 0.25, 0, 1)
        alpha = edge * tip * (1 - bristle * 0.45 * hairs * np.clip(u + 0.4, 0, 1))
        height = (hairs - 0.5) * alpha
        return alpha.astype(np.float32), height.astype(np.float32)


def paint(canvas, colour, xs, ys, size_idx, angles, brushes, rng,
          jitter=0.04, impasto=0.10, opacity=0.95, wrap_y=True, wrap_x=True):
    """Lay strokes over `canvas` in order. `colour` is Nx3 (or Nx4 on an RGBA canvas)."""
    h, w, ch = canvas.shape
    n = len(xs)
    xs, ys = xs.astype(int), ys.astype(int)
    col = colour.astype(np.float32).copy()
    lum = rng.normal(0, jitter, (n, 1)).astype(np.float32)
    col[:, :3] += lum + rng.normal(0, jitter * 0.35, (n, 3)).astype(np.float32)
    ai = np.round(np.asarray(angles) / np.pi * Brushes.ANGLES).astype(int) % Brushes.ANGLES
    var = rng.integers(0, brushes.v, n)
    size_idx = np.broadcast_to(size_idx, (n,))
    for i in range(n):
        a, ht = brushes.m[size_idx[i]][var[i]][ai[i]]
        r = a.shape[0] // 2
        y0, x0 = ys[i] - r, xs[i] - r
        y1, x1 = y0 + a.shape[0], x0 + a.shape[1]
        if y0 >= 0 and x0 >= 0 and y1 <= h and x1 <= w:
            ix = (slice(y0, y1), slice(x0, x1))
        else:
            yy = np.arange(y0, y1)
            keep = np.ones(len(yy), bool) if wrap_y else (yy >= 0) & (yy < h)
            if not keep.any():
                continue
            xx = np.arange(x0, x1)
            kx = np.ones(len(xx), bool) if wrap_x else (xx >= 0) & (xx < w)
            a, ht = a[np.ix_(keep, kx)], ht[np.ix_(keep, kx)]
            ix = np.ix_(yy[keep] % h, xx[kx] % w)
        al = (a * opacity)[..., None]
        patch = canvas[ix]
        c = col[i] + (ht * impasto)[..., None] * (np.array([1, 1, 1, 0])[:ch])
        canvas[ix] = patch + (c - patch) * al
    return canvas


def repaint(img, rng, passes, angle_fn, **kw):
    """Repaint a reference image with strokes, big to small.

    passes: [(stroke_length, density), ...]; angle_fn(xs, ys) -> radians.
    """
    h, w, ch = img.shape
    out = img.copy()
    for length, density in passes:
        aspect = kw.get("aspect", 3.2)
        br = Brushes(rng, [length], aspect=aspect)
        n = int(h * w / (length * length / aspect) * density)
        xs, ys = rng.integers(0, w, n), rng.integers(0, h, n)
        ang = angle_fn(xs, ys) + rng.normal(0, kw.get("wobble", 0.35), n)
        paint(out, img[ys, xs], xs, ys, 0, ang, br, rng,
              jitter=kw.get("jitter", 0.03), impasto=kw.get("impasto", 0.1),
              opacity=kw.get("opacity", 0.9), wrap_y=kw.get("wrap_y", True))
    return out
