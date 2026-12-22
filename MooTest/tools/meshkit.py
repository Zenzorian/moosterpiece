"""Small mesh builder for the farm models. Works in Godot axes (x east, y up, z south), converts on export.

Vertex colour multiplies the painted texture: bevels are lighter, undersides darker, the rest is baked occlusion.
"""
import numpy as np

WARM = np.array([1.0, .97, .9])


def rot_y(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rot_x(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rot_z(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


class Mesh:
    def __init__(self, seed=0):
        self.rng = np.random.default_rng(seed)
        self.v, self.f, self.uv, self.c, self.n, self.m = [], [], [], [], [], []
        self.solid = []                                 # (centre, size, rotation) collision boxes
        self.nv = 0

    def add(self, verts, faces, uv, col, mat, normals=None):
        """verts Nx3, faces list of index tuples, uv Nx2, col Nx3 or 3; normals Nx3 or None (flat)."""
        verts = np.asarray(verts, float)
        n = len(verts)
        self.v.append(verts)
        self.uv.append(np.asarray(uv, float))
        self.c.append(np.broadcast_to(np.asarray(col, float), (n, 3)))
        self.n.append(np.zeros((n, 3)) if normals is None else np.asarray(normals, float))
        self.f += [tuple(i + self.nv for i in f) for f in faces]
        self.m += [mat] * len(faces)
        self.nv += n

    def tint(self, spread=.09):
        return (1 + self.rng.normal(0, spread)) * (1 + self.rng.normal(0, .025, 3))

    def box(self, c, s, mat, tint=1.0, rot=None, bevel=.012, wobble=0.0, uvs=.6, solid=False, spread=.09, cuts=0):
        """Bevelled box. uvs: texture repeats per metre, wood grain follows the longest side."""
        c, s = np.asarray(c, float), np.asarray(s, float)
        rot = np.eye(3) if rot is None else rot
        if solid:
            self.solid.append((c, s, rot))
        h = s / 2
        b = min(bevel, h.min() * .45)
        base = np.asarray(tint) * self.tint(spread)
        corner = {k: self.rng.normal(0, 1, 3) * wobble for k in np.ndindex(2, 2, 2)}
        off = self.rng.random(2) * 7
        faces = {}
        for ax in range(3):
            u, w = [i for i in range(3) if i != ax]
            if s[u] < s[w]:
                u, w = w, u                             # u = longer edge
            for sd in (0, 1):
                n = np.zeros(3)
                n[ax] = sd * 2 - 1
                nu = max(1, int(s[u] * cuts)) if cuts else 1
                nw = max(1, int(s[w] * cuts)) if cuts else 1
                pts, uv = [], []
                for j in range(nw + 1):
                    for i in range(nu + 1):
                        p = np.zeros(3)
                        p[ax] = n[ax] * h[ax]
                        fu, fw = i / nu, j / nw
                        p[u] = (fu * 2 - 1) * (h[u] - b)
                        p[w] = (fw * 2 - 1) * (h[w] - b)
                        q = np.zeros(3)
                        for k, d in corner.items():
                            if k[ax] == sd:
                                q += d * (fu if k[u] else 1 - fu) * (fw if k[w] else 1 - fw)
                        pts.append(p + q)
                        uv.append(((p[u] + h[u]) * uvs + off[0], (p[w] + h[w]) * uvs + off[1]))
                flip = (np.cross(np.eye(3)[u], np.eye(3)[w])[ax] * n[ax]) < 0
                fs = []
                k = nu + 1
                for j in range(nw):
                    for i in range(nu):
                        q = (j * k + i, j * k + i + 1, j * k + k + i + 1, j * k + k + i)
                        fs.append(q[::-1] if flip else q)
                pts = np.array(pts)
                shade = {-1: .72, 0: 1.0, 1: 1.06}[int(n[1])]
                self.add(pts @ rot.T + c, fs, uv, base * shade, mat, np.tile(rot @ n, (len(pts), 1)))
                faces[(ax, sd)] = (pts, uv, nu, nw, u, w)
        if b < .004:
            return
        # edges: light strips between neighbouring faces, the hand-painted highlight
        def fp(ax, sd, sg):                             # corner point of a face for corner signs sg
            pts, uv, nu, nw, u, w = faces[(ax, sd)]
            return pts[(sg[w] * nw) * (nu + 1) + sg[u] * nu], uv[(sg[w] * nw) * (nu + 1) + sg[u] * nu]
        for e in range(3):
            a1, a2 = [i for i in range(3) if i != e]
            for s1 in (0, 1):
                for s2 in (0, 1):
                    sg0, sg1 = [0, 0, 0], [0, 0, 0]
                    sg0[a1] = sg1[a1] = s1
                    sg0[a2] = sg1[a2] = s2
                    sg1[e] = 1
                    q = [fp(a1, s1, sg0), fp(a1, s1, sg1), fp(a2, s2, sg1), fp(a2, s2, sg0)]
                    P = np.array([k[0] for k in q])
                    n = np.zeros(3)
                    n[a1], n[a2] = s1 * 2 - 1, s2 * 2 - 1
                    n /= np.linalg.norm(n)
                    idx = (0, 1, 2, 3)
                    if np.cross(P[1] - P[0], P[2] - P[0]) @ n < 0:
                        idx = idx[::-1]
                    lift = 1.3 if n[1] > -.1 else .8
                    self.add(P @ rot.T + c, [idx], [k[1] for k in q], np.minimum(base * lift, 1.7), mat,
                             np.tile(rot @ n, (4, 1)))
        if b >= .02:                                    # close the corners where the gap would be visible
            for sg in np.ndindex(2, 2, 2):
                q = [fp(ax, sg[ax], sg) for ax in range(3)]
                P = np.array([k[0] for k in q])
                n = (np.array(sg) * 2 - 1) / 3 ** .5
                idx = (0, 1, 2) if np.cross(P[1] - P[0], P[2] - P[0]) @ n > 0 else (2, 1, 0)
                self.add(P @ rot.T + c, [idx], [k[1] for k in q], np.minimum(base * 1.2, 1.7), mat, np.tile(rot @ n, (3, 1)))

    def bar(self, p0, p1, w, d, mat, tint=1.0, **kw):
        """Beam between two points; w is the horizontal width, d the other thickness."""
        p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
        x = p1 - p0
        ln = np.linalg.norm(x)
        x = x / ln
        up = np.array([0, 1., 0]) if abs(x[1]) < .98 else np.array([1., 0, 0])
        z = np.cross(x, up)
        z /= np.linalg.norm(z)
        self.box((p0 + p1) / 2, (ln, d, w), mat, tint, rot=np.stack([x, np.cross(z, x), z], 1), **kw)

    def tube(self, pts, radii, mat, tint=1.0, seg=10, uvs=.6, cap0=False, cap1=False, rough=0.0, dark0=1.0):
        """Tube along a polyline, smooth shaded. Texture v runs along the length."""
        pts = np.asarray(pts, float)
        radii = np.broadcast_to(np.asarray(radii, float), (len(pts),))
        base = np.asarray(tint) * self.tint(.05)
        d = np.gradient(pts, axis=0)
        d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
        ref = np.array([1., 0, 0]) if abs(d[0][0]) < .8 else np.array([0, 0, 1.])
        V, N, UV, C = [], [], [], []
        ln = 0
        rep = max(1, round(2 * np.pi * radii.max() * uvs))
        off = self.rng.random(2)
        bump = 1 + self.rng.normal(0, 1, seg) * rough
        for i, (p, r) in enumerate(zip(pts, radii)):
            u = ref - d[i] * (ref @ d[i])
            u /= np.linalg.norm(u)
            ref = u
            w = np.cross(d[i], u)
            if i:
                ln += np.linalg.norm(p - pts[i - 1])
            for k in range(seg + 1):
                a = k / seg * 2 * np.pi
                n = np.cos(a) * u + np.sin(a) * w
                V.append(p + n * r * bump[k % seg])
                N.append(n)
                UV.append((k / seg * rep + off[0], ln * uvs + off[1]))
                C.append(base * (dark0 + (1 - dark0) * min(1, i / max(1, len(pts) - 1) * 3)))
        k = seg + 1
        F = [(i * k + j, i * k + j + 1, i * k + k + j + 1, i * k + k + j) for i in range(len(pts) - 1) for j in range(seg)]
        self.add(V, F, UV, np.array(C), mat, N)
        for on, i, sg in ((cap0, 0, -1), (cap1, len(pts) - 1, 1)):
            if on:
                ring = np.array(V[i * k:i * k + seg])
                uv = (ring - pts[i]) @ np.stack([ref, np.cross(d[i], ref)], 1) * uvs + off
                f = tuple(range(seg))
                self.add(ring, [f if sg > 0 else f[::-1]], uv, base * 1.12, mat, np.tile(d[i] * sg, (seg, 1)))

    def quad(self, p, mat, tint=1.0, uv=((0, 0), (1, 0), (1, 1), (0, 1)), normal=None):
        """Counter-clockwise quad as seen from its front."""
        p = np.asarray(p, float)
        n = np.cross(p[1] - p[0], p[2] - p[0]) if normal is None else np.asarray(normal, float)
        nn = np.tile(n / (np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9), (4, 1)) if n.ndim == 1 else n
        self.add(p, [(0, 1, 2, 3)], uv, tint, mat, nn)

    def card(self, c, size, right, up, cell, cols, rows, mat, normal, tint=1.0, flip=False):
        """Alpha card showing one atlas cell. normal: 3 or 4x3."""
        c, right, up = (np.asarray(k, float) for k in (c, right, up))
        w, h = (size, size) if np.isscalar(size) else size
        p = [c - right * w / 2 - up * h / 2, c + right * w / 2 - up * h / 2,
             c + right * w / 2 + up * h / 2, c - right * w / 2 + up * h / 2]
        i, j = cell % cols, cell // cols
        a, b = (i + 1, i) if flip else (i, i + 1)
        uv = np.array([(a / cols, 1 - (j + 1) / rows), (b / cols, 1 - (j + 1) / rows),
                       (b / cols, 1 - j / rows), (a / cols, 1 - j / rows)])
        n = np.asarray(normal, float)
        self.add(p, [(0, 1, 2, 3)], uv, tint, mat, np.tile(n, (4, 1)) if n.ndim == 1 else n)

    # --- output -----------------------------------------------------------
    def bake_ao(self, floor=True, rays=20, dist=1.6, strength=.75, skip=("leaves", "flowers", "glass")):
        from mathutils import Vector
        from mathutils.bvhtree import BVHTree
        V, N = np.vstack(self.v), np.vstack(self.n)
        F = [f for f, m in zip(self.f, self.m) if m not in skip]
        verts = V.tolist()
        if floor:
            k, e = len(verts), 60
            lo = 0.0
            verts += [(-e, lo, -e), (e, lo, -e), (e, lo, e), (-e, lo, e)]
            F.append((k, k + 1, k + 2, k + 3))
        tree = BVHTree.FromPolygons(verts, F)
        used = np.zeros(len(V), bool)
        for f, m in zip(self.f, self.m):
            if m not in skip:
                used[list(f)] = True
        g = np.arange(rays) + .5
        ph, th = np.arccos(1 - g / rays), np.pi * (1 + 5 ** .5) * g
        dirs = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)
        ao = np.ones(len(V))
        cache = {}
        for i in np.nonzero(used)[0]:
            n = N[i]
            key = (*np.round(V[i], 2), *np.round(n, 1))
            if key in cache:
                ao[i] = cache[key]
                continue
            t = np.cross(n, [0, 1, 0] if abs(n[1]) < .9 else [1, 0, 0])
            t /= np.linalg.norm(t) + 1e-9
            D = dirs @ np.stack([t, np.cross(n, t), n])
            o = V[i] + n * .02
            occ = 0
            for d in D:
                hit = tree.ray_cast(Vector(o), Vector(d), dist)
                if hit[0] is not None:
                    occ += 1 - (hit[3] / dist) ** .7
            ao[i] = cache[key] = 1 - strength * occ / rays
        ao = ao[:, None]
        tint = ao + (1 - ao) * np.array([.05, .0, .22]) * .55      # occlusion leans violet, as in the references
        self.c = [np.vstack(self.c) * tint]

    def build(self, name):
        import bpy
        V, C, UV, N = np.vstack(self.v), np.vstack(self.c), np.vstack(self.uv), np.vstack(self.n)
        me = bpy.data.meshes.new(name)
        me.from_pydata(np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1).tolist(), [], self.f)
        mats = sorted(set(self.m))
        for m in mats:
            me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        me.polygons.foreach_set("material_index", [mats.index(m) for m in self.m])
        idx = np.empty(len(me.loops), int)
        me.loops.foreach_get("vertex_index", idx)
        uvl = me.uv_layers.new(name="UVMap")
        uvl.data.foreach_set("uv", UV[idx].astype(np.float32).ravel())
        ca = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        ca.data.foreach_set("color", np.hstack([np.clip(C, 0, 2) / 2, np.ones((len(C), 1))]).astype(np.float32).ravel())
        me.polygons.foreach_set("use_smooth", np.ones(len(self.f), bool))
        me.normals_split_custom_set_from_vertices(np.stack([N[:, 0], -N[:, 2], N[:, 1]], 1).tolist())
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        if self.solid:
            sv, sf = [], []
            for c, s, r in self.solid:
                k = len(sv)
                for sx, sy, sz in np.ndindex(2, 2, 2):
                    p = r @ ((np.array([sx, sy, sz]) - .5) * s) + c
                    sv.append((p[0], -p[2], p[1]))
                sf += [tuple(k + i for i in f) for f in
                       ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
            cm = bpy.data.meshes.new(name + "_solid")
            cm.from_pydata(sv, [], sf)
            bpy.context.collection.objects.link(bpy.data.objects.new(name + "_solid-colonly", cm))
        return sum(len(f) - 2 for f in self.f)
