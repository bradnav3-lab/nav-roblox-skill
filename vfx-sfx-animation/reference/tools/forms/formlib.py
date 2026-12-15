"""Shared pieces for the Pact form hero models (art/npc/forms/build_forms.py): geometry builders, organic pieces fused
by a voxel remesh, the colour-map painter and the skinned FBX export. Runs inside headless Blender.

Units: 1 Blender unit = 1 stud, Z up, the creature faces Blender -Y (Roblox -Z), Blender +X is its left. Exported like
the wtube (art/vfx/build_water.py): one skinned mesh per FBX, global_scale 0.01, primary bone axis Y.

Geometry goes into a Geo (lists of verts and triangles, a region id per triangle, two params per corner and bone
weights per vertex). The painter rasterises every triangle into the 1,024 px atlas and colours each texel from its
region, its params and its 3D position (scales, plates, feather gradients are worked out in numpy, not drawn), so the
pattern runs on across the atlas's seams.
"""
import json
import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

TEX = 1024


# ------------------------------------------------------------------ small maths

def v(*a):
    return Vector(a if len(a) == 3 else a[0])


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def spline(points, x):
    """Monotone-ish cubic through (x, y) points (Catmull-Rom on the y values, clamped ends)."""
    if x <= points[0][0]:
        return points[0][1]
    if x >= points[-1][0]:
        return points[-1][1]
    for i in range(len(points) - 1):
        x0, y0 = points[i]
        x1, y1 = points[i + 1]
        if x0 <= x <= x1:
            t = (x - x0) / (x1 - x0)
            ym = points[i - 1][1] if i > 0 else y0
            yp = points[i + 2][1] if i + 2 < len(points) else y1
            m0 = (y1 - ym) / 2
            m1 = (yp - y0) / 2
            t2, t3 = t * t, t * t * t
            return (2 * t3 - 3 * t2 + 1) * y0 + (t3 - 2 * t2 + t) * m0 + (-2 * t3 + 3 * t2) * y1 + (t3 - t2) * m1
    return points[-1][1]


def bezier(pts, n):
    """n points along a Catmull-Rom curve through pts (Vectors), ends included."""
    out = []
    m = len(pts) - 1
    for k in range(n):
        t = k / (n - 1) * m
        i = min(int(t), m - 1)
        f = t - i
        p0 = pts[max(i - 1, 0)]
        p1 = pts[i]
        p2 = pts[i + 1]
        p3 = pts[min(i + 2, m)]
        f2, f3 = f * f, f * f * f
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f2 + (-p0 + 3 * p1 - 3 * p2 + p3) * f3))
    return out


def frames(path, up=Vector((0, 0, 1))):
    """Parallel-transport frames (tangent, normal, binormal) along a polyline, the first normal as close to `up` as
    it can be."""
    n = len(path)
    tans = []
    for i in range(n):
        a = path[max(i - 1, 0)]
        b = path[min(i + 1, n - 1)]
        t = (b - a)
        tans.append(t.normalized() if t.length > 1e-9 else Vector((0, 1, 0)))
    nrm = up - tans[0] * up.dot(tans[0])
    if nrm.length < 1e-6:
        nrm = Vector((1, 0, 0)) - tans[0] * tans[0].x
    nrm.normalize()
    out = []
    for i in range(n):
        if i > 0:
            nrm = nrm - tans[i] * nrm.dot(tans[i])
            if nrm.length < 1e-6:
                nrm = out[-1][1]
            nrm.normalize()
        out.append((tans[i], nrm, tans[i].cross(nrm)))
    return out


def arclen(path):
    s = [0.0]
    for i in range(1, len(path)):
        s.append(s[-1] + (path[i] - path[i - 1]).length)
    return s


# ------------------------------------------------------------------ the geometry container

class Geo:
    def __init__(self):
        self.v = []      # Vector
        self.w = []      # {bone: weight}
        self.t = []      # (i, j, k)
        self.reg = []    # region id per triangle
        self.p1 = []     # ((u, v), (u, v), (u, v)) per triangle
        self.p2 = []     # ((a, b), ...) per triangle

    def vert(self, co, w):
        self.v.append(Vector(co))
        self.w.append(dict(w))
        return len(self.v) - 1

    def tri(self, idx, reg, p1=None, p2=None):
        z = ((0.0, 0.0),) * 3
        self.t.append(tuple(idx))
        self.reg.append(reg)
        self.p1.append(tuple(p1) if p1 else z)
        self.p2.append(tuple(p2) if p2 else z)

    def quad(self, a, b, c, d, reg, pa=None, pb=None):
        """Quad a b c d (counter-clockwise seen from outside) as two triangles; pa/pb: params at a b c d."""
        z = ((0.0, 0.0),) * 4
        pa = pa or z
        pb = pb or z
        self.tri((a, b, c), reg, (pa[0], pa[1], pa[2]), (pb[0], pb[1], pb[2]))
        self.tri((a, c, d), reg, (pa[0], pa[2], pa[3]), (pb[0], pb[2], pb[3]))

    def ntris(self):
        return len(self.t)


def norm_weights(w, keep=3):
    items = sorted(((b, x) for b, x in w.items() if x > 1e-4), key=lambda bx: -bx[1])[:keep]
    tot = sum(x for _, x in items) or 1.0
    return {b: x / tot for b, x in items}


# ------------------------------------------------------------------ parametric builders

def tube(g, path, radius, sides, reg, weight, param=None, section=None, cap0=True, cap1=True, roll=0.0,
         up=Vector((0, 0, 1))):
    """A smooth tube along `path` (Vectors). radius(i, s) -> r; section(i, a) -> (x, z) multipliers of the ring at
    angle a (0 = the frame's normal, the top); weight(i, s, pos) -> {bone: w}; param(i, s, a) -> ((u, v), (a, b)).
    Returns the ring vertex indices."""
    fr = frames(path, up)
    s = arclen(path)
    rings = []
    for i, p in enumerate(path):
        t, nrm, bi = fr[i]
        r = radius(i, s[i])
        ring = []
        for j in range(sides):
            a = 2 * math.pi * j / sides + roll
            sx, sz = section(i, a) if section else (1.0, 1.0)
            off = nrm * (math.cos(a) * r * sz) + bi * (math.sin(a) * r * sx)
            pos = p + off
            ring.append(g.vert(pos, weight(i, s[i], pos)))
        rings.append(ring)

    def prm(i, j):
        a = 2 * math.pi * j / sides
        if param:
            return param(i, s[i], a)
        return ((s[i], j / sides), (0.0, 0.0))

    for i in range(len(path) - 1):
        for j in range(sides):
            k = (j + 1) % sides
            jj = j + 1  # the seam's corner keeps counting past the last side
            a, b, c, d = rings[i][j], rings[i + 1][j], rings[i + 1][k], rings[i][k]
            pa = [prm(i, j), prm(i + 1, j), prm(i + 1, jj), prm(i, jj)]
            g.quad(a, d, c, b, reg, [pa[0][0], pa[3][0], pa[2][0], pa[1][0]], [pa[0][1], pa[3][1], pa[2][1], pa[1][1]])
    for end, ok, sign in ((0, cap0, -1), (len(path) - 1, cap1, 1)):
        if not ok:
            continue
        t = fr[end][0]
        r = radius(end, s[end])
        tip = path[end] + t * sign * r * 0.6
        ti = g.vert(tip, weight(end, s[end], tip))
        pe = prm(end, 0)
        for j in range(sides):
            k = (j + 1) % sides
            if sign > 0:
                g.tri((rings[end][j], rings[end][k], ti), reg, (pe[0],) * 3, (pe[1],) * 3)
            else:
                g.tri((rings[end][k], rings[end][j], ti), reg, (pe[0],) * 3, (pe[1],) * 3)
    return rings


def blade(g, base, along, side, length, width, thick, reg, weight, n=4, curl=0.0, droop=0.0, twist=0.0, p2=(0.0, 0.0),
          tip_round=False):
    """A curved flat blade (a fin tuft, a feather, a plume) with a little thickness: from `base` along `along`, its
    flat face spanning `side`. width(t) -> half width at t (0 base .. 1 tip); curl bends it toward its face normal,
    droop toward -Z. Two-sided (top and bottom on their own vertices meet at the rim). Params: (t, across -1..1)."""
    along = along.normalized()
    side = (side - along * side.dot(along)).normalized()
    face = along.cross(side)
    ctr = []
    pos = Vector(base)
    d = along.copy()
    seg = length / n
    for i in range(n + 1):
        ctr.append((pos.copy(), d.copy()))
        rot = Matrix.Rotation(curl / n, 3, side) @ Matrix.Rotation(twist / n, 3, d)
        d = (rot @ d).normalized()
        d.z -= droop / n
        d.normalize()
        pos = pos + d * seg
    top, bot, rim_l, rim_r = [], [], [], []
    for i, (p, d) in enumerate(ctr):
        t = i / n
        sd = (side - d * side.dot(d)).normalized()
        fc = d.cross(sd)
        hw = width(t)
        th = thick * (1 - 0.7 * t)
        w = weight(t, p)
        rim_l.append(g.vert(p - sd * hw, w))
        rim_r.append(g.vert(p + sd * hw, w))
        top.append(g.vert(p + fc * th, w))
        bot.append(g.vert(p - fc * th, w))
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        P = lambda t, x: (t, x)
        Q = (p2, p2, p2, p2)
        # top: rim_l - top - rim_r
        g.quad(rim_l[i], rim_l[i + 1], top[i + 1], top[i], reg, [P(t0, -1), P(t1, -1), P(t1, 0), P(t0, 0)], Q)
        g.quad(top[i], top[i + 1], rim_r[i + 1], rim_r[i], reg, [P(t0, 0), P(t1, 0), P(t1, 1), P(t0, 1)], Q)
        g.quad(rim_r[i], rim_r[i + 1], bot[i + 1], bot[i], reg, [P(t0, 1), P(t1, 1), P(t1, 0), P(t0, 0)], Q)
        g.quad(bot[i], bot[i + 1], rim_l[i + 1], rim_l[i], reg, [P(t0, 0), P(t1, 0), P(t1, -1), P(t0, -1)], Q)
    return ctr


def cone(g, base, tip, r, sides, reg, w, bend=None, rings=1, p2=(0.0, 0.0)):
    """A (curved) cone from base to tip: a tooth, a claw, a spike."""
    pts = [Vector(base).lerp(Vector(tip), k / (rings + 1)) for k in range(rings + 2)]
    if bend is not None:
        L = (Vector(tip) - Vector(base)).length
        for k in range(1, rings + 2):
            f = k / (rings + 1)
            pts[k] = pts[k] + Vector(bend) * L * f * f
    fr = frames(pts)
    ringsv = []
    for k in range(rings + 1):
        t, nrm, bi = fr[k]
        rr = r * (1 - k / (rings + 1))
        ringsv.append([g.vert(pts[k] + nrm * math.cos(2 * math.pi * j / sides) * rr
                              + bi * math.sin(2 * math.pi * j / sides) * rr, w) for j in range(sides)])
    ti = g.vert(pts[-1], w)
    bc = g.vert(pts[0] - fr[0][0] * r * 0.3, w)
    for k in range(rings):
        for j in range(sides):
            q = (j + 1) % sides
            t0, t1 = k / (rings + 1), (k + 1) / (rings + 1)
            g.quad(ringsv[k][j], ringsv[k][q], ringsv[k + 1][q], ringsv[k + 1][j], reg,
                   [(t0, 0), (t0, 0), (t1, 0), (t1, 0)], [p2] * 4)
    tl = rings / (rings + 1)
    for j in range(sides):
        q = (j + 1) % sides
        g.tri((ringsv[-1][j], ringsv[-1][q], ti), reg, ((tl, 0), (tl, 0), (1, 0)), (p2,) * 3)
        g.tri((ringsv[0][q], ringsv[0][j], bc), reg, ((0, 0),) * 3, (p2,) * 3)


# ------------------------------------------------------------------ organic pieces: closed shapes fused by a remesh

def bm_ellipsoid(bm, center, radii, rot=(0, 0, 0), seg=20, rings=12):
    geom = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    vs = geom["verts"]
    m = Matrix.Translation(Vector(center)) @ Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") \
        @ Matrix.Rotation(rot[0], 4, "X") @ Matrix.Diagonal((radii[0], radii[1], radii[2], 1))
    bmesh.ops.transform(bm, matrix=m, verts=vs)


def bm_loft(bm, sections, sides=20):
    """A closed lofted solid: sections = [(center Vector, half width, half height, top bulge, bottom flat)], each
    ring in the XZ plane at its centre (the shape runs along Y). Superellipse-ish rings, capped."""
    rings = []
    for c, hw, hh, bulge, flat in sections:
        ring = []
        for j in range(sides):
            a = 2 * math.pi * j / sides
            ca, sa = math.cos(a), math.sin(a)
            x = hw * (abs(sa) ** 0.8) * (1 if sa >= 0 else -1)
            z = hh * (abs(ca) ** 0.85) * (1 if ca >= 0 else -1)
            if ca > 0:
                z *= 1 + bulge * (1 - abs(sa))
            else:
                z *= flat
            ring.append(bm.verts.new((c.x + x, c.y, c.z + z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for j in range(sides):
            k = (j + 1) % sides
            bm.faces.new((rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]))
    for ring, flip in ((rings[0], True), (rings[-1], False)):
        c = sum((vv.co for vv in ring), Vector()) / len(ring)
        cv = bm.verts.new(c)
        for j in range(sides):
            k = (j + 1) % sides
            bm.faces.new((ring[k], ring[j], cv) if not flip else (ring[j], ring[k], cv))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)


def bm_tube_solid(bm, path, radius, sides=10):
    """A closed tube along path for the remesh (radius(t) at t 0..1)."""
    fr = frames(path)
    rings = []
    for i, p in enumerate(path):
        t, nrm, bi = fr[i]
        r = radius(i / (len(path) - 1))
        rings.append([bm.verts.new(p + nrm * math.cos(2 * math.pi * j / sides) * r
                                   + bi * math.sin(2 * math.pi * j / sides) * r) for j in range(sides)])
    for i in range(len(rings) - 1):
        for j in range(sides):
            k = (j + 1) % sides
            bm.faces.new((rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]))
    for ring, flip in ((rings[0], True), (rings[-1], False)):
        c = sum((vv.co for vv in ring), Vector()) / len(ring)
        cv = bm.verts.new(c)
        for j in range(sides):
            k = (j + 1) % sides
            bm.faces.new((ring[k], ring[j], cv) if not flip else (ring[j], ring[k], cv))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)


def fuse(bm, voxel, target_tris, smooth_iter=6, smooth_factor=0.5, name="fuse"):
    """Union the closed shells in bm with a voxel remesh, smooth the creases a little, decimate to about
    target_tris. Returns (verts [Vector], tris [(i, j, k)])."""
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    rm = ob.modifiers.new("rm", "REMESH")
    rm.mode = "VOXEL"
    rm.voxel_size = voxel
    rm.adaptivity = 0.0
    sm = ob.modifiers.new("sm", "SMOOTH")
    sm.factor = smooth_factor
    sm.iterations = smooth_iter
    deps = bpy.context.evaluated_depsgraph_get()
    me1 = bpy.data.meshes.new_from_object(ob.evaluated_get(deps))
    faces = sum(len(p.vertices) - 2 for p in me1.polygons)
    ob.modifiers.clear()
    ob.data = me1
    dec = ob.modifiers.new("dec", "DECIMATE")
    dec.decimate_type = "COLLAPSE"
    dec.ratio = min(1.0, target_tris / max(faces, 1))
    dec.use_collapse_triangulate = True
    deps = bpy.context.evaluated_depsgraph_get()
    me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(deps))
    bm2 = bmesh.new()
    bm2.from_mesh(me2)
    bmesh.ops.triangulate(bm2, faces=bm2.faces)
    bm2.verts.ensure_lookup_table()
    verts = [vv.co.copy() for vv in bm2.verts]
    tris = [tuple(vv.index for vv in f.verts) for f in bm2.faces]
    bm2.free()
    bpy.data.objects.remove(ob)
    return verts, tris


def add_fused(g, verts, tris, reg_fn, weight_fn, param_fn=None):
    """Merge a fused piece into g. reg_fn(center, normal) -> region; weight_fn(pos) -> weights;
    param_fn(pos) -> ((u, v), (a, b))."""
    base = len(g.v)
    for p in verts:
        g.vert(p, weight_fn(p))
    for (i, j, k) in tris:
        a, b, c = verts[i], verts[j], verts[k]
        n = (b - a).cross(c - a)
        n = n.normalized() if n.length > 1e-12 else Vector((0, 0, 1))
        ctr = (a + b + c) / 3
        reg = reg_fn(ctr, n)
        if param_fn:
            pp = [param_fn(verts[x]) for x in (i, j, k)]
            g.tri((base + i, base + j, base + k), reg, [q[0] for q in pp], [q[1] for q in pp])
        else:
            g.tri((base + i, base + j, base + k), reg)


# ------------------------------------------------------------------ the Blender mesh, atlas and painter

def to_mesh(g, name):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in g.v], [], g.t)
    me.update()
    uv0 = me.uv_layers.new(name="UVMap")
    up1 = me.uv_layers.new(name="P1")
    up2 = me.uv_layers.new(name="P2")
    p1 = np.array(g.p1, dtype=np.float32).reshape(-1, 2)
    p2 = np.array(g.p2, dtype=np.float32).reshape(-1, 2)
    # from_pydata keeps triangle order and corner order
    up1.data.foreach_set("uv", p1.ravel())
    up2.data.foreach_set("uv", p2.ravel())
    attr = me.attributes.new("region", "INT", "FACE")
    attr.data.foreach_set("value", np.array(g.reg, dtype=np.int32))
    for p in me.polygons:
        p.use_smooth = True
    me.uv_layers.active = uv0
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def unwrap(ob, angle=62, margin=0.0035, scale_fn=None):
    """Smart-project the atlas (UVMap), optionally scaling islands by region first, then pack."""
    bpy.context.view_layer.objects.active = ob
    for o in bpy.context.scene.objects:
        o.select_set(o == ob)
    ob.data.uv_layers.active = ob.data.uv_layers["UVMap"]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin, area_weight=0.0,
                             correct_aspect=True, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    if scale_fn:
        # scale each face's corners about the face's own centre is wrong for islands; scale whole UV by region
        # weight instead: grow the important regions' islands before packing (pack keeps relative sizes)
        me = ob.data
        uv = np.zeros(len(me.loops) * 2, np.float32)
        me.uv_layers["UVMap"].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 3, 2)
        reg = np.zeros(len(me.polygons), np.int32)
        me.attributes["region"].data.foreach_get("value", reg)
        k = np.array([scale_fn(int(r)) for r in reg], np.float32)[:, None, None]
        uv = uv * k
        me.uv_layers["UVMap"].data.foreach_set("uv", uv.ravel())
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin=margin)
    bpy.ops.object.mode_set(mode="OBJECT")


def raster(ob, size=TEX):
    """Rasterise every triangle into atlas space; returns per-texel arrays (filled mask, region, P1, P2, position,
    normal), each (size, size, ...)."""
    me = ob.data
    n = len(me.polygons)
    uv = np.zeros(n * 6, np.float32)
    me.uv_layers["UVMap"].data.foreach_get("uv", uv)
    uv = uv.reshape(n, 3, 2)
    p1 = np.zeros(n * 6, np.float32)
    me.uv_layers["P1"].data.foreach_get("uv", p1)
    p1 = p1.reshape(n, 3, 2)
    p2 = np.zeros(n * 6, np.float32)
    me.uv_layers["P2"].data.foreach_get("uv", p2)
    p2 = p2.reshape(n, 3, 2)
    reg = np.zeros(n, np.int32)
    me.attributes["region"].data.foreach_get("value", reg)
    co = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    me.calc_loop_triangles()
    vn = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("normal", vn)
    vn = vn.reshape(-1, 3)
    lv = np.zeros(n * 3, np.int32)
    me.loops.foreach_get("vertex_index", lv)
    lv = lv.reshape(n, 3)
    filled = np.zeros((size, size), bool)
    R = np.full((size, size), -1, np.int32)
    P1 = np.zeros((size, size, 2), np.float32)
    P2 = np.zeros((size, size, 2), np.float32)
    POS = np.zeros((size, size, 3), np.float32)
    NRM = np.zeros((size, size, 3), np.float32)
    px = uv * size - 0.5
    for f in range(n):
        a, b, c = px[f]
        x0 = int(max(0, math.floor(min(a[0], b[0], c[0])) - 1))
        x1 = int(min(size - 1, math.ceil(max(a[0], b[0], c[0])) + 1))
        y0 = int(max(0, math.floor(min(a[1], b[1], c[1])) - 1))
        y1 = int(min(size - 1, math.ceil(max(a[1], b[1], c[1])) + 1))
        if x1 < x0 or y1 < y0:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1, dtype=np.float32), np.arange(y0, y1 + 1, dtype=np.float32))
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-12:
            continue
        l0 = ((b[1] - c[1]) * (xs - c[0]) + (c[0] - b[0]) * (ys - c[1])) / d
        l1 = ((c[1] - a[1]) * (xs - c[0]) + (a[0] - c[0]) * (ys - c[1])) / d
        l2 = 1 - l0 - l1
        eps = -0.02
        m = (l0 >= eps) & (l1 >= eps) & (l2 >= eps)
        if not m.any():
            continue
        yy = ys[m].astype(np.int32)
        xx = xs[m].astype(np.int32)
        w0, w1, w2 = l0[m][:, None], l1[m][:, None], l2[m][:, None]
        filled[yy, xx] = True
        R[yy, xx] = reg[f]
        P1[yy, xx] = w0 * p1[f, 0] + w1 * p1[f, 1] + w2 * p1[f, 2]
        P2[yy, xx] = w0 * p2[f, 0] + w1 * p2[f, 1] + w2 * p2[f, 2]
        i0, i1, i2 = lv[f]
        POS[yy, xx] = w0 * co[i0] + w1 * co[i1] + w2 * co[i2]
        nn = w0 * vn[i0] + w1 * vn[i1] + w2 * vn[i2]
        NRM[yy, xx] = nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-6)
    return filled, R, P1, P2, POS, NRM


def dilate(img, filled, steps=10):
    """Bleed the painted texels outward into the empty atlas so the islands' edges don't show seams."""
    img = img.copy()
    f = filled.copy()
    for _ in range(steps):
        acc = np.zeros_like(img)
        cnt = np.zeros(f.shape, np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            sf = np.roll(f, (dy, dx), axis=(0, 1))
            si = np.roll(img, (dy, dx), axis=(0, 1))
            add = sf & ~f
            acc[add] += si[add]
            cnt[add] += 1
        new = cnt > 0
        img[new] = acc[new] / cnt[new][:, None]
        f = f | new
    img[~f] = img[f].mean(axis=0)
    return img


def save_png(img, path):
    """img: (H, W, 3) linear-ish 0..1 sRGB values (we paint in sRGB), row 0 = v 0 (bottom)."""
    h, w, _ = img.shape
    rgba = np.concatenate([np.clip(img, 0, 1), np.ones((h, w, 1), np.float32)], axis=2)
    im = bpy.data.images.new(os.path.basename(path), w, h, alpha=False)
    im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(rgba.astype(np.float32).ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    return im


# ------------------------------------------------------------------ procedural patterns (numpy)

def hash2(ix, iy, seed=0):
    h = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF).astype(np.float32) / float(0xFFFFFF)


def hash3(ix, iy, iz, seed=0):
    h = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + iz.astype(np.int64) * 2246822519
         + seed * 1442695041) & 0xFFFFFFFF
    h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF).astype(np.float32) / float(0xFFFFFF)


def cells2(u, v, jitter=0.75, period_v=None, stagger=True, seed=0):
    """Cellular noise on a staggered grid (scales): returns F1, F2, the nearest feature's offset (du, dv) and its
    id. period_v wraps the v direction (a tube's angle)."""
    row0 = np.floor(u)
    F1 = np.full(u.shape, 9.0, np.float32)
    F2 = np.full(u.shape, 9.0, np.float32)
    DU = np.zeros(u.shape, np.float32)
    DV = np.zeros(u.shape, np.float32)
    ID = np.zeros(u.shape, np.float32)
    for dr in (-1, 0, 1):
        row = row0 + dr
        sh = (np.mod(row, 2) * 0.5) if stagger else 0.0
        col0 = np.floor(v - sh)
        for dc in (-1, 0, 1):
            col = col0 + dc
            colw = np.mod(col, period_v) if period_v else col
            ju = hash2(row, colw, seed) - 0.5
            jv = hash2(row, colw, seed + 7) - 0.5
            fu = row + 0.5 + ju * jitter
            fv = col + sh + 0.5 + jv * jitter
            du = u - fu
            dv = v - fv
            d = np.sqrt(du * du + dv * dv)
            closer = d < F1
            F2 = np.where(closer, F1, np.minimum(F2, d))
            DU = np.where(closer, du, DU)
            DV = np.where(closer, dv, DV)
            ID = np.where(closer, hash2(row, colw, seed + 13), ID)
            F1 = np.where(closer, d, F1)
    return F1, F2, DU, DV, ID


def cells3(p, scale, jitter=0.8, seed=0):
    """3D cellular noise: F1, F2, id."""
    q = p * scale
    base = np.floor(q)
    F1 = np.full(q.shape[:-1], 9.0, np.float32)
    F2 = np.full(q.shape[:-1], 9.0, np.float32)
    ID = np.zeros(q.shape[:-1], np.float32)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                c = base + np.array((dx, dy, dz), np.float32)
                jx = hash3(c[..., 0], c[..., 1], c[..., 2], seed) - 0.5
                jy = hash3(c[..., 0], c[..., 1], c[..., 2], seed + 5) - 0.5
                jz = hash3(c[..., 0], c[..., 1], c[..., 2], seed + 9) - 0.5
                f = c + 0.5 + np.stack((jx, jy, jz), -1) * jitter
                d = np.linalg.norm(q - f, axis=-1)
                closer = d < F1
                F2 = np.where(closer, F1, np.minimum(F2, d))
                ID = np.where(closer, hash3(c[..., 0], c[..., 1], c[..., 2], seed + 3), ID)
                F1 = np.where(closer, d, F1)
    return F1, F2, ID


def vnoise3(p, scale, seed=0):
    """Smooth value noise in 3D (0..1)."""
    q = p * scale
    b = np.floor(q)
    f = q - b
    f = f * f * (3 - 2 * f)
    out = np.zeros(q.shape[:-1], np.float32)
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                c = b + np.array((dx, dy, dz), np.float32)
                h = hash3(c[..., 0], c[..., 1], c[..., 2], seed)
                wx = f[..., 0] if dx else 1 - f[..., 0]
                wy = f[..., 1] if dy else 1 - f[..., 1]
                wz = f[..., 2] if dz else 1 - f[..., 2]
                out += h * wx * wy * wz
    return out


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


def ramp(t, stops):
    """Colour ramp: t (array) through [(pos, '#hex'), ...]."""
    t = np.clip(t, 0, 1)
    out = np.zeros(t.shape + (3,), np.float32)
    pos = [s[0] for s in stops]
    cols = [hexc(s[1]) for s in stops]
    out[...] = cols[0]
    for i in range(len(stops) - 1):
        a, b = pos[i], pos[i + 1]
        m = (t >= a) & (t <= b)
        k = ((t - a) / max(b - a, 1e-6))[m][:, None]
        out[m] = cols[i] * (1 - k) + cols[i + 1] * k
    out[t > pos[-1]] = cols[-1]
    return out


def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ rig and export

def rig(ob, bones, name):
    """An armature of flat bones (every bone a child of `root`, pointing +Y, roll 0: its rest axes are the world's),
    the mesh skinned to it from the Geo weights already in ob's vertex groups."""
    arm = bpy.data.armatures.new(name + "_rig")
    rg = bpy.data.objects.new(name + "_rig", arm)
    bpy.context.scene.collection.objects.link(rg)
    bpy.context.view_layer.objects.active = rg
    for o in bpy.context.scene.objects:
        o.select_set(o == rg)
    bpy.ops.object.mode_set(mode="EDIT")
    root = arm.edit_bones.new("root")
    root.head = (0, 0, 0)
    root.tail = (0, 0.3, 0)
    for bname, pos in bones:
        if bname == "root":
            continue
        b = arm.edit_bones.new(bname)
        b.head = tuple(pos)
        b.tail = (pos[0], pos[1] + 0.25, pos[2])
        b.roll = 0.0
        b.parent = root
        b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    mod = ob.modifiers.new("rig", "ARMATURE")
    mod.object = rg
    ob.parent = rg
    return rg


def weights_to_groups(ob, g, bone_names):
    groups = {b: ob.vertex_groups.new(name=b) for b in bone_names}
    for vi, w in enumerate(g.w):
        for b, x in norm_weights(w).items():
            groups[b].add([vi], x, "REPLACE")


def roblox(p):
    """Blender (x, y, z) -> Roblox (-x, z, y)."""
    return [round(-p[0], 4), round(p[2], 4), round(p[1], 4)]


def export_fbx(objs, path):
    for o in bpy.context.scene.objects:
        o.select_set(o in objs)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH", "ARMATURE"},
                             mesh_smooth_type="OFF", apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE",
                             global_scale=0.01, axis_forward="-Z", axis_up="Y", add_leaf_bones=False,
                             bake_anim=False, use_mesh_modifiers=False, primary_bone_axis="Y",
                             secondary_bone_axis="X", armature_nodetype="NULL", use_armature_deform_only=False)


def strip_params(ob):
    me = ob.data
    for nm in ("P1", "P2"):
        if nm in me.uv_layers:
            me.uv_layers.remove(me.uv_layers[nm])


def bounds(ob):
    co = np.zeros(len(ob.data.vertices) * 3, np.float32)
    ob.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    lo, hi = co.min(axis=0), co.max(axis=0)
    return lo, hi


def write_meta(path, meta):
    json.dump(meta, open(path, "w"), indent=1)
