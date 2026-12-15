"""The Art kit (the Arts overhaul, 2026-11-08, docs/ARTS_OVERHAUL.md): a second VFX mesh kit of smooth, well-made 3D
pieces the 14 Art owners build dramatic effects from. Runs inside headless Blender through tools/one_blender.sh:

  tools/one_blender.sh -P art/vfx/build_artkit.py      -> art/vfx/out/art_kit.fbx + art_kit.json
  tools/one_blender.sh -P art/vfx/artkit_sheet.py      -> art/vfx/out/art_kit_sheet.png (the contact sheet)

Uploaded as its own Model (art/vfx/upload.py --artkit), listed by tools/gen_vfx.py (VFXAssets.artkit, artPieces,
artSizes) and loaded by Systems/VFXKit.luau into the same ReplicatedStorage.EB_VFXKit folder as the old kit
(attribute EB_ArtReady), so FX.mesh("ak_torus", {...}) draws it like any kit piece. Every name starts with ak_.

Pieces are written in Roblox axes (X right, Y up, -Z forward) and turned into Blender's at the end, (x, y, z) ->
(-x, z, y), which the FBX export (axis_forward -Z, axis_up Y) turns back. "flat" = lies in XZ with its face up +Y;
"up" = its long axis +Y. A MeshPart is centred on its bounding box, so each piece's json "min" is its box corner
measured from the point it was built round (its anchor: a spike's base, a torus's centre...): anchor = box centre -
(min + size / 2). global_scale 0.01 because Roblox reads the FBX in centimetres: a template's Size comes in equal to
its natural size here (studs).

Normals: every face is shaded smooth and every hard edge is a real vertex split (flat-shaded pieces have every
triangle on its own vertices; the blade's cutting edge is two rows of vertices), so the normals written in the file
are the only thing that decides the look, whatever an importer does with smoothing groups. Exported with
mesh_smooth_type "OFF" (normals only, as the water kit, which imports smooth). Two-sided pieces carry a back layer
on separate vertices a hair (EPS) behind the front with reversed winding: Blender refuses a second face on the same
vertices, which is why build_vfx.py's double() added nothing. Every piece has UVs (U round or along, V across or
up; box-projected on the rocks) so FX.mesh's tex sheets and ForceField map onto it.
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
BUDGET = 12000
TAU = 2 * math.pi
EPS = 0.0025  # the back layer of a two-sided piece sits this far behind its front (natural units)
V = Vector
UP = V((0, 1, 0))
X = V((1, 0, 0))


# ------------------------------------------------------------------ small maths

def lerp(a, b, t):
    return a + (b - a) * t


def smoothstep(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


def pchip(points):
    """A smooth curve through [(x, y), ...] that never overshoots its points (monotone cubic Hermite)."""
    xs = [p[0] for p in points]
    ys = [p[1] for p in points]
    n = len(xs)
    h = [xs[i + 1] - xs[i] for i in range(n - 1)]
    d = [(ys[i + 1] - ys[i]) / h[i] for i in range(n - 1)]
    m = [d[0]] + [0.0] * (n - 2) + [d[-1]]
    for i in range(1, n - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(x):
        if x <= xs[0]:
            return ys[0]
        if x >= xs[-1]:
            return ys[-1]
        i = 0
        while xs[i + 1] < x:
            i += 1
        t = (x - xs[i]) / h[i]
        t2, t3 = t * t, t * t * t
        return ((2 * t3 - 3 * t2 + 1) * ys[i] + (t3 - 2 * t2 + t) * h[i] * m[i]
                + (-2 * t3 + 3 * t2) * ys[i + 1] + (t3 - t2) * h[i] * m[i + 1])
    return f


def polyline(points):
    """An arc-length sampler of a dense polyline: f(v) for v in 0..1."""
    acc = [0.0]
    for a, b in zip(points, points[1:]):
        acc.append(acc[-1] + (b - a).length)
    total = acc[-1]

    def f(v):
        s = min(max(v, 0.0), 1.0) * total
        i = 0
        while i < len(acc) - 2 and acc[i + 1] < s:
            i += 1
        seg = acc[i + 1] - acc[i]
        return points[i].lerp(points[i + 1], (s - acc[i]) / seg if seg > 0 else 0.0)
    return f


def curl_path(length, heading, drift=None, steps=240):
    """A path from the origin that starts heading up (+Y) and turns toward +X as heading(s) (radians, s 0..1) grows;
    drift(s) pushes it along Z so a curl winds past itself instead of through itself."""
    p = V((0, 0, 0))
    pts = [p.copy()]
    for i in range(steps):
        a = heading((i + 0.5) / steps)
        p = p + V((math.sin(a), math.cos(a), 0)) * (length / steps)
        pts.append(p.copy())
    if drift:
        pts = [q + V((0, 0, drift(i / steps))) for i, q in enumerate(pts)]
    return polyline(pts)


def bezier(p0, p1, p2, t):
    return p0 * (1 - t) ** 2 + p1 * (2 * (1 - t) * t) + p2 * (t * t)


def bezier_tangent(p0, p1, p2, t):
    return ((p1 - p0) * (2 * (1 - t)) + (p2 - p1) * (2 * t)).normalized()


def face_normal(pts):
    """Newell's normal (its length is twice the polygon's area)."""
    n = V((0, 0, 0))
    for i, p in enumerate(pts):
        q = pts[(i + 1) % len(pts)]
        n.x += (p.y - q.y) * (p.z + q.z)
        n.y += (p.z - q.z) * (p.x + q.x)
        n.z += (p.x - q.x) * (p.y + q.y)
    return n


def vertex_normals(verts, faces):
    acc = [V((0, 0, 0)) for _ in verts]
    for f in faces:
        n = face_normal([verts[i] for i in f])
        for i in f:
            acc[i] += n
    return [a.normalized() if a.length > 1e-12 else UP.copy() for a in acc]


def signed_volume(verts, faces):
    vol = 0.0
    for f in faces:
        a = verts[f[0]]
        for i in range(1, len(f) - 1):
            vol += a.dot(verts[f[i]].cross(verts[f[i + 1]]))
    return vol / 6


# ------------------------------------------------------------------ geometry

class Geo:
    """A piece's polygons in Roblox axes: vertices, faces (vertex indices) and each face's corner UVs (or None:
    box-projected later). flat: every triangle gets its own vertices (faceted)."""

    def __init__(self, flat=False):
        self.v = []
        self.f = []
        self.flat = flat
        self.extra = {}

    def add(self, verts, faces, uvs=None, closed=False, two_sided=False, eps=EPS):
        """closed: a watertight part, turned outward by its signed volume. two_sided: a sheet; a reversed copy is
        laid a hair behind it on its own vertices."""
        verts = [V(p) for p in verts]
        faces = [tuple(f) for f in faces]
        uvs = [tuple(u) if u else None for u in uvs] if uvs else [None] * len(faces)
        if closed and signed_volume(verts, faces) < 0:
            faces = [f[::-1] for f in faces]
            uvs = [u[::-1] if u else None for u in uvs]
        base = len(self.v)
        self.v += verts
        self.f += [(tuple(base + i for i in f), u) for f, u in zip(faces, uvs)]
        if two_sided:
            ns = vertex_normals(verts, faces)
            base = len(self.v)
            self.v += [p - n * eps for p, n in zip(verts, ns)]
            self.f += [(tuple(base + i for i in f[::-1]), u[::-1] if u else None) for f, u in zip(faces, uvs)]
        return self

    def apply(self, fn):
        self.v = [fn(p) for p in self.v]
        return self

    def bounds(self):
        lo = V([min(p[i] for p in self.v) for i in range(3)])
        hi = V([max(p[i] for p in self.v) for i in range(3)])
        return lo, hi


def per_vertex_uvs(faces, uvv):
    return [tuple(uvv[i] for i in f) for f in faces]


def loft(rings, closed=True, start=None, end=None, wrap=False, vs=None, u_tiles=1.0):
    """Quads between consecutive rings (lists of Vector, all the same length). closed: each ring wraps round.
    start/end: a pole the first/last ring fans into (None: left open). wrap: the last ring joins the first (a torus).
    UVs: U round the ring (0..u_tiles), V along the rings (vs, default 0..1). The winding is outward for rings that
    run counter-clockwise round their direction of travel."""
    K, n = len(rings[0]), len(rings)
    if vs is None:
        vs = [i / (n if wrap else max(n - 1, 1)) for i in range(n)]
    verts = [p for ring in rings for p in ring]
    cols = K if closed else K - 1
    us = [u_tiles * k / cols for k in range(cols + 1)]
    faces, uvs = [], []
    for i in range(n if wrap else n - 1):
        j = (i + 1) % n
        v0, v1 = vs[i], (vs[j] if j > 0 else 1.0)
        for k in range(cols):
            k2 = (k + 1) % K
            faces.append((i * K + k, i * K + k2, j * K + k2, j * K + k))
            uvs.append(((us[k], v0), (us[k + 1], v0), (us[k + 1], v1), (us[k], v1)))
    if start is not None:
        p = len(verts)
        verts.append(V(start))
        for k in range(cols):
            k2 = (k + 1) % K
            faces.append((k2, k, p))
            uvs.append(((us[k + 1], vs[0]), (us[k], vs[0]), ((us[k] + us[k + 1]) / 2, 0.0)))
    if end is not None:
        p = len(verts)
        verts.append(V(end))
        b = (n - 1) * K
        for k in range(cols):
            k2 = (k + 1) % K
            faces.append((b + k, b + k2, p))
            uvs.append(((us[k], vs[-1]), (us[k + 1], vs[-1]), ((us[k] + us[k + 1]) / 2, 1.0)))
    return verts, faces, uvs


def frames(spine, up=None):
    """Parallel-transport frames (tangent, normal, binormal) along a spine: rings don't twist on their own."""
    n = len(spine)
    ts = [(spine[min(i + 1, n - 1)] - spine[max(i - 1, 0)]).normalized() for i in range(n)]
    up = up or UP
    nrm = up - ts[0] * up.dot(ts[0])
    if nrm.length < 1e-6:
        alt = X if abs(ts[0].x) < 0.9 else V((0, 0, 1))
        nrm = alt - ts[0] * alt.dot(ts[0])
    ns = [nrm.normalized()]
    for i in range(1, n):
        m = ts[i - 1].rotation_difference(ts[i]) @ ns[-1]
        ns.append((m - ts[i] * m.dot(ts[i])).normalized())
    return [(t, nn, t.cross(nn)) for t, nn in zip(ts, ns)]


def tube(spine, sides, radius, section=None, twist=None, start=None, end=None, up=None, vs=None, u_tiles=1.0):
    """Rings round a spine. radius(i) -> r at spine point i; section(i, a) -> (x, y), the ring's shape in units of r
    at angle a (default a circle); twist(i) -> the ring's roll in radians (shape and vertices turn together, so lobes
    wind round as clean spirals). start/end: None (open), a Vector (a pole the ring fans into: a needle tip),
    "round" (a soft dome past the end) or "flat" (a flat cap on its own vertices: a hard rim)."""
    fr = frames(spine, up)
    rings = []
    for i, (c, (_t, nn, bb)) in enumerate(zip(spine, fr)):
        r = radius(i)
        tw = twist(i) if twist else 0.0
        ct, st = math.cos(tw), math.sin(tw)
        ring = []
        for k in range(sides):
            a = TAU * k / sides
            x, y = section(i, a) if section else (math.cos(a), math.sin(a))
            x, y = x * ct - y * st, x * st + y * ct
            ring.append(c + (nn * x + bb * y) * r)
        rings.append(ring)
    vs = list(vs) if vs else [i / max(len(spine) - 1, 1) for i in range(len(spine))]
    poles, flats = [None, None], []
    for which, spec in ((0, start), (1, end)):
        if spec is None:
            continue
        i = 0 if which == 0 else len(spine) - 1
        out = fr[i][0] * (-1 if which == 0 else 1)
        if isinstance(spec, Vector):
            poles[which] = spec
        elif spec == "round":
            r = radius(i)
            extra = [spine[i] + (p - spine[i]) * 0.72 + out * (r * 0.45) for p in rings[i]]
            poles[which] = spine[i] + out * (r * 0.8)
            if which == 0:
                rings.insert(0, extra)
                vs.insert(0, vs[0])
            else:
                rings.append(extra)
                vs.append(vs[-1])
        elif spec == "flat":
            flats.append(which)
    verts, faces, uvs = loft(rings, closed=True, start=poles[0], end=poles[1], vs=vs, u_tiles=u_tiles)
    for which in flats:
        ring = rings[0] if which == 0 else rings[-1]
        base, K = len(verts), len(ring)
        verts += [p.copy() for p in ring]
        verts.append(sum(ring, V((0, 0, 0))) / K)
        for k in range(K):
            k2 = (k + 1) % K
            faces.append((base + k2, base + k, base + K) if which == 0 else (base + k, base + k2, base + K))
            uvs.append(None)
    return verts, faces, uvs


# ------------------------------------------------------------------ the pieces (Roblox axes)

def torus(minor, nv):
    """A torus lying flat, major radius 0.5: shockwave bands, halos, rings racing out."""
    R, nu = 0.5, 32
    rings = []
    for i in range(nu):
        a = TAU * i / nu
        d = V((math.cos(a), 0, math.sin(a)))
        rings.append([d * R + (d * math.cos(TAU * k / nv) + UP * math.sin(TAU * k / nv)) * minor for k in range(nv)])
    return Geo().add(*loft(rings, wrap=True), closed=True)


def arc():
    """Half a torus standing up: feet at x = -0.5 and 0.5 on y = 0, top at y = 0.5 (field lines, magnetic arcs)."""
    R = 0.5
    spine = [V((R * math.cos(math.pi * i / 24), R * math.sin(math.pi * i / 24), 0)) for i in range(25)]
    return Geo().add(*tube(spine, 8, lambda i: 0.08, start="round", end="round", up=V((0, 0, 1))), closed=True)


def blade():
    """A thick crescent blade lying flat: a 160 degree arc bulging toward -Z, its outer edge sharp (two rows of
    vertices, so the normals don't round it off), its inner spine full and round, needle points at both ends."""
    R, W, T, sweep, n = 0.5, 0.18, 0.1, math.radians(160), 23
    thetas = [0.0, 0.4 * math.pi, 0.7 * math.pi, math.pi, 1.3 * math.pi, 1.6 * math.pi, TAU]
    rings, vs = [], []
    for i in range(1, n + 1):
        u = i / (n + 1)
        a = -sweep / 2 + sweep * u
        out = V((math.sin(a), 0, -math.cos(a)))
        s = math.sin(math.pi * u)
        w, t = W * s ** 0.85, T * s ** 0.9
        ring = []
        for th in thetas:
            x = (1 - math.cos(th)) / 2  # 0 at the edge, 1 at the spine
            ring.append(out * (R - w * x) + UP * (0.5 * t * math.sin(th) * x ** 0.55))
        rings.append(ring)
        vs.append(u)
    tips = [V((math.sin(a), 0, -math.cos(a))) * R for a in (-sweep / 2, sweep / 2)]
    return Geo().add(*loft(rings, closed=False, start=tips[0], end=tips[1], vs=vs), closed=True)


def slash():
    """A wide thin crescent band lying flat: 220 degrees bulging toward -Z, widest in the middle, a soft ridge
    along it, tapering to points. U from the tail (-X end) to the head (+X end), V from the inner edge (0) to the
    outer (1), like the old fx_crescent. Two-sided."""
    R, W, sweep, n = 0.5, 0.25, math.radians(220), 32
    verts, uvv = [], []
    for j in range(n + 1):
        u = j / n
        a = -sweep / 2 + sweep * u
        out = V((math.sin(a), 0, -math.cos(a)))
        if j in (0, n):
            verts.append(out * R)
            uvv.append((u, 1.0))
            continue
        s = math.sin(math.pi * u)
        w = W * s ** 0.8
        verts += [out * (R - w), out * (R - w * 0.45) + UP * (0.018 * s), out * R]
        uvv += [(u, 0.0), (u, 0.55), (u, 1.0)]

    def ci(j, r):
        return 1 + (j - 1) * 3 + r
    last = len(verts) - 1
    faces = [(0, ci(1, 1), ci(1, 0)), (0, ci(1, 2), ci(1, 1))]
    for j in range(1, n - 1):
        for r in range(2):
            faces.append((ci(j, r), ci(j, r + 1), ci(j + 1, r + 1), ci(j + 1, r)))
    faces += [(last, ci(n - 1, 0), ci(n - 1, 1)), (last, ci(n - 1, 1), ci(n - 1, 2))]
    return Geo().add(verts, faces, per_vertex_uvs(faces, uvv), two_sided=True)


def spike():
    """A straight sharp six-sided spike, base radius 0.12 at y = 0, tip at y = 1, its facets a little uneven."""
    rng = random.Random(61)

    def ring(r, y, jit, phase):
        out = []
        for k in range(6):
            a = TAU * k / 6 + phase + rng.uniform(-0.12, 0.12)
            rr = r * (1 + rng.uniform(-jit, jit))
            out.append(V((rr * math.cos(a), y + rng.uniform(-0.01, 0.01), rr * math.sin(a))))
        return out
    base = ring(0.12, 0.0, 0.1, 0.0)
    mid = ring(0.09, 0.3, 0.12, 0.38)
    tip = V((rng.uniform(-0.012, 0.012), 1.0, rng.uniform(-0.012, 0.012)))
    verts, faces, uvs = loft([base, mid], end=tip)
    faces.append(tuple(range(5, -1, -1)))
    uvs.append(None)
    return Geo(flat=True).add(verts, faces, uvs, closed=True)


def bent_cone(length, bend_deg, r0, sides, ss, power, section=None):
    """A cone on an arc that starts up +Y and bends toward -Z through bend_deg: horns, fangs, teeth."""
    th = math.radians(bend_deg)
    rho = length / th

    def pt(s):
        return V((0, rho * math.sin(s * th), -rho * (1 - math.cos(s * th))))
    spine = [pt(s) for s in ss]
    return tube(spine, sides, lambda i: r0 * (1 - ss[i]) ** power, section=section, start="flat", end=pt(1.0),
                up=X, vs=ss)


def horn():
    """A curved horn: up +Y, bending toward -Z through 50 degrees, eight sides, base radius 0.12."""
    return Geo().add(*bent_cone(1.0, 50, 0.12, 8, [0, 0.2, 0.4, 0.58, 0.74, 0.87], 0.85), closed=True)


def fang():
    """A curved tooth: up +Y, bending toward -Z through 28 degrees, its section an oval longer front to back."""
    return Geo().add(*bent_cone(1.0, 28, 0.2, 6, [0, 0.2, 0.42, 0.62, 0.8], 0.75,
                                section=lambda i, a: (0.72 * math.cos(a), math.sin(a))), closed=True)


FLAME_VS = [0.012, 0.045, 0.1, 0.19, 0.3, 0.42, 0.54, 0.66, 0.77, 0.87, 0.94, 0.98]


def tongue(path, prof, radius, twist_deg, lobes, K=10, vs=FLAME_VS, flat=None):
    """A flame tongue along path(v) (v 0..1, base to tip): its radius radius * prof(v), its section lobed
    (lobes: (order, amplitude at the base, at the tip, phase)), flattened by flat(v) (1 round, 0.6 a blade of
    flame) and twisted twist_deg from base to tip, so the flat side turns round as it rises (a twisting ribbon)."""
    rad = pchip(prof)
    tw = math.radians(twist_deg)

    def section(i, a):
        v = vs[i]
        m = 1.0
        for order, a0, a1, ph in lobes:
            m += lerp(a0, a1, v) * math.cos(order * a + ph)
        return m * math.cos(a), m * math.sin(a) * (flat(v) if flat else 1.0)
    spine = [path(v) for v in vs]
    return tube(spine, K, lambda i: radius * rad(vs[i]), section=section, twist=lambda i: tw * vs[i],
                start=path(0.0), end=path(1.0), up=X, vs=vs)


def fit_height(g, h=1.0):
    """Scale uniformly so the piece's height is h, its lowest point on y = 0."""
    lo, hi = g.bounds()
    k = h / (hi.y - lo.y)
    return g.apply(lambda p: V((p.x * k, (p.y - lo.y) * k, p.z * k)))


def flame_a():
    """Tall and thin: a round bulb, a pinched waist, a second swell, then a long needle tip; it sways in an S and
    the tip flicks over to +X; above the bulb it flattens into a blade of flame that twists 170 degrees."""
    def path(v):
        return V((0.07 * math.sin(math.pi * 1.35 * v) + 0.13 * v ** 3, v, 0.05 * math.sin(math.pi * v)))
    prof = [(0, 0), (0.012, 0.35), (0.045, 0.65), (0.1, 0.88), (0.2, 1.0), (0.3, 0.93), (0.42, 0.72), (0.54, 0.74),
            (0.66, 0.6), (0.77, 0.43), (0.87, 0.26), (0.94, 0.12), (0.98, 0.05), (1, 0)]
    g = Geo().add(*tongue(path, prof, 0.2, 170, [(3, 0.03, 0.26, 0.0), (2, 0.02, 0.12, 1.3)],
                          flat=lambda v: 1 - 0.42 * smoothstep(v / 0.55)), closed=True)
    return fit_height(g)


def flame_b():
    """Fat and forked: a broad bulb whose top pinches into two tips, the taller leaning +X, the shorter -X. The
    trunk's top ring splits into two rings that share a raised saddle (one closed smooth surface, no seams)."""
    K, R = 12, 0.3
    tvs = [0.03, 0.09, 0.17, 0.26, 0.35]
    trad = [0.52, 0.84, 1.0, 0.92, 0.76]
    ytop = tvs[-1]
    rings = []
    for v, rr in zip(tvs, trad):
        tw = math.radians(-80) * (1 - v / ytop)  # the lower trunk twisted, the top ring square to the fork
        pinch = smoothstep((v - 0.17) / 0.18)
        ring = []
        for k in range(K):
            a = TAU * k / K
            m = rr * (1 + 0.06 * math.cos(3 * a)) * (1 + 0.3 * pinch * math.cos(2 * a))
            ring.append(V((R * m * math.cos(a + tw), v, -R * m * math.sin(a + tw))))
        rings.append(ring)
    verts, faces, _ = loft(rings, start=V((0, 0, 0)))
    top = [(len(rings) - 1) * K + k for k in range(K)]
    crotch = len(verts)
    verts.append(V((0, ytop + 0.05, 0)))
    legs = (  # side, the top-ring vertices it takes, Bezier control and tip, ring stations, thickness
        (1, [9, 10, 11, 0, 1, 2, 3], V((0.3, 0.64, 0.0)), V((0.13, 1.0, 0.05)), [0.15, 0.35, 0.55, 0.75, 0.9], 1.0),
        (-1, [3, 4, 5, 6, 7, 8, 9], V((-0.33, 0.56, -0.02)), V((-0.37, 0.82, -0.07)), [0.2, 0.45, 0.7, 0.88], 0.9),
    )
    for side, order, ctrl, tip, ws, scale in legs:
        base_ids = [top[k] for k in order] + [crotch]
        p0 = V((0.15 * side, ytop, 0))  # the two tongues' roots just touch at the saddle (radius 0.15)
        ang = []
        for vid in base_ids:  # each base vertex's angle round the leg in the frame N = +X, B = -Z
            d = verts[vid] - p0
            a = math.atan2(-d.z, d.x)
            while ang and a < ang[-1]:
                a += TAU
            ang.append(a)
        even = [ang[0] + TAU * m / 8 for m in range(8)]
        leg_r = pchip([(0, 0.15), (0.3, 0.13), (0.6, 0.085), (0.85, 0.035), (1, 0.0)])
        prev = base_ids
        for w in ws:
            c = bezier(p0, ctrl, tip, w)
            t = bezier_tangent(p0, ctrl, tip, w)
            nn = (X - t * X.dot(t)).normalized()
            bb = t.cross(nn)
            tw = math.radians(70) * w * side
            blend = smoothstep(w / 0.5)
            ids = []
            for m in range(8):
                a = lerp(ang[m], even[m], blend) + tw
                rr = leg_r(w) * scale * (1 + 0.08 * math.cos(3 * a))
                ids.append(len(verts))
                verts.append(c + (nn * math.cos(a) + bb * math.sin(a)) * rr)
            for m in range(8):
                m2 = (m + 1) % 8
                faces.append((prev[m], prev[m2], ids[m2], ids[m]))
            prev = ids
        tid = len(verts)
        verts.append(tip)
        for m in range(8):
            faces.append((prev[m], prev[(m + 1) % 8], tid))
    return fit_height(Geo().add(verts, faces, None, closed=True))


def flame_c():
    """Strongly curled: rises straight from its bulb, then the upper half curls over toward +X like a breaking wave,
    the tip hooking down; twisted 200 degrees."""
    path = curl_path(1.45, lambda s: math.radians(175) * smoothstep((s - 0.2) / 0.8) ** 1.1,
                     drift=lambda s: -0.14 * s * s)
    prof = [(0, 0), (0.012, 0.36), (0.045, 0.66), (0.1, 0.89), (0.18, 1.0), (0.28, 0.92), (0.4, 0.8), (0.52, 0.68),
            (0.64, 0.56), (0.75, 0.43), (0.85, 0.29), (0.93, 0.15), (0.98, 0.06), (1, 0)]
    g = Geo().add(*tongue(path, prof, 0.22, 200, [(3, 0.04, 0.24, 0.4), (2, 0.03, 0.14, 2.2)],
                          flat=lambda v: 1 - 0.35 * smoothstep(v / 0.5)), closed=True)
    return fit_height(g)


def wisp():
    """A ghost-flame wisp: a round teardrop head at the bottom whose tail rises, curls over toward +X and winds
    round past itself (it drifts along Z as it curls). Fits a unit box."""
    L, R = 1.4, 0.21
    path = curl_path(L, lambda s: 4.5 * s ** 2.1, drift=lambda s: 0.26 * s * s)
    sh = R / L
    vs = [0.03, 0.075, 0.15, 0.22, 0.3, 0.39, 0.48, 0.57, 0.66, 0.75, 0.84, 0.92]

    def rad(i):
        v = vs[i]
        if v < sh:
            return R * math.sqrt(max(0.0, 1 - (1 - v / sh) ** 2))
        return R * (1 - (v - sh) / (1 - sh)) ** 1.25
    tw = math.radians(120)
    verts, faces, uvs = tube([path(v) for v in vs], 10, rad,
                             section=lambda i, a: (math.cos(a) * (1 + 0.06 * math.cos(2 * a)), 0.82 * math.sin(a)),
                             twist=lambda i: tw * vs[i], start=path(0.0), end=path(1.0), up=X, vs=vs)
    g = Geo().add(verts, faces, uvs, closed=True)
    lo, hi = g.bounds()
    k = 1.0 / max(hi - lo)
    return g.apply(lambda p: V((p.x * k, (p.y - lo.y) * k, p.z * k)))


def feather():
    """A feather, quill at y = 0 and tip at y = 1: a slightly cupped leaf-shaped vane in the XY plane (faces +-Z),
    the trailing side (+X) wider with three notches cut in it, two-sided, and a thin rachis tube down its middle."""
    g = Geo()
    v0 = 0.16  # the bare quill below the vane
    ts = [0.0, 0.12, 0.25, 0.35, 0.45, 0.55, 0.63, 0.71, 0.79, 0.87, 0.94]
    notch = {3: (0.5, 0.03), 6: (0.55, 0.03), 8: (0.6, 0.025)}  # row: (trailing width kept, how far the cut slopes)
    leaf = pchip([(0, 0.4), (0.12, 0.72), (0.26, 0.92), (0.4, 1.0), (0.55, 0.96), (0.7, 0.82), (0.82, 0.62),
                  (0.9, 0.42), (0.95, 0.27), (1.0, 0.0)])

    def bend(y):
        return 0.055 * y * y

    def cup(dx):
        return 0.25 * dx * dx
    verts, uvv = [], []
    for ri, t in enumerate(ts):
        y = v0 + (1 - v0) * t
        cx = bend(y)
        wl, wt = 0.07 * leaf(t), 0.13 * leaf(t)
        keep, rise = notch.get(ri, (1.0, 0.0))
        for dx, dy in ((-wl, 0.0), (0.0, 0.0), (0.45 * wt * keep, 0.5 * rise), (wt * keep, rise)):
            verts.append(V((cx + dx, y + dy, cup(dx))))
            uvv.append((0.5 + dx / 0.3, t))
    tip = len(verts)
    verts.append(V((bend(1.0), 1.0, 0.0)))
    uvv.append((0.5, 1.0))
    faces = []
    for ri in range(len(ts) - 1):
        a, b = ri * 4, (ri + 1) * 4
        for c in range(3):
            faces.append((a + c, a + c + 1, b + c + 1, b + c))
    a = (len(ts) - 1) * 4
    for c in range(3):
        faces.append((a + c, a + c + 1, tip))
    g.add(verts, faces, per_vertex_uvs(faces, uvv), two_sided=True)
    ys = [0.0, 0.16, 0.35, 0.55, 0.75, 0.9]
    spine = [V((bend(y), y, 0)) for y in ys]
    g.add(*tube(spine, 5, lambda i: lerp(0.016, 0.006, ys[i] / 0.9), start="flat", end=V((bend(0.99), 0.99, 0)),
                up=X, vs=ys), closed=True)
    return g


def wing():
    """A bird's wing (a right wing): root at the origin, span along +X to x = 1, leading edge toward -Z, its upper
    side +Y, gently cambered and drooping toward the tip. The inner wing (its trailing edge cut into secondary
    feather tips), a covert layer over its front, and seven long primary fingers fanning out at the tip, the outer
    ones slotted apart. Every layer two-sided and stacked a little apart so overlaps never fight."""
    g = Geo()
    wrist = 0.42

    def camber(x, z):
        zc = 0.08 + 0.05 * x
        return 0.05 * max(0.0, 1 - ((z - zc) / 0.34) ** 2) - 0.08 * x * x

    def le(x):  # the arm's leading edge, forward to the wrist, then the hand's edge running back toward the tip
        if x <= wrist:
            return -0.05 - 0.06 * (x / wrist) ** 0.8
        return -0.11 + 0.15 * (x - wrist)

    def te(x):
        return 0.30 - 0.04 * min(x, wrist) / wrist

    def sheet(xs, rows, z_of, lift):
        verts, uvv, faces = [], [], []
        n = len(rows)
        for j, x in enumerate(xs):
            for i, f in enumerate(rows):
                z = z_of(j, x, f)
                verts.append(V((x, camber(x, z) + lift, z)))
                uvv.append((x, f))
        for j in range(len(xs) - 1):
            for i in range(n - 1):
                a, b = j * n + i, (j + 1) * n + i
                faces.append((a, b, b + 1, a + 1))
        g.add(verts, faces, per_vertex_uvs(faces, uvv), two_sided=True)

    # seven primaries fanning from the hand, the outermost (0) leading, each finger a little higher than the one
    # outside it; wide and overlapping at their roots, narrowed (emarginated) toward the tips so the outer ones
    # stand apart as slotted fingers
    pw = pchip([(0, 0.085), (0.25, 0.1), (0.5, 0.098), (0.64, 0.074), (0.78, 0.064), (0.88, 0.056), (0.96, 0.036),
                (1.0, 0.0)])
    lengths = [0.54, 0.54, 0.52, 0.48, 0.43, 0.38, 0.33]
    for i in range(7):
        f = i / 6
        base = V((lerp(0.5, wrist, f), 0, lerp(-0.09, 0.04, f)))
        ang = math.radians(lerp(-7, 74, f))
        L = lengths[i]
        d = V((math.cos(ang), 0, math.sin(ang)))
        perp = V((-math.sin(ang), 0, math.cos(ang)))  # toward the trailing side
        ts = [0.0, 0.2, 0.4, 0.6, 0.76, 0.88, 0.96]
        verts, uvv = [], []
        for t in ts:
            c = base + d * (L * t) + perp * (0.04 * t * t)
            w = pw(t)
            for k, off in enumerate((-0.4 * w, 0.0, 0.6 * w)):
                p = c + perp * off
                p.y = camber(p.x, p.z) + 0.006 * i
                verts.append(p)
                uvv.append((k / 2, t))
        tipp = base + d * L + perp * 0.04
        tipp.y = camber(tipp.x, tipp.z) + 0.006 * i
        tip = len(verts)
        verts.append(tipp)
        uvv.append((0.5, 1.0))
        faces = []
        for r in range(len(ts) - 1):
            a, b = r * 3, (r + 1) * 3
            faces += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 2, a + 2)]
        a = (len(ts) - 1) * 3
        faces += [(a, tip, a + 1), (a + 1, tip, a + 2)]
        g.add(verts, faces, per_vertex_uvs(faces, uvv), two_sided=True)

    # the arm: leading edge to its trailing edge, cut into rounded secondary feather tips (a notch every 4 columns)
    scallop = [0.0, -0.012, -0.04, -0.012]
    xs = [(wrist + 0.03) * j / 12 for j in range(13)]

    def inner_z(j, x, f):
        return lerp(le(min(x, wrist)), te(x) + scallop[j % 4], f)
    sheet(xs, [0.0, 0.4, 0.75, 1.0], inner_z, 0.045)

    # the covert layer: over the front of the arm and the primaries' roots, its own row of rounded feather tips
    xc = [0.52 * j / 8 for j in range(9)]

    def covert_z(j, x, f):
        front = le(x) - 0.006
        back = front + 0.5 * (te(x) - le(min(x, wrist))) + 0.8 * scallop[j % 4]
        return lerp(front, back, f)
    sheet(xc, [0.0, 0.5, 1.0], covert_z, 0.06)

    lo, hi = g.bounds()
    k = 1.0 / hi.x
    return g.apply(lambda p: p * k)


def helix():
    """A thick tube wound two turns round +Y: helix radius 0.5, tube radius 0.05, from y = 0 to y = 1."""
    n = 41
    spine = [V((0.5 * math.cos(2 * TAU * i / (n - 1)), i / (n - 1), 0.5 * math.sin(2 * TAU * i / (n - 1))))
             for i in range(n)]
    return Geo().add(*tube(spine, 8, lambda i: 0.05, start="round", end="round"), closed=True)


def funnel():
    """A tornado funnel shell: an open cone from radius 0.12 at y = 0 to 0.5 at y = 1, three ridges winding 0.9 of a
    turn round it (the grid twists with them, so each ridge runs along a clean column of vertices). Two-sided.
    U round (one repeat per ridge), V up."""
    K, M, turns = 18, 11, 0.9
    ridge = [1.0, 0.45, 0.1, 0.0, 0.1, 0.45]
    rings = []
    for i in range(M + 1):
        v = i / M
        r = 0.12 + 0.38 * v ** 1.6
        amp = 0.16 * (0.6 + 0.4 * v)
        rings.append([V((r * (1 + amp * ridge[k % 6]) * math.cos(TAU * k / K + TAU * turns * v), v,
                         r * (1 + amp * ridge[k % 6]) * math.sin(TAU * k / K + TAU * turns * v))) for k in range(K)])
    return Geo().add(*loft(rings, u_tiles=3), two_sided=True)


def dome():
    """A smooth hemisphere shell, radius 0.5, open at the bottom (y = 0). Two-sided. U round, V up."""
    K, M = 24, 8
    rings = []
    for j in range(M):
        phi = (math.pi / 2) * j / M
        rings.append([V((0.5 * math.cos(phi) * math.cos(TAU * k / K), 0.5 * math.sin(phi),
                         0.5 * math.cos(phi) * math.sin(TAU * k / K))) for k in range(K)])
    verts, faces, uvs = loft(rings, end=V((0, 0.5, 0)), vs=[j / M for j in range(M)])
    return Geo().add(verts, faces, uvs, two_sided=True)


def meteor():
    """A big craggy rock about 1 across: an icosphere (320 triangles) pushed about by noise, with six flat cleaved
    facets cut into it, flat-shaded."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=0.5)
    bm.verts.index_update()
    verts = [V(v.co) for v in bm.verts]
    faces = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    rng = random.Random(77)
    off = V((rng.uniform(-40, 40), rng.uniform(-40, 40), rng.uniform(-40, 40)))
    off2 = V((rng.uniform(-40, 40), rng.uniform(-40, 40), rng.uniform(-40, 40)))
    pts = []
    for p in verts:
        d = p.normalized()
        r = 0.5 * (1 + 0.24 * noise.fractal(d * 1.6 + off, 0.75, 2.1, 4) + 0.08 * noise.noise(d * 4.2 + off2))
        pts.append(d * r)
    for _ in range(6):
        n = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        dist = rng.uniform(0.33, 0.41)
        for p in pts:
            h = p.dot(n)
            if h > dist:
                p -= n * (h - dist)
    pts = [V((p.x, p.y * 0.86, p.z * 1.06)) for p in pts]
    return Geo(flat=True).add(pts, faces, None, closed=True)


def crust():
    """An irregular nine-sided plate 0.1 thick (bottom at y = 0) with chipped, bevelled edges: lava crust, scales
    of rock, flagstones. Flat-shaded."""
    rng = random.Random(91)
    n = 9
    ang = [TAU * k / n + rng.uniform(-0.22, 0.22) for k in range(n)]
    rad = [0.5 * rng.uniform(0.76, 1.0) for _ in range(n)]

    def ring(scale, y, jit, zig=0.0):
        return [V((rad[k] * scale * (1 + zig * (-1) ** k) * math.cos(ang[k] + rng.uniform(-0.05, 0.05)),
                   y + rng.uniform(-jit, jit),
                   rad[k] * scale * (1 + zig * (-1) ** k) * math.sin(ang[k] + rng.uniform(-0.05, 0.05))))
                for k in range(n)]
    rings = [ring(0.9, 0.0, 0.006), ring(1.0, 0.062, 0.014, 0.06), ring(0.84, 0.1, 0.012)]
    return Geo(flat=True).add(*loft(rings, start=V((0, -0.004, 0)), end=V((0, 0.108, 0))), closed=True)


def plate():
    """A curved armour plate standing up: a 60 degree section of a cylinder shell (radius 1, so 1 wide, 0.5 tall),
    0.05 thick, its convex face toward -Z with a raised rim round its border. Flat-shaded."""
    R, rim, thick = 1.0, 0.028, 0.05
    cols = [-30, -25.5, -23, -8, 8, 23, 25.5, 30]
    rows = [0.0, 0.04, 0.065, 0.435, 0.46, 0.5]
    nc, nr = len(cols), len(rows)

    def P(adeg, y, rr):
        a = math.radians(adeg)
        return V((rr * math.sin(a), y, -rr * math.cos(a)))
    verts = []
    O = [[0] * nc for _ in range(nr)]
    for ri, y in enumerate(rows):
        for ci, a in enumerate(cols):
            raised = ci in (0, 1, nc - 2, nc - 1) or ri in (0, 1, nr - 2, nr - 1)
            O[ri][ci] = len(verts)
            verts.append(P(a, y, R + (rim if raised else 0.0)))
    I = [[0] * nc for _ in range(2)]
    for ri, y in enumerate((rows[0], rows[-1])):
        for ci, a in enumerate(cols):
            I[ri][ci] = len(verts)
            verts.append(P(a, y, R - thick))
    faces = []
    for r in range(nr - 1):
        for c in range(nc - 1):
            faces.append((O[r][c], O[r][c + 1], O[r + 1][c + 1], O[r + 1][c]))
    top = nr - 1
    for c in range(nc - 1):
        faces.append((I[0][c], I[1][c], I[1][c + 1], I[0][c + 1]))
        faces.append((O[0][c], I[0][c], I[0][c + 1], O[0][c + 1]))
        faces.append((O[top][c], O[top][c + 1], I[1][c + 1], I[1][c]))
    L = nc - 1
    o0, i0, i1 = [O[r][0] for r in range(nr)], I[0][0], I[1][0]
    faces += [(i0, o0[0], o0[1]), (i0, o0[1], o0[2]), (i0, o0[2], o0[3]), (i0, o0[3], i1), (i1, o0[3], o0[4]),
              (i1, o0[4], o0[5])]
    oL, j0, j1 = [O[r][L] for r in range(nr)], I[0][L], I[1][L]
    faces += [(j1, oL[5], oL[4]), (j1, oL[4], oL[3]), (j1, oL[3], j0), (j0, oL[3], oL[2]), (j0, oL[2], oL[1]),
              (j0, oL[1], oL[0])]
    return Geo(flat=True).add(verts, faces, None, closed=True)


def jaw():
    """One jaw half lying flat: a thick horseshoe of bone whose round front (the chin) is toward -Z and whose open
    ends (the hinge) are toward +Z, seven fangs up along its top: big canines at the corners, small incisors at the
    front. Two make a maw (turn the upper one over with CFrame.Angles(0, 0, math.pi))."""
    g = Geo()
    a, zc = 0.36, -0.08
    pts = [V((lerp(-0.44, -a, i / 4), 0, lerp(0.42, zc, i / 4))) for i in range(4)]
    pts += [V((a * math.cos(math.pi + math.pi * i / 12), 0, zc + a * math.sin(math.pi + math.pi * i / 12)))
            for i in range(13)]
    pts += [V((lerp(a, 0.44, i / 4), 0, lerp(zc, 0.42, i / 4))) for i in range(1, 5)]

    def section(i, t):  # a rounded box of bone, a little taller than wide
        c, s = math.cos(t), math.sin(t)
        return 1.1 * math.copysign(abs(c) ** (2 / 3), c), math.copysign(abs(s) ** (2 / 3), s)
    n = len(pts)
    g.add(*tube(pts, 8, lambda i: 0.056 + 0.04 * math.sin(math.pi * i / (n - 1)) ** 0.7, section=section,
                start="round", end="round", up=UP), closed=True)  # heavy at the chin, thinning to the hinge
    along = polyline(pts)
    centre = V((0, 0, zc))
    for u, height, r0 in ((0.5, 0.17, 0.04), (0.43, 0.19, 0.043), (0.57, 0.19, 0.043), (0.35, 0.4, 0.068),
                          (0.65, 0.4, 0.068), (0.23, 0.26, 0.052), (0.77, 0.26, 0.052)):
        base = along(u) + UP * 0.07
        inward = centre - base
        inward.y = 0
        inward.normalize()
        th = math.radians(20)
        rho = height / th
        ss = [0.0, 0.3, 0.6, 0.85]

        def pt(s, base=base, inward=inward, rho=rho, th=th):
            return base + UP * (rho * math.sin(s * th)) + inward * (rho * (1 - math.cos(s * th)))
        spine = [pt(s) for s in ss]
        g.add(*tube(spine, 6, lambda i, ss=ss, r0=r0: r0 * (1 - ss[i]) ** 0.8, end=pt(1.0), up=inward, vs=ss))
    return g


def head():
    """A stylised serpent/dragon head facing -Z (snout tip at z = -0.5): a broad skull, brow ridges over sunken
    eye sockets, a long snout with two raised nostrils, the lower jaw dropped 12 degrees (a slightly open mouth)
    with fangs top and bottom, two horns swept back. Its json records the eye sockets (eyes, from the box centre)."""
    g = Geo()
    K = 14
    st = [0.0, 0.07, 0.15, 0.24, 0.33, 0.42, 0.5, 0.59, 0.68, 0.77, 0.86, 0.94]

    def zf(s):
        return 0.44 - 0.94 * s
    half_w = pchip([(0, 0.13), (0.07, 0.19), (0.15, 0.225), (0.3, 0.23), (0.42, 0.2), (0.52, 0.16), (0.65, 0.135),
                    (0.8, 0.125), (0.9, 0.115), (1.0, 0.08)])
    top = pchip([(0, 0.13), (0.07, 0.2), (0.15, 0.24), (0.3, 0.25), (0.42, 0.21), (0.52, 0.15), (0.65, 0.12),
                 (0.8, 0.11), (0.9, 0.1), (1.0, 0.06)])
    bot = pchip([(0, 0.07), (0.15, 0.07), (0.4, 0.05), (0.7, 0.035), (1.0, 0.03)])
    ex = 2 / 2.6

    def surface(s, th):
        c, sn = math.cos(th), math.sin(th)
        x = half_w(s) * math.copysign(abs(sn) ** ex, sn)
        y = top(s) * abs(c) ** ex if c >= 0 else -bot(s) * abs(c) ** ex
        p = V((x, y, zf(s)))
        sa = abs(th if th <= math.pi else th - TAU)  # 0 on top, pi underneath
        out = V((x, y, 0)).normalized()
        brow = 0.055 * math.exp(-((s - 0.36) / 0.075) ** 2) * math.exp(-((sa - 0.95) / 0.32) ** 2)
        socket = -0.03 * math.exp(-((s - 0.41) / 0.06) ** 2) * math.exp(-((sa - 1.42) / 0.22) ** 2)
        return p + out * (brow + socket)
    rings = [[surface(s, TAU * k / K) for k in range(K)] for s in st]
    g.add(*loft(rings, start=V((0, 0.05, zf(0) + 0.06)), end=V((0, 0.015, zf(1.0))), vs=st), closed=True)
    eye = surface(0.41, TAU * 3 / K)

    # the lower jaw: a trough from the hinge (z 0.3) to the chin, dropped 12 degrees about the hinge
    K2 = 10
    js = [0.0, 0.14, 0.28, 0.42, 0.56, 0.7, 0.83, 0.93]
    jw = pchip([(0, 0.17), (0.3, 0.155), (0.6, 0.125), (0.85, 0.1), (1.0, 0.07)])
    jd = pchip([(0, 0.08), (0.5, 0.065), (1.0, 0.045)])

    def zj(s):
        return 0.3 - 0.77 * s

    def jaw_pt(s, th):
        c, sn = math.cos(th), math.sin(th)
        x = jw(s) * math.copysign(abs(sn) ** ex, sn)
        y = -0.005 + 0.012 * abs(c) ** ex if c >= 0 else -jd(s) * abs(c) ** ex
        return V((x, y, zj(s)))
    drop = math.radians(12)
    pivot = V((0, 0, 0.3))

    def hinge(p):
        q = p - pivot
        return pivot + V((q.x, q.y * math.cos(drop) - q.z * math.sin(drop), q.y * math.sin(drop) + q.z * math.cos(drop)))
    if hinge(V((0, 0, -0.47))).y > 0:
        drop = -drop  # the chin must go down
    jrings = [[hinge(jaw_pt(s, TAU * k / K2)) for k in range(K2)] for s in js]
    g.add(*loft(jrings, start=hinge(V((0, -0.03, 0.34))), end=hinge(V((0, -0.02, -0.5))), vs=js), closed=True)

    def cone(base, direction, height, r0, sides=5):
        d = direction.normalized()
        ss = [0.0, 0.35, 0.68]
        spine = [base + d * (height * s) for s in ss]
        return tube(spine, sides, lambda i: r0 * (1 - ss[i]) ** 0.8, end=base + d * height, up=X, vs=ss)
    for sx in (-1, 1):
        # horns: from inside the back of the skull, swept back and a little up and out
        p0 = V((0.12 * sx, 0.17, 0.26))
        p1 = p0 + V((0.35 * sx, 0.55, 0.75)).normalized() * 0.25
        p2 = p1 + V((0.25 * sx, 0.2, 1.0)).normalized() * 0.3
        hs = [0.0, 0.25, 0.5, 0.72]
        g.add(*tube([bezier(p0, p1, p2, t) for t in hs], 6, lambda i, hs=hs: 0.065 * (1 - hs[i]) ** 0.9,
                    end=p2, up=UP, vs=hs))
        # nostrils: small raised ridges near the snout tip
        nz = zf(0.88)
        ny = top(0.88) * 0.93
        nrings = [[V((0.052 * sx + 0.022 * math.cos(TAU * k / 6), ny + 0.014 * math.sin(TAU * k / 6), nz + dz))
                   for k in range(6)] for dz in (0.012, -0.012)]
        g.add(*loft(nrings, start=V((0.052 * sx, ny, nz + 0.036)), end=V((0.052 * sx, ny, nz - 0.036))), closed=True)
        # fangs: down from the palate near the front, up from the chin
        g.add(*cone(V((0.095 * sx, -bot(0.8) + 0.012, zf(0.8))), V((0, -1, -0.15)), 0.11, 0.022))
        g.add(*cone(hinge(V((0.07 * sx, 0.0, zj(0.8)))), hinge(V((0, 1, -0.1))) - hinge(V((0, 0, 0))), 0.085, 0.018))
    g.extra["eye"] = eye
    return g


def eye():
    """An almond eye lens facing -Z: two arcs meeting at pointed corners (x = +-0.5), the front domed toward -Z.
    UVs planar (X across, Y up)."""
    xs = [0.5, 0.28, 0.0, -0.28, -0.5, -0.28, 0.0, 0.28]
    sg = [0, 1, 1, 1, 0, -1, -1, -1]
    outline = [V((x, s * 0.22 * (1 - 4 * x * x), 0)) for x, s in zip(xs, sg)]
    inner = [V((p.x * 0.55, p.y * 0.55, -0.045)) for p in outline]
    verts, faces, _ = loft([outline, inner], start=V((0, 0, 0.03)), end=V((0, 0, -0.07)))
    uvv = [(0.5 + p.x, 0.5 + p.y / 0.44) for p in verts]
    return Geo().add(verts, faces, per_vertex_uvs(faces, uvv), closed=True)


def ripple():
    """A flat disc (radius 0.5) with three concentric raised ripples. Two-sided. U round, V out from the centre."""
    K = 16
    radii = [0.06, 0.17, 0.24, 0.31, 0.375, 0.44, 0.5]
    heights = [0.016, 0.056, 0.0, 0.046, 0.0, 0.034, 0.0]
    rings = [[V((r * math.cos(TAU * k / K), h, r * math.sin(TAU * k / K))) for k in range(K)]
             for r, h in zip(radii, heights)]
    verts, faces, uvs = loft(rings, start=V((0, 0.024, 0)), vs=[r / 0.5 for r in radii])
    return Geo().add(verts, faces, uvs, two_sided=True)


def mound():
    """A low irregular mound, a dune: an uneven outline about 1 across, rising 0.17 from y = 0, its crest across X a
    little behind the middle, a long gentle face toward -Z and a steeper lee toward +Z. A flat bottom on its own
    vertices so the top stays smooth to its rim."""
    K = 16
    fr = [0.2, 0.4, 0.58, 0.74, 0.88, 1.0]
    off = V((3.1, 7.7, 1.9))

    def R(a):
        return 0.5 * (1 + 0.09 * math.sin(2 * a + 1.1) + 0.06 * math.sin(3 * a + 2.3) + 0.04 * math.sin(5 * a + 0.4))

    def h(x, z, f):
        dz = (z - 0.07) / (0.3 if z < 0.07 else 0.17)
        bump = math.exp(-((x / 0.34) ** 2 + dz * dz))
        return 0.17 * bump * (1 - f ** 3) * (1 + 0.12 * noise.noise(V((x * 3.0, z * 3.0, 0.0)) + off))
    rings = []
    for f in fr:
        ring = []
        for k in range(K):
            a = TAU * k / K
            x, z = f * R(a) * math.cos(a), f * R(a) * math.sin(a)
            ring.append(V((x, h(x, z, f), z)))
        rings.append(ring)
    g = Geo()
    g.add(*loft(rings, start=V((0, h(0, 0, 0), 0)), vs=fr), closed=False)
    rim = [V((p.x, 0.0, p.z)) for p in rings[-1]]
    g.add(rim + [V((0, 0, 0))], [(k, (k + 1) % K, K) for k in range(K)], None)
    return g


def bolt():
    """A jagged lightning bolt up +Y: eight zigzag segments (joints alternating +-X, a little Z), a triangular
    section rolling as it goes, thickest in the middle and pointed at both ends. Flat-shaded."""
    rng = random.Random(5)
    joints = []
    for i in range(9):
        inner = 0 < i < 8
        y = i / 8 + (rng.uniform(-0.02, 0.02) if inner else 0.0)
        x = (0.11 if i % 2 else -0.11) * (1.0 if inner else 0.3) + rng.uniform(-0.03, 0.03)
        joints.append(V((x, y, rng.uniform(-0.05, 0.05))))
    spine = []
    for i in range(8):
        spine += [joints[i], joints[i].lerp(joints[i + 1], 0.5)]
    spine.append(joints[8])
    body = spine[1:-1]
    n = len(body)
    verts, faces, uvs = tube(body, 3, lambda i: 0.055 * (0.35 + 0.65 * math.sin(math.pi * (i + 1) / (n + 1)) ** 0.5),
                             twist=lambda i: 0.45 * i, start=spine[0], end=spine[-1], up=V((0, 0, 1)))
    return Geo(flat=True).add(verts, faces, uvs, closed=True)


def cloud():
    """A lumpy cumulus: seven overlapping balls merged as metaballs (smooth crevices), decimated to about 500
    triangles, its base flattened (bottom at y = 0). Fits about 1.1 across."""
    balls = [((0, 0.17, 0), 0.31), ((0.26, 0.1, 0.04), 0.23), ((-0.27, 0.08, -0.03), 0.22), ((0.06, 0.12, 0.23), 0.21),
             ((-0.07, 0.1, -0.23), 0.2), ((0.12, 0.33, -0.06), 0.2), ((-0.14, 0.3, 0.1), 0.18)]
    mb = bpy.data.metaballs.new("_cloud_mb")
    mb.resolution = 0.025
    mb.render_resolution = 0.025
    mb.threshold = 0.6
    for (x, y, z), r in balls:
        e = mb.elements.new()
        e.co = (-x, z, y)
        e.radius = r * 1.55
        e.stiffness = 2.0
    mob = bpy.data.objects.new("_cloud_mb", mb)
    bpy.context.collection.objects.link(mob)
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    raw = bpy.data.meshes.new_from_object(mob.evaluated_get(dg))
    tmp = bpy.data.objects.new("_cloud_tmp", raw)
    bpy.context.collection.objects.link(tmp)
    tris = sum(len(p.vertices) - 2 for p in raw.polygons)
    mod = tmp.modifiers.new("dec", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = 500 / max(tris, 1)
    mod.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    verts = [V((-v.co.x, v.co.z, v.co.y)) for v in me.vertices]
    faces = [tuple(p.vertices) for p in me.polygons]
    for ob in (tmp, mob):
        bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(raw)
    bpy.data.meshes.remove(me)
    bpy.data.metaballs.remove(mb)
    g = Geo().add(verts, faces, None, closed=True)
    lo, hi = g.bounds()
    k = 1.1 / max(hi.x - lo.x, hi.z - lo.z)
    c = (lo + hi) / 2
    g.apply(lambda p: V(((p.x - c.x) * k, (p.y - lo.y) * k, (p.z - c.z) * k)))
    lo, hi = g.bounds()
    base = 0.2 * hi.y

    def flatten(p):
        return V((p.x, base - (base - p.y) * 0.3 if p.y < base else p.y, p.z))
    g.apply(flatten)
    lo, _ = g.bounds()
    return g.apply(lambda p: V((p.x, p.y - lo.y, p.z)))


def crack():
    """A radial crack pattern on the ground (y = 0): six jagged lines from the centre out to about 0.5, each with a
    branch, every line a thin raised ridge (a triangular prism, closed underneath) tapering to its tip. Flat."""
    rng = random.Random(9)
    g = Geo(flat=True)

    def ridge(pts, w0, h0, h1):
        n = len(pts)
        verts = []
        for i in range(n - 1):
            t = i / (n - 1)
            d = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
            d.y = 0
            d.normalize()
            side = V((-d.z, 0, d.x))
            w, h = w0 * (1 - t), lerp(h0, h1, t)
            verts += [pts[i] - side * (w / 2), pts[i] + UP * h, pts[i] + side * (w / 2)]
        tip = len(verts)
        verts.append(pts[-1])
        faces = []
        for i in range(n - 2):
            a, b = 3 * i, 3 * (i + 1)
            faces += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 2, a + 2), (a + 2, b + 2, b, a)]
        a = 3 * (n - 2)
        faces += [(a, tip, a + 1), (a + 1, tip, a + 2), (a + 2, tip, a), (0, 1, 2)]
        g.add(verts, faces, None, closed=True)
    for i in range(6):
        ang = TAU * i / 6 + rng.uniform(-0.25, 0.25)
        L = rng.uniform(0.4, 0.5)
        pts = [V((0, 0, 0))]
        for j in range(1, 6):
            t = j / 5
            r = 0.03 + (L - 0.03) * t
            a = ang + rng.uniform(-0.22, 0.22) * (1.0 if j < 5 else 0.5)
            pts.append(V((r * math.cos(a), 0, r * math.sin(a))))
        ridge(pts, 0.04, 0.018, 0.005)
        k = rng.choice([2, 3])
        bang = ang + rng.choice([-1, 1]) * rng.uniform(0.5, 0.8)
        bl = rng.uniform(0.15, 0.22)
        bp = [pts[k]]
        for j in range(1, 4):
            a = bang + rng.uniform(-0.25, 0.25)
            bp.append(bp[-1] + V((math.cos(a), 0, math.sin(a))) * (bl / 3))
        ridge(bp, 0.024, 0.012, 0.004)
    return g


# name, builder, orientation (Roblox axes), two-sided
PIECES = [
    ("ak_torus", lambda: torus(0.06, 8), "flat (XZ), centred on the ring's centre", False),
    ("ak_torus_fat", lambda: torus(0.15, 10), "flat (XZ), centred on the ring's centre", False),
    ("ak_arc", arc, "arch in the XY plane: feet at x = +-0.5 on y = 0, top at y = 0.5 (+Y)", False),
    ("ak_blade", blade, "flat, 160 deg arc bulging toward -Z, sharp edge outward; anchor = the arc's centre", False),
    ("ak_slash", slash, "flat, 220 deg crescent bulging toward -Z; tail at -X, head at +X; anchor = arc centre", True),
    ("ak_spike", spike, "up +Y, base at y = 0", False),
    ("ak_horn", horn, "up +Y, curving toward -Z, base at y = 0", False),
    ("ak_flame_a", flame_a, "up +Y, base at y = 0; tall and thin, tip leans +X", False),
    ("ak_flame_b", flame_b, "up +Y, base at y = 0; fat, forks along X (taller tip +X)", False),
    ("ak_flame_c", flame_c, "up +Y, base at y = 0; the top curls over toward +X", False),
    ("ak_wisp", wisp, "head at the bottom (y = 0), tail rises and curls toward +X", False),
    ("ak_feather", feather, "up +Y (quill y = 0, tip y = 1), vane in the XY plane, trailing side +X", True),
    ("ak_wing", wing, "right wing, flat-ish (upper side +Y): root at the origin, span +X to x = 1, leading edge -Z",
     True),
    ("ak_helix", helix, "up +Y, two turns from y = 0 to 1, axis through the origin", False),
    ("ak_funnel", funnel, "up +Y, open cone: narrow end (r 0.12) at y = 0, wide end (r 0.5) at y = 1", True),
    ("ak_dome", dome, "dome up +Y over an open base at y = 0", True),
    ("ak_meteor", meteor, "rock centred on the origin", False),
    ("ak_crust", crust, "flat plate, bottom at y = 0", False),
    ("ak_plate", plate, "stands up (height Y), convex face toward -Z; anchor = the cylinder's axis", False),
    ("ak_fang", fang, "up +Y, curving toward -Z, base at y = 0", False),
    ("ak_jaw", jaw, "flat, fangs up +Y, chin toward -Z, hinge ends toward +Z", False),
    ("ak_head", head, "faces -Z (snout tip at -Z), horns swept back +Z, mouth a little open", False),
    ("ak_eye", eye, "faces -Z (the lens bulges toward -Z), long axis X", False),
    ("ak_ripple", ripple, "flat disc, ripples up +Y", True),
    ("ak_mound", mound, "flat, rises +Y from y = 0; crest across X, gentle face -Z, steep lee +Z", False),
    ("ak_bolt", bolt, "up +Y from y = 0 to 1, zigzags along X", False),
    ("ak_cloud", cloud, "flat-bottomed cluster, bottom at y = 0", False),
    ("ak_crack", crack, "flat on y = 0, ridges up +Y", False),
]


# ------------------------------------------------------------------ to Blender, checks, export

def box_uvs(g, lo, hi):
    """Faces with no UVs get a box projection (each face onto the plane its normal faces most), one repeat across
    the piece."""
    span = max(hi - lo) or 1.0
    out = []
    for idx, uv in g.f:
        if uv is None:
            pts = [g.v[i] for i in idx]
            n = face_normal(pts)
            ax = max(range(3), key=lambda a: abs(n[a]))
            pick = {0: (2, 1), 1: (0, 2), 2: (0, 1)}[ax]
            uv = tuple(((p[pick[0]] - lo[pick[0]]) / span, (p[pick[1]] - lo[pick[1]]) / span) for p in pts)
        out.append((idx, uv))
    g.f = out


def to_blender(name, g):
    lo, hi = g.bounds()
    box_uvs(g, lo, hi)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    bv = [bm.verts.new((-p.x, p.z, p.y)) for p in g.v]
    for idx, uv in g.f:
        try:
            f = bm.faces.new([bv[i] for i in idx])
        except ValueError as e:
            raise SystemExit(f"{name}: bad face {idx}: {e}")
        for loop, c in zip(f.loops, uv):
            loop[uvl].uv = c
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    open_edges = sum(1 for e in bm.edges if len(e.link_faces) != 2)
    tiny = sum(1 for f in bm.faces if f.calc_area() < 1e-9)
    if g.flat:
        bmesh.ops.split_edges(bm, edges=bm.edges[:])
    for f in bm.faces:
        f.smooth = True
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob, open_edges, tiny


def r3(xs):
    return [round(x, 4) for x in xs]


def main():
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    meta, objs = {}, []
    for name, fn, orient, two in PIECES:
        g = fn()
        lo, hi = g.bounds()
        size = hi - lo
        ob, open_edges, tiny = to_blender(name, g)
        tris = len(ob.data.polygons)
        m = {"tris": tris, "size": r3(size), "min": r3(lo), "orient": orient, "two_sided": two,
             "shade": "flat" if g.flat else "smooth"}
        if "eye" in g.extra:
            c = (lo + hi) / 2
            e = g.extra["eye"] - c
            m["eyes"] = [r3((e.x, e.y, e.z)), r3((-e.x, e.y, e.z))]
        meta[name] = m
        objs.append(ob)
        print(f"  {name:13s} {tris:5d} tris  size {m['size']}  {m['shade']}{'  two-sided' if two else ''}"
              f"  open edges {open_edges}  tiny {tiny}")
    total = sum(m["tris"] for m in meta.values())
    for ob in bpy.data.objects:
        ob.select_set(ob in objs)
    path = os.path.join(OUT, "art_kit.fbx")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="OFF",
                             apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE", global_scale=0.01,
                             axis_forward="-Z", axis_up="Y", add_leaf_bones=False, bake_anim=False,
                             use_mesh_modifiers=False, use_tspace=False)
    json.dump({"pieces": meta, "tris": total, "normals": "smooth faces + vertex splits, FBX mesh_smooth_type OFF"},
              open(os.path.join(OUT, "art_kit.json"), "w"), indent=1)
    print(f"Art kit: {len(meta)} meshes, {total} triangles -> {path}")
    if total > BUDGET:
        print(f"FAIL: the Art kit is over its {BUDGET:,}-triangle budget")
        sys.exit(1)


main()
