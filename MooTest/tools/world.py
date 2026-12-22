"""Builds the land around the yard: terrain mesh, height map, ground mask and tree scatter.

Run: Blender -b --python tools/world.py
Outputs: assets/models/terrain.glb, assets/world/height.exr, assets/textures/ground.png, assets/world/mm_*.tres
"""
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).parent))
import layout as L

ROOT = Path(__file__).parent.parent
MAP = 512.0                                             # side of the height/ground maps, metres
LAKE = (-330.0, -150.0, 150.0, 92.0)                    # x, z, radii
LAKE_Y = -15.5


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(x, z, seed=0):
    """Gradient noise, about -1..1."""
    xi, zi = np.floor(x).astype(np.int64), np.floor(z).astype(np.int64)
    fx, fz = x - xi, z - zi

    def g(ix, iz, dx, dz):
        h = (ix * 374761393 + iz * 668265263 + seed * 974634777) & 0x7fffffff
        h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
        a = (h ^ (h >> 16)) % 4096 / 4096 * 2 * np.pi
        return np.cos(a) * dx + np.sin(a) * dz
    u, v = fx ** 3 * (fx * (fx * 6 - 15) + 10), fz ** 3 * (fz * (fz * 6 - 15) + 10)
    a = g(xi, zi, fx, fz) * (1 - u) + g(xi + 1, zi, fx - 1, fz) * u
    b = g(xi, zi + 1, fx, fz - 1) * (1 - u) + g(xi + 1, zi + 1, fx - 1, fz - 1) * u
    return (a * (1 - v) + b * v) * 1.5


def fbm(x, z, seed, octaves=4):
    return sum(noise(x * 2 ** i, z * 2 ** i, seed + i) * .5 ** i for i in range(octaves)) / 1.6


def ridged(x, z, seed, octaves=5):
    out, w = 0.0, 1.0
    for i in range(octaves):
        n = (1 - np.abs(noise(x * 2.03 ** i, z * 2.03 ** i, seed + i))) ** 2
        out = out + n * w * .52 ** i
        w = np.clip(n * 1.6, 0, 1)
    return out / 1.75


def outside(x, z):
    """Distance outside the flat farm plateau (yard + orchard)."""
    dx = np.maximum(np.maximum(-21 - x, x - 20), 0)
    dz = np.maximum(np.maximum(-23 - z, z - 13), 0)
    return np.hypot(dx, dz)


def height(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float)
    r, d = np.hypot(x, z), outside(x, z)
    k = smooth(2, 60, d)
    h = k * (fbm(x / 95, z / 95, 3) * 6.5 + noise(x / 27, z / 27, 9) * .55)
    h -= smooth(20, 210, d) * 7                         # the farm sits on a gentle rise
    lx, lz = (x - LAKE[0]) / LAKE[2], (z - LAKE[1]) / LAKE[3]
    lake = np.exp(-(lx * lx + lz * lz) * .55) * smooth(5, 150, d)   # the basin must not tilt the yard
    h = h * (1 - lake) - 20.5 * lake
    hills = smooth(170, 720, r) * (52 + 62 * fbm(x / 330, z / 330, 21))
    h += hills * (1 - .92 * np.exp(-((lx / 1.7) ** 2 + (lz / 1.7) ** 2)))
    az = np.arctan2(x, -z)                              # 0 = north, + = east
    high = .34 + .66 * np.clip(np.cos(az + .45) * .75 + .4, 0, 1)      # tallest to the north-north-west
    m = smooth(800, 2700, r) * high
    h += m * (ridged(x / 1500, z / 1500, 40) ** 1.25 * 690 + 40)
    return h


def poly_dist(x, z, pts):
    """Distance to a smoothed polyline and signed side offset."""
    p = np.array(pts, float)
    for _ in range(3):                                  # Chaikin corner cutting
        q = np.empty((2 * len(p) - 2, 2))
        q[0::2], q[1::2] = p[:-1] * .75 + p[1:] * .25, p[:-1] * .25 + p[1:] * .75
        p = np.vstack([p[:1], q, p[-1:]])
    best = np.full(x.shape, 1e9)
    for a, b in zip(p[:-1], p[1:]):
        ab = b - a
        ix = ...
        if x.ndim == 2:                                 # regular grid: only the cells within 6 m matter
            lo, hi = np.minimum(a, b) - 6, np.maximum(a, b) + 6
            ix = (slice(*np.searchsorted(z[:, 0], (lo[1], hi[1]))), slice(*np.searchsorted(x[0], (lo[0], hi[0]))))
        gx, gz = x[ix], z[ix]
        t = np.clip(((gx - a[0]) * ab[0] + (gz - a[1]) * ab[1]) / (ab @ ab + 1e-9), 0, 1)
        best[ix] = np.minimum(best[ix], np.hypot(gx - a[0] - ab[0] * t, gz - a[1] - ab[1] * t))
    return best


def smooth_line(pts, step):
    p = np.array(pts, float)
    for _ in range(4):
        q = np.empty((2 * len(p) - 2, 2))
        q[0::2], q[1::2] = p[:-1] * .75 + p[1:] * .25, p[:-1] * .25 + p[1:] * .75
        p = np.vstack([p[:1], q, p[-1:]])
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    t = np.arange(0, s[-1], step)
    return np.stack([np.interp(t, s, p[:, 0]), np.interp(t, s, p[:, 1])], 1)


def rect_dist(x, z, r):
    """Signed distance to a rectangle, negative inside."""
    dx, dz = np.maximum(r[0] - x, x - r[2]), np.maximum(r[1] - z, z - r[3])
    return np.hypot(np.maximum(dx, 0), np.maximum(dz, 0)) + np.minimum(np.maximum(dx, dz), 0)


def ground(n=2048):
    """R: bare dirt, G: grass height, B: flower density."""
    c = (np.arange(n) + .5) / n * MAP - MAP / 2
    x, z = np.meshgrid(c, c)
    wob = fbm(x / 1.7, z / 1.7, 60, 3) * .55
    dirt = np.zeros((n, n))
    for pts, w in L.PATHS:                              # herd tracks dissolve into the meadow in the west
        dirt = np.maximum(dirt, (1 - smooth(w * .55, w * 1.35, poly_dist(x, z, pts) + wob)) * smooth(-58, -34, x))
    road = poly_dist(x, z, L.ROAD) + wob * .35
    ruts = 1 - smooth(.28, .75, np.abs(road - .85))
    dirt = np.maximum(dirt, ruts * .95)
    yard = rect_dist(x, z, L.YARD)
    plat = rect_dist(x, z, (L.PLATFORM[0] - L.RAMP, L.PLATFORM[2] - .6, L.PLATFORM[1] + L.RAMP, L.PLATFORM[2] + .6))
    dirt = np.maximum(dirt, 1 - smooth(-.2, .8, plat + wob))
    solid = np.minimum(rect_dist(x, z, L.BARN), rect_dist(x, z, L.HOUSE))
    dirt = np.maximum(dirt, 1 - smooth(-.1, .35, solid))
    dirt = np.maximum(dirt, 1 - smooth(L.TANK[2], L.TANK[2] + .8, np.hypot(x - L.TANK[0], z - L.TANK[1]) + wob))

    meadow = .78 + .3 * fbm(x / 14, z / 14, 70, 3)
    orchard = rect_dist(x, z, (-17, -23, 17, -10.75))
    g = np.where(yard < 0, .2 + .06 * noise(x / 2.5, z / 2.5, 71), meadow)
    g = np.where((orchard < 6) & (yard >= 0), .3 + (meadow - .3) * smooth(0, 6, orchard), g)
    edge = np.abs(yard)                                 # taller tufts hug walls and the platform
    g = np.maximum(g, .55 * (1 - smooth(.25, .8, np.minimum(edge, np.maximum(solid, .3)))))
    g *= 1 - smooth(.25, .7, dirt)
    g *= smooth(.75, 1.6, road) * .5 + smooth(1.6, 3, road) * .5 * (road > 0) + (road < .5) * .22
    for b in (L.BED_MAIN, L.BED_N, L.BED_S, L.PORCH):
        inside = rect_dist(x, z, b) < .1
        g[inside] = 0
        dirt[inside] = 1
    g[(solid < .05) | (np.abs(yard) < .22) & (np.hypot(x - L.ARCH[0], z - L.ARCH[1]) > 1.4)
      & (np.hypot(x - L.GATE[0], z - L.GATE[1]) > .9)] = 0
    f = np.clip(.55 + .9 * fbm(x / 22, z / 22, 80, 3), .05, 1)
    f = np.where(yard < 0, .16, f)
    f = np.where((orchard < 0) & (yard >= 0), .4, f) * smooth(.05, .18, g)
    return np.stack([dirt, np.clip(g, 0, 1), f], -1).astype(np.float32)


def forest(x, z):
    """Woodland mask, shared by the scattered trees and the painted far slopes."""
    r = np.hypot(x, z)
    f = smooth(.02, .22, fbm(x / 210, z / 210, 31) + .16 * smooth(500, 1500, r) - .10 * (1 - smooth(200, 420, r)))
    lx, lz = (x - LAKE[0]) / LAKE[2], (z - LAKE[1]) / LAKE[3]
    return f * smooth(135, 230, r) * smooth(1.05, 1.35, np.hypot(lx, lz))


def field(x, z):
    """Blooming fields on the hills."""
    return smooth(.12, .3, fbm(x / 170, z / 120, 90, 3)) * (1 - forest(x, z)) * smooth(90, 220, np.hypot(x, z))


def write_multimesh(name, mesh, xf):
    """xf: Nx(x, y, z, yaw, scale_xz, scale_y)."""
    c, s = np.cos(xf[:, 3]) * xf[:, 4], np.sin(xf[:, 3]) * xf[:, 4]
    o = np.zeros(len(xf))
    buf = np.stack([c, o, s, xf[:, 0], o, xf[:, 5], o, xf[:, 1], -s, o, c, xf[:, 2]], 1).ravel()
    (ROOT / f"assets/world/{name}.tres").write_text(
        '[gd_resource type="MultiMesh" load_steps=2 format=3]\n\n'
        f'[ext_resource type="ArrayMesh" path="res://assets/meshes/{mesh}.res" id="1"]\n\n'
        f'[resource]\ntransform_format = 1\ninstance_count = {len(xf)}\nmesh = ExtResource("1")\n'
        "buffer = PackedFloat32Array(" + ", ".join(f"{v:.4g}" if abs(v) < 100 else f"{v:.2f}" for v in buf) + ")\n")
    print(name, len(xf), flush=True)


def scatter():
    rng = np.random.default_rng(5)
    n = 90000
    r = np.sqrt(rng.uniform(135 ** 2, 1250 ** 2, n)) * rng.uniform(.55, 1, n) ** .5
    a = rng.uniform(0, 2 * np.pi, n)
    x, z = np.sin(a) * r, -np.cos(a) * r
    r = np.hypot(x, z)
    p = forest(x, z) * np.interp(r, [130, 400, 1250], [.55, .3, .16]) + .006 * (r < 700)
    lx, lz = (x - LAKE[0]) / LAKE[2], (z - LAKE[1]) / LAKE[3]
    keep = (rng.random(n) < p) & (r > 130) & (np.hypot(lx, lz) > 1.02) & (poly_dist(x, z, L.ROAD) > 7)
    x, z, r = x[keep], z[keep], r[keep]
    y = height(x, z)
    con = noise(x / 160, z / 160, 77) + smooth(300, 1000, r) * .35 + rng.normal(0, .12, len(x)) > .12
    s = rng.uniform(.75, 1.3, len(x)) * np.interp(r, [130, 1200], [1, 1.35])
    xf = np.stack([x, y - .25, z, rng.uniform(0, 6.28, len(x)), s, s * rng.uniform(.88, 1.18, len(x))], 1)
    write_multimesh("mm_broadleaf", "tree_far", xf[~con])
    write_multimesh("mm_conifer", "conifer_far", xf[con])
    # bushes and boulders in the walkable meadow and just beyond it
    n = 700
    r, a = np.sqrt(rng.uniform(30 ** 2, 210 ** 2, n)), rng.uniform(0, 2 * np.pi, n)
    x, z = np.sin(a) * r, -np.cos(a) * r
    ok = (outside(x, z) > 9) & (poly_dist(x, z, L.ROAD) > 4.5) & (poly_dist(x, z, L.PATHS[0][0]) > 3) & \
        (poly_dist(x, z, L.PATHS[1][0]) > 3) & (noise(x / 30, z / 30, 101) > .12)
    x, z = x[ok], z[ok]
    s = rng.uniform(.6, 1.5, len(x))
    xf = np.stack([x, height(x, z) - .12, z, rng.uniform(0, 6.28, len(x)), s, s * rng.uniform(.8, 1.1, len(x))], 1)
    k = len(x) * 3 // 4
    write_multimesh("mm_bush", "bush", xf[:k])
    xf[k:, 4:] *= .8
    write_multimesh("mm_rock", "rock_a", xf[k:])


def terrain():
    import bpy
    rings = [0.0]
    while rings[-1] < 5200:
        rings.append(rings[-1] + max(1.25, rings[-1] * .036))
    R = np.array(rings)
    A, S = 480, 8
    print("terrain", len(R), "x", A, flush=True)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    mat = bpy.data.materials.new("terrain")
    for s in range(S):
        a = np.arange(s * A // S, (s + 1) * A // S + 1) / A * 2 * np.pi
        rr, aa = np.meshgrid(R, a, indexing="ij")
        x, z = np.sin(aa) * rr, -np.cos(aa) * rr
        e = np.maximum(.5, rr * .012)
        y = height(x, z)
        nx, nz = height(x - e, z) - height(x + e, z), height(x, z - e) - height(x, z + e)
        nrm = np.stack([nx, -nz, 2 * e], -1).reshape(-1, 3)         # already in Blender axes
        nrm /= np.linalg.norm(nrm, axis=1, keepdims=True)
        m, k = len(R), len(a)
        i = np.arange((m - 1) * k).reshape(m - 1, k)[:, :-1].ravel()
        f = np.stack([i, i + 1, i + k + 1, i + k], 1)               # seen from above
        me = bpy.data.meshes.new(f"terrain_{s}")
        me.from_pydata(np.stack([x, -z, y], -1).reshape(-1, 3).tolist(), [], f.tolist())
        c = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        col = np.stack([forest(x, z), field(x, z), np.zeros_like(x), np.ones_like(x)], -1)
        c.data.foreach_set("color", col.astype(np.float32).ravel())
        me.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
        me.normals_split_custom_set_from_vertices(nrm.tolist())
        me.materials.append(mat)
        bpy.context.collection.objects.link(bpy.data.objects.new(f"terrain_{s}", me))
    export(ROOT / "assets/models/terrain.glb")


def export(path, animations=False):
    import bpy
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True, export_apply=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_materials="EXPORT", export_animations=animations, export_tangents=False)
    print("exported", path, flush=True)


def height_map(n=512):
    import bpy
    c = (np.arange(n) + .5) / n * MAP - MAP / 2
    x, z = np.meshgrid(c, c)
    h = height(x, z).astype(np.float32)
    img = bpy.data.images.new("h", n, n, float_buffer=True, is_data=True)
    img.pixels.foreach_set(np.stack([h, h, h, np.ones_like(h)], -1)[::-1].ravel())
    sc = bpy.context.scene
    sc.render.image_settings.file_format = "OPEN_EXR"
    sc.render.image_settings.color_depth = "32"
    sc.render.image_settings.color_mode = "RGB"
    sc.view_settings.view_transform = "Raw"
    img.save_render(str(ROOT / "assets/world/height.exr"), scene=sc)
    print("height", h.min(), h.max(), flush=True)


if __name__ == "__main__":
    gx, gz = np.meshgrid(np.linspace(-20, 19, 40), np.linspace(-22, 12, 35))
    assert np.abs(height(gx, gz)).max() < 1e-6, "yard and orchard must be level at y = 0"
    from painter import save_png
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["maps", "scatter", "terrain"]
    if "maps" in want:
        height_map()
        save_png(ROOT / "assets/textures/ground.png", ground())
    if "scatter" in want:
        scatter()
    if "terrain" in want:
        terrain()
